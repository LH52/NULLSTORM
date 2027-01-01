class_name WorldEvents extends Node3D
## The wild events. Each one warns first, hurts the enemies too, and leaves nothing behind when it ends.
const TITLES := {
	"gravity_flip": ["GRAVITY FLIP", "The ceiling is the floor now", Color(0.6, 0.3, 1.0)],
	"meteors": ["METEOR STORM", "Leave the circles", Color(1.0, 0.4, 0.1)],
	"floor_collapse": ["FLOOR COLLAPSE", "Red tiles fall. Keep moving", Color(1.0, 0.15, 0.1)],
	"time_storm": ["TIME STORM", "Inside the bubbles the world is slow", Color(0.3, 0.9, 1.0)],
	"low_gravity": ["GRAVITY FAILING", "Fly", Color(0.5, 0.7, 1.0)],
	"laser_grid": ["LASER GRID", "Jump the low ones. Slide under the high ones", Color(1.0, 0.05, 0.25)],
	"blackout": ["BLACKOUT", "Shoot what glows", Color(0.7, 0.7, 1.0)],
	"black_hole": ["SINGULARITY", "Do not fall in. Push them in", Color(0.7, 0.35, 1.0)],
	"pillars": ["WORLDQUAKE", "The circles erupt. Ride them up", Color(1.0, 0.7, 0.1)],
	"neon_rain": ["NULL RAIN", "Stay in the light", Color(0.2, 1.0, 0.6)],
}
var arena
var current := ""
var flipping := false
var _token := 0
var _t := 0.0
var _tick := 0.0
var _left := 0.0
var _bag: Array = []             ## nodes of the running event
var _data: Array = []
var _last := ""
var _meteors: Array = []

func available() -> Array:
	var l := ["meteors", "time_storm", "low_gravity", "laser_grid", "blackout", "black_hole", "pillars", "neon_rain", "gravity_flip"]
	if arena.b.decks.filter(func(d): return d.drop and not d.busy).size() >= 3: l.append("floor_collapse")
	return l
func start(name: String) -> void:
	if arena.kind == "shop": return
	if current != "": stop()
	if flipping: return
	if name == "":
		var l := available(); l.erase(_last); name = l[arena.rnd.randi() % l.size()]
	if name == "floor_collapse" and not name in available(): name = "pillars"      # nothing here can fall
	if not TITLES.has(name): push_warning("unknown world event " + name); return
	current = name; _last = name; _token += 1; _t = 0.0; _tick = 0.0; _left = 20.0; var d: Array = TITLES[name]
	Events.announce.emit(d[0], d[1], d[2]); Audio.play("event_warn"); FX.shake(0.25); arena.scenery.burst = 0.5
	call("_start_" + name)
func stop() -> void:
	if current == "": return
	var c := current; current = ""; _token += 1
	if has_method("_stop_" + c): call("_stop_" + c)
	for n in _bag: if is_instance_valid(n): _fade_out(n)
	_bag.clear(); _data.clear()
	for m in _meteors: if is_instance_valid(m.node): m.node.queue_free()
	_meteors.clear()
func _fade_out(n: Node3D) -> void:
	var t := n.create_tween(); t.tween_property(n, "scale", Vector3.ONE * 0.01, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK); t.tween_callback(n.queue_free)
func _physics_process(delta: float) -> void:
	if not _meteors.is_empty(): _meteors_move(delta)
	if current == "" or not Game.playing(): return
	_t += delta; _left -= delta; call("_step_" + current, delta)
	if _left <= 0.0 and current != "": stop()
func _mesh(mesh: String, mat: Material, x: Transform3D, keep := true) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = WorldMeshes.get_mesh(mesh); m.material_override = mat; m.transform = x; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; add_child(m)
	if keep: _bag.append(m)
	return m
func world_hit(dmg: float, pos: Vector3, dir := Vector3.UP, knock := 0.0) -> Hit:
	var h := Hit.make(dmg * Game.enemy_hp_mult(), "world", pos, dir); h.can_crit = false; h.knock = knock; h.depth = 2; return h
func _hurt_player(amount: float, pos: Vector3, what: String) -> void:
	if is_instance_valid(Game.player) and Game.player.can_be_hit(): Game.player.hurt(amount * Game.enemy_damage_mult(), pos, what)
