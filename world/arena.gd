class_name Arena extends Node3D
## One room: floor, sky, events, gates. The pieces live in builder.gd (geometry), layouts.gd (shapes), scenery.gd (sky and light), features.gd (pads, rings), world_events.gd, portal.gd
signal portal_entered(index: int)
var player_start := Transform3D(Basis(), Vector3(0, 1, 30))
var radius := 60.0                  ## the fight happens inside this distance from the origin
var sector := 0
var kind := "fight"                 ## "fight" "elite" "horde" "trial" "shop" "boss" "rest"
var layout := ""
var _rng: RandomNumberGenerator
var rnd := RandomNumberGenerator.new()      ## for things during the fight, so that Game.rng stays the same for a seed
var b: WorldBuilder
var scenery: WorldScenery
var features: WorldFeatures
var events: WorldEvents
var mat: ShaderMaterial
var ceiling_y := 40.0
var build_ms := 0.0
var unfixed := 0                    ## platforms nobody can reach (tests want 0)
var _portals: Array = []
var _up_body: StaticBody3D
var _net_body: StaticBody3D
var _up_mat: ShaderMaterial
var _net_mat: ShaderMaterial
var _up_mesh: Node3D
var _net_mesh: Node3D
var _wave_r := 999.0
var _levels: Array = []
var _rank := 0

static func _static_init() -> void: WorldMeshes.warm()
func build(sector_: int, kind_: String, rng: RandomNumberGenerator, _layout := "") -> void:
	var t0 := Time.get_ticks_usec(); sector = sector_ % 5; kind = kind_; _rng = rng; rnd.seed = rng.randi()
	scenery = WorldScenery.new(); add_child(scenery); scenery.setup(sector, kind, rng)
	mat = WorldScenery.material("arena", sector, scenery.quality, "", {"noise_tex": WorldMeshes.noise(), "assemble": 0.0})
	if kind == "trial": mat.set_shader_parameter("glitch_col", Color(1.0, 0.02, 0.12, 0.75))
	b = WorldBuilder.new(self, rng, sector); b.mat = mat
	layout = _layout if _layout != "" else "shop" if kind == "shop" else "boss" if kind == "boss" else WorldLayouts.pick(sector, kind, rng)
	WorldLayouts.make(layout, b); radius = b.extent
	_start(); unfixed = b.connect_all() if kind != "shop" else 0; b.finish(); scenery.finish_shafts()
	features = WorldFeatures.new(); add_child(features); features.setup(self, b)
	events = WorldEvents.new(); events.arena = self; add_child(events)
	ceiling_y = maxf(36.0, b.top + 11.0); _energy_floors(); _lamps()
	if kind == "shop": _shop()
	create_tween().tween_method(func(x: float): mat.set_shader_parameter("assemble", x), 0.0, 1.0, 1.9)
	Events.style_changed.connect(_style); build_ms = (Time.get_ticks_usec() - t0) / 1000.0
func _start() -> void:
	var d := b.deck_at(b.start, 5.0); var p := b.start
	if d:
		p = d.closest(p); p.y = d.c.y
		if d.dist(p) > -2.0: p = p.move_toward(d.c, 2.5)
		for i in 60:
			if b.free_at(p, 1.2): break
			p = b.random_on(d, rnd, 2.0)
		d.busy = true
	b.start = p; var look := -p; look.y = 0.0
	if look.length() < 1.0: look = Vector3.FORWARD
	player_start = Transform3D(Basis.looking_at(look.normalized()), p + Vector3(0, 0.25, 0))
func _lamps() -> void:             # a little colored light where it helps the picture most
	var hi := b.decks.duplicate(); hi.sort_custom(func(x, y): return x.area > y.area); var n := 0; var used: Array[Vector3] = []
	for d in hi:
		if n >= 4: break
		if used.any(func(u): return u.distance_to(d.c) < 26.0): continue
		used.append(d.c); scenery.lamp(d.c + Vector3(0, 7.0, 0), Game.accent_a if n % 2 == 0 else Game.accent_b, 30.0, 1.1 if sector != 4 else 0.7); n += 1
func is_out(p: Vector3) -> bool:       ## fell off
	if b == null: return false
	if Vector2(p.x, p.z).length() > radius + 130.0: return true
	if Game.up.y > 0.0: return p.y < b.bottom - 32.0 or p.y > ceiling_y + 170.0
	return p.y > ceiling_y + 30.0 or p.y < b.bottom - 170.0