func _ok(tok: int) -> bool: return is_inside_tree() and tok == _token
func _wait(s: float) -> Signal: return get_tree().create_timer(s, false, true).timeout

# ---- gravity flip
func _start_gravity_flip() -> void:
	_left = 17.0; _data = [false, false]; arena.ceiling(true); Audio.play("gravity_flip", null, 0.7)
func _step_gravity_flip(_d: float) -> void:
	if not _data[0] and _t >= 1.6:
		_data[0] = true; _flip()
	if not _data[1] and _left <= 2.2: _data[1] = true; Events.announce.emit("FALLING BACK", "", TITLES.gravity_flip[2]); Audio.play("event_warn"); arena.net(true)
	if _left <= 0.2: stop()
func _flip() -> void:
	Game.flip_gravity(); Audio.play("gravity_flip"); FX.shake(0.7); FX.flash(Color(0.6, 0.35, 1.0), 0.45, 0.4); FX.glitch(0.6, 0.4)
	var p = Game.player
	if is_instance_valid(p): p.impulse(Game.up * -4.0)
func _stop_gravity_flip() -> void:
	if Game.up.y > 0.0: arena.ceiling(false); arena.net(false); return
	flipping = true; arena.net(true); await _wait(0.35)
	if not is_inside_tree(): return
	if Game.up.y < 0.0: _flip()
	await _wait(1.0)
	if not is_inside_tree(): return
	arena.ceiling(false); await _wait(5.0)
	if not is_inside_tree(): return
	arena.net(false); flipping = false

# ---- meteors
func _start_meteors() -> void: _left = 20.0
func _step_meteors(d: float) -> void:
	_tick -= d
	if _tick > 0.0 or _left < 2.0: return
	_tick = maxf(0.22, 0.55 - Game.depth() * 0.012); var pos: Vector3 = arena.spawn_floor(0.0); var p = Game.player
	if is_instance_valid(p) and arena.rnd.randf() < 0.3:
		var g := Combat.ground(p.global_position + Vector3.UP + (p.velocity * Vector3(1, 0, 1)) * 0.9, 40.0)
		if g: pos = g.position
	var r: float = arena.rnd.randf_range(3.6, 6.0); var time := 1.45; FX.telegraph_circle(pos, r, time, Color(1, 0.3, 0.05)); var from := pos + Vector3(arena.rnd.randf_range(-45, 45), 130, arena.rnd.randf_range(-70, -10))
	var n := _mesh("rock", WorldScenery.material("mega", 3, 2, "#define LOOK 2", {"noise_tex": WorldMeshes.noise(), "gain": 3.0}), Transform3D(Basis(), from), false); n.scale = Vector3.ONE * r * 0.75; var tail := _mesh("tube", WorldScenery.material("beam", 0, 2, "", {"col": Color(1, 0.35, 0.05), "power": 2.6, "fade_ends": 0.5}), Transform3D(), false); n.add_child(Node3D.new()); tail.reparent(n, false); var dir := (from - pos).normalized(); var side := dir.cross(Vector3.RIGHT).normalized(); tail.transform = Transform3D(Basis(side.cross(dir), dir, side).orthonormalized().scaled_local(Vector3(0.9, 9, 0.9)), dir * 4.4)
	_meteors.append({"node": n, "from": from, "to": pos, "t": 0.0, "time": time, "r": r})
func _meteors_move(delta: float) -> void:
	for m in _meteors.duplicate():
		m.t += delta; var k: float = m.t / m.time; m.node.position = m.from.lerp(m.to, k * k)
		if k < 1.0: continue
		_meteors.erase(m); m.node.queue_free(); FX.explosion(m.to, Color(1, 0.4, 0.08), m.r); FX.ring(m.to, Color(1, 0.5, 0.1), m.r * 1.8); FX.shake(0.5, m.to); Audio.play("meteor", m.to, randf_range(0.85, 1.15)); Combat.blast(m.to, m.r, world_hit(55, m.to, Vector3.UP, 16.0), 0.4); arena.wave(m.to)
		var p = Game.player
		if is_instance_valid(p) and p.center().distance_to(m.to) < m.r + 0.4: _hurt_player(15, m.to, "A METEOR"); p.impulse((p.center() - m.to).normalized() * 14.0 + Vector3.UP * 8.0)