# ---- spawn points: computed from the plan of the arena, so they are right at once and cost next to nothing
func _far_enough(p: Vector3, dist: float) -> bool: return not is_instance_valid(Game.player) or p.distance_to(Game.player.global_position) >= dist
func spawn_floor(away := 12.0) -> Vector3:
	if Game.up.y < 0.0: return _ceiling_point(away)
	var total := 0.0
	for d in b.decks: if d.state == 0 and d.inr > 2.0: total += d.area
	for i in 60:
		var r := rnd.randf() * total; var pick: WorldBuilder.Deck = null
		for d in b.decks:
			if d.state != 0 or d.inr <= 2.0: continue
			r -= d.area
			if r <= 0.0: pick = d; break
		if pick == null: continue
		var p := b.random_on(pick, rnd, 1.8)
		if _far_enough(p, away) and b.free_at(p, 1.1, 3.0): return p + Vector3(0, 0.2, 0)
	return _spare(away)
func _spare(away: float) -> Vector3:      # very crowded: take the best platform middle
	var best := b.start; var bd := -1.0
	for d in b.decks:
		if d.state != 0: continue
		for i in 4:
			var p := b.random_on(d, rnd, 1.5) if i > 0 else d.c
			if b.free_at(p, 1.0) and (_far_enough(p, away) or bd < 0.0): best = p; bd = 1.0
	return best + Vector3(0, 0.2, 0)
func _ceiling_point(away: float) -> Vector3:
	for i in 30:
		var a := rnd.randf() * TAU; var r := sqrt(rnd.randf()) * (radius - 4.0); var p := Vector3(cos(a) * r, ceiling_y - 0.2, sin(a) * r)
		if _far_enough(p, away) and not _hung.any(func(h): return Vector2(h.x - p.x, h.z - p.z).length() < 4.0): return p
	return Vector3(0, ceiling_y - 0.2, 0)
var _hung: Array = []
func spawn_point(where := "ground") -> Vector3:      ## "ground" "air" "edge" "boss". Never inside a wall, and not within 12 m of the player
	match where:
		"air":
			for i in 40:
				var a := rnd.randf() * TAU; var r := sqrt(rnd.randf()) * radius * 0.8; var p := Vector3(cos(a) * r, rnd.randf_range(8.0, minf(25.0, ceiling_y - 7.0)), sin(a) * r)
				if _far_enough(p, 12.0) and not b.blocked(p, 3.0): return p
			return Vector3(0, ceiling_y - 6.0, 0)
		"edge":
			var best := spawn_floor()
			for i in 7:
				var p := spawn_floor()
				if Vector2(p.x, p.z).length() > Vector2(best.x, best.z).length(): best = p
			return best
		"boss":
			if Game.up.y < 0.0: return Vector3(0, ceiling_y - 0.2, 0)
			var d := b.deck_at(Vector3.ZERO, 6.0)
			if d:
				var c := d.closest(Vector3.ZERO); c.y = d.c.y
				if b.free_at(c, 2.5, 6.0): return c + Vector3(0, 0.2, 0)
			for i in 30:
				var p := spawn_floor(16.0)
				if p.length() < radius * 0.6 and b.free_at(p, 2.5, 6.0): return p
	return spawn_floor()
func levels() -> Array:             ## the floor heights of this arena, merged to at most six (laser grid)
	if _levels.is_empty():
		var area := {}
		for d in b.decks: var k := snappedf(d.c.y, 0.5); area[k] = area.get(k, 0.0) + d.area
		var ks := area.keys(); ks.sort_custom(func(x, y): return area[x] > area[y]); _levels = ks.slice(0, 6)
	return _levels

# ---- floors of light: the ceiling for the gravity flip and the net below
func _energy_floors() -> void:
	var R := radius + 8.0; _up_mat = WorldScenery.material("energy", 0, 2, "", {"col": Color(0.55, 0.25, 1.0), "grow": 0.0}); _net_mat = WorldScenery.material("energy", 0, 2, "", {"col": Color(0.15, 0.75, 1.0), "grow": 0.0, "solid": 0.7})
	_up_body = _plate(R, ceiling_y + 1.0); _net_body = _plate(R + 22.0, b.bottom - 4.0); _up_mesh = Node3D.new(); _net_mesh = Node3D.new(); add_child(_up_mesh); add_child(_net_mesh); _sheet(_up_mesh, R, ceiling_y + 1.0, _up_mat); _sheet(_net_mesh, R + 22.0, b.bottom - 4.0, _net_mat); _up_mesh.visible = false; _net_mesh.visible = false
	for i in 13:                    # things to hide behind, hanging down
		var a := TAU * i / 13.0 + rnd.randf_range(-0.15, 0.15); var r := [14.0, 30.0, 46.0][i % 3] as float; var h := rnd.randf_range(1.6, 7.0); var w := rnd.randf_range(3.0, 6.0); var p := Vector3(cos(a) * r, ceiling_y - h * 0.5, sin(a) * r)
		if r > radius - 5.0: continue
		_hung.append(p); b.collide(_up_body, "hex", Transform3D(Basis(), p - _up_body.position), Vector3(w, h, w)); var m := MeshInstance3D.new(); m.mesh = WorldMeshes.get_mesh("hex"); m.material_override = _up_mat; m.transform = Transform3D(Basis().scaled(Vector3(w, h, w)), p); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _up_mesh.add_child(m)