# ---- floor collapse
func _start_floor_collapse() -> void: _left = 23.0; _tick = 0.3
func _step_floor_collapse(d: float) -> void:
	_tick -= d
	if _tick <= 0.0 and _left > 7.5:
		_tick = 7.0; var l: Array = arena.b.decks.filter(func(x): return x.drop and not x.busy and x.state == 0); l.shuffle(); l.resize(int(ceil(l.size() * 0.42))); Audio.play("event_warn")
		for x in l: _data.append([x, arena.rnd.randf() * -0.8]); x.state = 1
	_tiles(d)
func _tiles(d: float) -> void:
	for e in _data.duplicate():
		var x: WorldBuilder.Deck = e[0]; var was: float = e[1]; e[1] += d; var t: float = e[1]
		if t < 0.0: continue
		if t < 2.0: arena.b.shift(x, Vector3(sin(t * 50.0) * 0.06, 0, cos(t * 43.0) * 0.06), Basis(), clampf(t * 2.0, 0.0, 1.0))
		elif t < 6.5:
			if was < 2.0: x.state = 2; x.body.collision_layer = 0; Audio.play("collapse", x.c, randf_range(0.8, 1.1)); FX.shake(0.3, x.c)
			var k := t - 2.0; arena.b.shift(x, Vector3(0, -k * k * 16.0, 0), Basis(Vector3(x.c.z, 0, -x.c.x).normalized(), k * 0.25), 1.0)
		elif t < 7.5: var k := 1.0 - (t - 6.5); arena.b.shift(x, Vector3(0, -60.0 * k * k * k, 0), Basis(Vector3(x.c.z, 0, -x.c.x).normalized(), k * k * 0.5), 0.0)
		else: _restore(x); _data.erase(e)
func _restore(x: WorldBuilder.Deck) -> void:
	arena.b.shift(x, Vector3.ZERO, Basis(), 0.0); x.body.collision_layer = 1; x.state = 0; var p = Game.player      # never close a tile around the player
	if is_instance_valid(p) and x.dist(p.global_position) < 0.5 and p.global_position.y < x.c.y and p.global_position.y > x.c.y - x.h - 1.9: p.global_position.y = x.c.y + 0.1; p.reset_physics_interpolation()
func _stop_floor_collapse() -> void:
	for e in _data: _restore(e[0])

# ---- time storm
func _start_time_storm() -> void:
	_left = 20.0
	for i in 5:
		var pos: Vector3 = arena.spawn_floor(0.0) + Vector3(0, 3, 0); var r: float = arena.rnd.randf_range(8, 12); var m := _mesh("ball", WorldScenery.material("bubble", 0, 2, "", {"col": Color(0.3, 0.85, 1.0)}), Transform3D(Basis(), pos)); m.scale = Vector3.ONE * 0.1; m.create_tween().tween_property(m, "scale", Vector3.ONE * r * 2.0, 1.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT); _data.append([m, r, pos, arena.rnd.randf() * TAU])
func _step_time_storm(delta: float) -> void:
	if _t < 1.0: return
	var inside := false; var p = Game.player
	for b in _data:
		var m: Node3D = b[0]; var c: Vector3 = b[2] + Vector3(sin(_t * 0.35 + b[3]) * 9.0, sin(_t * 0.5 + b[3]) * 1.5, cos(_t * 0.3 + b[3]) * 9.0); m.position = c; var r: float = b[1]
		if is_instance_valid(p) and p.center().distance_to(c) < r: inside = true
		for e in Game.enemies: if is_instance_valid(e) and e.center().distance_squared_to(c) < r * r: e.add_status("freeze", 0.15, 0.7)
		for s: Shot in Shots.list: if not s.friendly and s.pos.distance_squared_to(c) < r * r: s.pos -= s.vel * delta * 0.75
	if inside: Game.slow("bubble", 0.6, 0.15)
func _stop_time_storm() -> void: Game.unslow("bubble")