func _plate(r: float, y: float) -> StaticBody3D:
	var s := StaticBody3D.new(); s.collision_layer = 0; s.collision_mask = 0; s.position.y = y; b.collide(s, "round", Transform3D(), Vector3(r * 2, 2, r * 2)); add_child(s); return s
func _sheet(p: Node3D, r: float, y: float, m: Material) -> void:
	var i := MeshInstance3D.new(); i.mesh = WorldMeshes.get_mesh("round"); i.material_override = m; i.transform = Transform3D(Basis().scaled(Vector3(r * 2, 2, r * 2)), Vector3(0, y, 0)); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(i)
func ceiling(on: bool) -> void: _show(_up_body, _up_mesh, _up_mat, on, 1.3)
func net(on: bool) -> void: _show(_net_body, _net_mesh, _net_mat, on, 0.5)
func _show(body: StaticBody3D, mesh: Node3D, m: ShaderMaterial, on: bool, time: float) -> void:
	if on == mesh.visible and (body.collision_layer == 1) == on: return
	if on: mesh.visible = true; body.collision_layer = 1
	else: body.collision_layer = 0
	var far := radius + 45.0; var t := create_tween(); t.tween_method(func(x: float): m.set_shader_parameter("grow", x), 0.0 if on else far, far if on else 0.0, time)
	if not on: t.tween_callback(func(): mesh.visible = body.collision_layer == 1)

# ---- reactions
func wave(from: Vector3) -> void:    ## a ring of light runs over the floor
	mat.set_shader_parameter("wave_from", from); _wave_r = 0.0
func _style(rank: int, _v: float) -> void:
	if rank > _rank and is_instance_valid(Game.player) and Game.playing(): scenery.burst = 0.35 + rank * 0.08; wave(Game.player.global_position)
	_rank = rank
func _process(delta: float) -> void:
	scenery.frame(delta)
	if _wave_r < 400.0: _wave_r += delta * 65.0; mat.set_shader_parameter("wave_r", _wave_r)
func start_event(name := "") -> void: events.start(name)       ## a wild world event. "" picks one
func stop_events() -> void: events.stop()
func set_boss_mode(on: bool) -> void: scenery.boss_to = 1.0 if on else 0.0
func cleared() -> void:              ## the fight is over: calm down
	if kind == "boss": _warm_next()
	stop_events(); scenery.boss_to = 0.0; create_tween().tween_property(scenery, "calm", 1.0, 2.5); scenery.burst = 0.9; wave(Game.player.global_position if is_instance_valid(Game.player) else Vector3.ZERO)

func _warm_next() -> void:           # the floor material of the next sector compiles now, in the quiet after the boss, and not behind the loading fade
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = WorldMeshes.get_mesh("box"); mm.instance_count = 1; mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * 0.01), Vector3(0, b.bottom - 20.0, 0)))
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = WorldScenery.material("arena", (sector + 1) % 5, scenery.quality, "", {"noise_tex": WorldMeshes.noise()}); i.extra_cull_margin = 200.0; add_child(i)
# ---- gates
func open_portals(options: Array) -> void:   ## options: [{title, text, color, icon}]. Emits portal_entered when the player flies through one
	close_portals(); var spots := portal_spots(options.size()); Audio.play("portal_open"); FX.shake(0.3); var p = Game.player
	for i in options.size():
		var g := WorldPortal.new(); var size := 1.35 if options.size() == 1 else 1.0; g.position = spots[i] + Vector3(0, 4.3 * size, 0); var to: Vector3 = ((p.global_position if is_instance_valid(p) else Vector3.ZERO) - spots[i]); g.rotation.y = atan2(to.x, to.z); add_child(g); g.setup(options[i], size); _portals.append(g); g.entered.connect(_through.bind(i)); wave(spots[i]); FX.ring(spots[i] + Vector3(0, 0.3, 0), options[i].get("color", Color.WHITE), 12.0, 0.8)
func close_portals() -> void:
	for g in _portals: if is_instance_valid(g): g.close()
	_portals.clear()
func _through(i: int) -> void:
	var g: WorldPortal = _portals[i]; Audio.play("portal_enter"); FX.flash(g.color, 0.6, 0.5); FX.glitch(0.4, 0.4)
	for o in _portals: if o != g: o.close()
	for o in _portals: o.used = true
	portal_entered.emit(i)