# ---- low gravity
func _start_low_gravity() -> void: _left = 18.0; arena.scenery.burst = 0.8
func _step_low_gravity(delta: float) -> void:
	var f := Game.up * Game.GRAVITY * delta; var p = Game.player; var k := smoothstep(0.0, 1.5, _t) * smoothstep(0.0, 2.0, _left)
	if is_instance_valid(p) and not p.is_on_floor(): p.impulse(f * 0.62 * k)
	for e in Game.enemies: if is_instance_valid(e) and not e.flying and not e.is_boss and not e.is_on_floor(): e.velocity += f * 0.7 * k
	_tick -= delta
	if _tick <= 0.0 and k > 0.5:            # now and then everything hops
		_tick = 3.0
		for e in Game.enemies: if is_instance_valid(e) and not e.flying and not e.is_boss and e.is_on_floor(): e.velocity += Game.up * randf_range(7, 12); e.global_position += Game.up * 0.15

# ---- laser grid
func _start_laser_grid() -> void:
	_left = 21.0; _tick = 1.2
func _step_laser_grid(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0 and _left > 6.0:
		_tick = 2.7; var a: float = arena.rnd.randi_range(0, 7) * PI / 4; var hi: bool = arena.rnd.randf() < 0.45; var n := Vector3(sin(a), 0, cos(a)); var m := Node3D.new(); m.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; m.basis = Basis(Vector3.UP, a); add_child(m); _bag.append(m); var hs := []; var col := Color(1, 0.06, 0.2) if not hi else Color(1, 0.5, 0.05); var R: float = arena.radius + 12.0
		for y: float in arena.levels():
			var h := y + (1.45 if hi else 0.55); hs.append(h)
			for k in 2:
				var q := MeshInstance3D.new(); q.mesh = WorldMeshes.get_mesh("box" if k == 0 else "quad"); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if k == 0: q.material_override = WorldScenery.material("glow", 0, 2, "", {"col": col, "power": 5.0}); q.transform = Transform3D(Basis().scaled(Vector3(R * 2.0, 0.13, 0.13)), Vector3(0, h, 0))
				else: q.material_override = WorldScenery.material("curtain", 0, 2, "", {"col": col, "up": 1.0 if hi else 0.0}); q.transform = Transform3D(Basis().scaled(Vector3(R * 2.0, 1.1, 1)), Vector3(0, h + (0.55 if hi else -0.5), 0))
				m.add_child(q)
		_data.append({"n": n, "x": -R - 14.0, "node": m, "hs": hs, "hit": {}, "R": R}); Audio.play("laser_hum")
	for l in _data.duplicate():
		var was: float = l.x; l.x += delta * (21.0 + Game.depth() * 0.35); l.node.position = l.n * l.x
		var p = Game.player
		if is_instance_valid(p):
			var d: float = p.global_position.dot(l.n); var tall := 0.95 if p.sliding else 1.75
			if d > was - 0.3 and d < l.x + 0.3:
				for h: float in l.hs:
					if p.global_position.y < h and p.global_position.y + tall > h: _hurt_player(14, p.global_position - l.n * 3.0, "THE LASER GRID"); FX.hit_spark(p.center(), l.n, null)
		for e in Game.enemies.duplicate():
			if not is_instance_valid(e) or e.dead or l.hit.has(e.get_instance_id()): continue
			var c: Vector3 = e.center(); var d := c.dot(l.n)
			if d > was and d <= l.x:
				for h: float in l.hs:
					if absf(c.y - h) < e.radius + 0.5: l.hit[e.get_instance_id()] = true; Combat.damage(e, world_hit(18, c, l.n, 8.0)); FX.lightning(c, c + Vector3.UP * 2.0, Color(1, 0.1, 0.2)); break
		if l.x > l.R + 16.0: l.node.queue_free(); _bag.erase(l.node); _data.erase(l)

# ---- blackout
func _start_blackout() -> void: _left = 15.0; arena.scenery.dark_to = 1.0; Audio.play("collapse", null, 0.5)
func _step_blackout(_d: float) -> void: if _left < 1.2: arena.scenery.dark_to = 0.0
func _stop_blackout() -> void: arena.scenery.dark_to = 0.0

# ---- black hole
func _start_black_hole() -> void:
	_left = 14.0; var c := Vector3(0, arena.b.top * 0.25 + 9.0, 0)
	for i in 12:
		if not arena.b.blocked(c, 3.5): break
		c.y += 2.0
	var m := _mesh("ball", WorldScenery.material("hole", 0, 2, "", {"col": Color(0.6, 0.3, 1.0)}), Transform3D(Basis(), c)); m.scale = Vector3.ONE * 0.1; m.create_tween().tween_property(m, "scale", Vector3.ONE * 22.0, 1.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); var fx = FX.black_hole(c, 6.0, 14.0); if fx: m.visible = true
	_data = [c]; Audio.play("gravity_flip", c, 0.6); FX.distort(c, 20.0, 1.5)
func _step_black_hole(delta: float) -> void:
	var c: Vector3 = _data[0]; var k := smoothstep(0.5, 2.5, _t); var p = Game.player; _tick -= delta; var tick := _tick <= 0.0
	if tick: _tick = 0.4
	if is_instance_valid(p) and not p.dead:
		var d: Vector3 = c - p.center(); var l := d.length(); p.impulse(d / maxf(l, 1.0) * k * clampf(30.0 - l * 0.38, 4.0, 26.0) * delta)
		if l < 4.0 and _t > 1.8: _hurt_player(16, c, "THE SINGULARITY"); p.launch(-d.normalized() * 34.0 + Game.up * 10.0)
	for e in Game.enemies.duplicate():
		if not is_instance_valid(e) or e.dead or e.is_boss: continue
		var d: Vector3 = c - e.center(); var l := d.length(); e.push += d / maxf(l, 1.0) * k * clampf(95.0 - l * 1.3, 8.0, 95.0) * (1.0 - e.knock_resist * 0.6) * delta
		if l < 4.5 and tick: Combat.damage(e, world_hit(45, e.center())); FX.lightning(c, e.center(), Color(0.7, 0.3, 1.0))
	Swarm.pull(c, 45.0, 30.0 * k)
	for s: Shot in Shots.list:
		var d := c - s.pos; var l := d.length()
		if l < 26.0 and not s.friendly: s.vel += d / maxf(l, 1.0) * 34.0 * delta
	if tick and k > 0.5: arena.scenery.burst = 0.25
func _stop_black_hole() -> void:
	if _data.is_empty(): return
	var c: Vector3 = _data[0]; FX.explosion(c, Color(0.7, 0.4, 1.0), 12.0); FX.ring(c, Color(0.7, 0.4, 1.0), 40.0, 0.9); FX.shake(0.8, c); Audio.play("meteor", c, 0.6); Combat.blast(c, 20.0, world_hit(60, c, Vector3.UP, 30.0), 0.7); arena.wave(c)
	var p = Game.player
	if is_instance_valid(p) and p.center().distance_to(c) < 22.0: p.impulse((p.center() - c).normalized() * 18.0)

# ---- pillars
func _start_pillars() -> void: _left = 22.0; FX.shake(0.6)
func _step_pillars(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0 and _left > 9.0:
		_tick = 2.6; Audio.play("event_warn", null, 0.8, -6.0)
		var n := 0
		for i in 16:
			if n >= 5: break
			var pos: Vector3 = arena.spawn_floor(0.0); var d: WorldBuilder.Deck = arena.b.deck_at(pos)
			if d == null or d.dist(pos) > -2.8 or arena.b.blocked(pos + Vector3(0, 4, 0), 3.0) or _near_pad(pos): continue
			n += 1; FX.telegraph_circle(pos, 2.6, 1.3, Color(1, 0.65, 0.1)); _rise(pos, _token)
	for q in _data:
		q.t += delta; var h: float = q.h; var k := clampf(q.t / 0.22, 0.0, 1.0); var y := h * (1.0 - pow(1.0 - k, 3.0))
		if q.t > 9.0: y = h * maxf(0.0, 1.0 - (q.t - 9.0) * 0.7)
		q.body.position = q.p + Vector3(0, y - h * 0.5 - 0.1, 0)
		if not q.on and q.t > 0.3:
			var p = Game.player; var clear: bool = not is_instance_valid(p) or Vector2(p.global_position.x - q.p.x, p.global_position.z - q.p.z).length() > 3.3 or p.global_position.y > q.p.y + h or p.global_position.y < q.p.y - 2.5
			if clear: q.on = true; q.body.collision_layer = 1
		if q.t > 10.5: q.body.queue_free(); _bag.erase(q.body)
	_data = _data.filter(func(q): return q.t <= 10.5)
func _near_pad(p: Vector3) -> bool:
	for d in arena.b.pads: if d[0].distance_to(p) < 5.0: return true
	return false
func _rise(pos: Vector3, tok: int) -> void:
	await _wait(1.3)
	if not _ok(tok): return
	var h: float = arena.rnd.randf_range(4.0, 9.0); var b := AnimatableBody3D.new(); b.sync_to_physics = false; b.collision_layer = 0; b.collision_mask = 0; var c := CollisionShape3D.new(); c.shape = arena.b.shape("hex", Vector3(4.4, h, 4.4)); b.add_child(c); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = WorldMeshes.get_mesh("hex"); mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3(4.4, h, 4.4)), Vector3.ZERO)); mm.set_instance_color(0, Color(1, 0.6, 0.1)); mm.set_instance_custom_data(0, Color(2, 0.3, 1.4, 0)); var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = arena.b.mat; b.add_child(i); b.position = pos - Vector3(0, h, 0); add_child(b); b.reset_physics_interpolation(); _bag.append(b); _data.append({"body": b, "p": pos, "h": h, "t": 0.0, "on": false})
	FX.ring(pos, Color(1, 0.7, 0.2), 6.0); FX.shake(0.35, pos); Audio.play("collapse", pos, 1.3); var p = Game.player
	if is_instance_valid(p) and Vector2(p.global_position.x - pos.x, p.global_position.z - pos.z).length() < 2.8 and absf(p.global_position.y - pos.y) < 2.5: p.launch(Vector3(p.velocity.x, 31.0, p.velocity.z)); Style.add(15.0, "ERUPTION")
	for e in Game.enemies.duplicate():
		if is_instance_valid(e) and not e.dead and not e.is_boss and e.global_position.distance_to(pos) < 3.6: e.push += Vector3.UP * 30.0; Combat.damage(e, world_hit(40, pos))