## Places for n gates: in front of the player, on a floor, with space around, apart from each other
func portal_spots(n: int) -> Array:
	var from := b.start; var fwd := Vector3.FORWARD; var p = Game.player
	if is_instance_valid(p): from = p.global_position; fwd = p.aim_dir() * Vector3(1, 0, 1); fwd = fwd.normalized() if fwd.length() > 0.05 else Vector3.FORWARD
	var out := []; var right := Vector3.UP.cross(-fwd) * 1.0
	for i in n:
		var side := (i - (n - 1) * 0.5) * 13.0; var want := 0.0; var best := Vector3.INF; var bs := 1e9
		for tier in 3:               # first near and in view, then anywhere
			for k in 40:
				var r := rnd.randf_range(13.0, 24.0 + tier * 12.0); want = atan2(side, r); var a := want + rnd.randf_range(-0.25, 0.25) * (1.0 + tier * 3.0); var q := from + (fwd * cos(a) + right * sin(a)) * r
				for d in b.decks:
					if d.state == 2 or d.dist(q) > -3.0 or d.inr < 4.0: continue
					var s := Vector3(q.x, d.c.y, q.z); var dy := s.y - from.y; var score := absf(r - 18.0) * 0.5 + absf(dy) * (1.6 if dy > 0 else 0.9) + absf(a - want) * 14.0
					if score >= bs or out.any(func(o): return o.distance_to(s) < 11.5): continue
					if b.pads.any(func(x): return x[0].distance_to(s) < 4.5): continue
					var flat := (s - from) * Vector3(1, 0, 1)
					for o in out: if flat.angle_to((o - from) * Vector3(1, 0, 1)) < 0.34: score += 14.0      # do not hide behind each other
					if score >= bs or not b.free_at(s, 3.0, 9.0): continue
					for m in range(2, 10): if b.blocked((from + Vector3.UP * 1.6).lerp(s + Vector3.UP * 4.3, m * 0.1), 0.3): score += 9.0; break
					if score >= bs: continue
					bs = score; best = s
			if best != Vector3.INF and bs < 14.0 + tier * 16.0: break
		if best == Vector3.INF:      # no room at all: any platform that is big enough
			for d in b.decks:
				if d.inr <= 4.0 or d.state == 2: continue
				for k in 12:
					var q := d.c if k == 0 else b.random_on(d, rnd, 3.2)
					if b.free_at(q, 2.6, 7.0) and not out.any(func(o): return o.distance_to(q) < 9.0): best = q; break
				if best != Vector3.INF: break
		if best == Vector3.INF: best = b.start + Vector3((i - 1) * 8.0, 0, 0)
		out.append(best)
	return out
func _shop() -> void:
	var m := WorldMerchant.new(); var h := Node3D.new(); h.position = Vector3(0, 2, -50); h.scale = Vector3.ONE * 1.3; add_child(h); h.add_child(m); scenery.calm = 1.0

func outro() -> void:                ## await it: tears the arena apart behind the player
	stop_events(); close_portals(); var hole := MeshInstance3D.new(); var c := Vector3(0, 70, -170); hole.mesh = WorldMeshes.get_mesh("ball"); hole.material_override = WorldScenery.material("hole", 0, 2, "", {"col": Game.accent_a, "power": 1.6}); hole.position = c; hole.scale = Vector3.ONE; hole.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; add_child(hole)
	mat.set_shader_parameter("tear_to", c); Audio.play("gravity_flip", null, 0.5); FX.shake(1.0); scenery.calm = 0.0; var p = Game.player; features.visible = false
	var t := create_tween().set_parallel(); t.tween_property(hole, "scale", Vector3.ONE * 190.0, 6.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN); t.tween_method(func(x: float): mat.set_shader_parameter("tear", x); scenery.burst = x, 0.0, 1.0, 6.5)
	if is_instance_valid(p): p.invuln = 12.0; p.launch(Vector3(0, 30, 0))
	var s := 0.0
	while s < 6.5 and is_inside_tree():
		await get_tree().physics_frame
		var d := get_physics_process_delta_time(); s += d
		if is_instance_valid(p) and not p.dead: p.impulse((c - p.global_position).normalized() * 9.0 * d + Vector3.UP * Game.GRAVITY * d * (1.0 if p.velocity.y < 14.0 else 0.4)); if fmod(s, 0.5) < d: FX.shake(0.2 + s * 0.1)
	FX.flash(Color.WHITE, 1.0, 1.5)
func _exit_tree() -> void:
	Game.unslow("bubble"); RenderingServer.global_shader_parameter_set("w_dark", 0.0)