# ---- null rain
func _start_neon_rain() -> void:
	_left = 20.0; _tick = 3.2
	for i in 5:
		var pos: Vector3 = arena.spawn_floor(0.0) if i > 0 or not is_instance_valid(Game.player) else Game.player.global_position; var r := 7.5; var m := _mesh("tube", WorldScenery.material("beam", 0, 2, "", {"col": Color(0.25, 1.0, 0.65), "power": 0.28, "fade_ends": 0.05, "speed": -0.5}), Transform3D(Basis(), pos + Vector3(0, 32, 0))); m.scale = Vector3(0.1, 70, 0.1); m.create_tween().tween_property(m, "scale", Vector3(r * 2, 70, r * 2), 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); _data.append([m, pos, r, arena.rnd.randf() * TAU])
	var l := []; for i in [200, 500, 900, 1400][arena.scenery.quality]: l.append([Transform3D(), Vector3.ONE, Color()])
	var rain: MultiMeshInstance3D = arena.scenery.many("quad", l, WorldScenery.material("dust", 0, 2, "", {"drift": Vector3(3, -52, 2), "box": 46.0, "size": 0.05, "stretch": 2.6, "wobble": 0.0, "col": Color(1.0, 0.1, 0.35), "amount": 1.0})); _bag.append(rain)
func _step_neon_rain(delta: float) -> void:
	var p = Game.player; var safe := false
	for c in _data:
		var q: Vector3 = c[1] + Vector3(sin(_t * 0.4 + c[3]), 0, cos(_t * 0.33 + c[3])) * 5.0 * smoothstep(3.0, 6.0, _t); c[0].position = q + Vector3(0, 32, 0)
		if is_instance_valid(p) and Vector2(p.global_position.x - q.x, p.global_position.z - q.z).length() < c[2]: safe = true
	if safe and is_instance_valid(p): p.hp = minf(p.stats.v("max_hp"), p.hp + 3.0 * delta * p.stats.v("heal_mult"))
	_tick -= delta
	if _tick <= 0.0:
		_tick = 1.1
		if not safe and is_instance_valid(p): _hurt_player(4, p.global_position + Vector3.UP * 5, "THE NULL RAIN")
		for e in Game.enemies.duplicate():
			if not is_instance_valid(e) or e.dead or e.is_boss: continue
			var dry: bool = _data.any(func(c): return Vector2(e.global_position.x - c[0].position.x, e.global_position.z - c[0].position.z).length() < c[2])
			if not dry: Combat.damage(e, world_hit(2, e.center()))
