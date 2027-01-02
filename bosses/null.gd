extends Boss
## Sector 4, the end. The black hole opens its eye and breaks the rules: gravity, time, the screen, your own echo.
## Last phase: the floor falls away and you rise into it.
var hole: MeshInstance3D
var m_hole: ShaderMaterial
var body: BossPart
var pivot: Node3D
var at := Vector3(0, 44, -60)
var goal := Vector3(0, 30, -44)
var pace := 1.2
var at_v := Vector3.ZERO
var size := .5
var size_goal := 16.0
var open := 0.0
var open_goal := 0.0
var gaze := Vector2.ZERO
var arms: Array[BossTendril] = []
var stones: Array = []            ## {p: BossPart, a, r, h}
var frozen: Array = []            ## shots that wait
var serpent: SerpentParts.Snake
var serpent_on := 0.0
var flipped := false
var ceil_y := 40.0
var own_ceiling: StaticBody3D
var raft: AnimatableBody3D
var raft_mesh: MeshInstance3D
var raft_on := false
var rising := false
var tunnel: MeshInstance3D
var m_tun: ShaderMaterial
var fall := 0.0
var fall_speed := .7
var echo_i := 0
var wells: Array = []
const RAFT := 34.0
const VIOLET := Color(.62, .3, 1)
func _init() -> void: sector = 4; color = Color(.72, .42, 1); enter_time = 6.0; death_time = 6.0; parry_reach = 14.0
func build() -> void:
	m_hole = BossFX.mat("hole"); pivot = Node3D.new(); model.add_child(pivot); hole = BossFX.inst(BossFX.quad(2.0), m_hole, pivot); hole.sorting_offset = -60; hole.custom_aabb = AABB(Vector3.ONE * -1.5, Vector3.ONE * 3)
	var s := SphereShape3D.new(); s.radius = 12; body = BossPart.make(self, s, false); body.size = 12; body.mult = .6; body.aim = 2.0; body.mesh = hole; model.add_child(body)
	var mt := BossFX.mat("tendril", {"dark": 1.0, "col_a": Color(.66, .35, 1), "col_b": Color(.2, .05, .6)})
	for i in 8: arms.append(BossTendril.make(self, i, mt, 2.2, func(n: int) -> Vector3: var a := TAU * n / 8.0; return at + _facing() * Vector3(cos(a), sin(a), 0) * size * 1.25, func(n: int, c: float) -> Vector3: var a := TAU * n / 8.0 + sin(c * .4 + n * 2.0) * .5; return at + _facing() * Vector3(cos(a), sin(a), .5 * sin(c * .7 + n)) * size * (2.9 + .5 * sin(c * .8 + n * 1.7))))
	var dark := BossFX.mat("armor", {"col_a": Color(.7, .45, 1), "col_b": Color(1, .95, 1), "base": Color(.02, .015, .03), "panel": .5})
	for i in 9:                                    # broken pieces of the arena in its orbit: stand on them, grapple them
		var k := BossMesh.new(); k.rock(300 + i, 1.0, 1, .25, Vector3(1.5, .34, 1.1), 6, Color(0, 0, .6, .9)); k.crystal(Transform3D(Basis(), Vector3(.2, -.3, 0)), 5, .5, .1, 1.3, Color(.05, 0, .6, .8), Color(.04, 0, .5, 0)); var mesh := k.commit(); var c := ConvexPolygonShape3D.new(); var pts := PackedVector3Array(); var src: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; var r := 3.6 + (i % 3)
		for n in range(0, src.size(), 3): if src[n].y > -.45: pts.append(src[n] * r)
		c.points = pts; var p := BossPart.make(self, c); p.size = r; p.mult = .15; p.aim = 0.0; model.add_child(p); p.mesh = BossFX.inst(mesh, dark, p); p.mesh.scale = Vector3.ONE * r; p.set_i("phase", i * .11); hook(p, Vector3(0, 3.0, 0)); stones.append({"p": p, "a": TAU * i / 9.0, "r": 27.0 + 7.0 * (i % 3), "h": 9.0 + 5.5 * (i % 4)}); p.position = Vector3(0, -50, 0)
	if is_instance_valid(Game.arena) and Game.arena.get("ceiling_y") != null: ceil_y = Game.arena.ceiling_y
	else:
		own_ceiling = StaticBody3D.new(); own_ceiling.collision_layer = 0; var cs := CollisionShape3D.new(); cs.shape = BoxShape3D.new(); cs.shape.size = Vector3(150, 2, 150); own_ceiling.add_child(cs); own_ceiling.position.y = ceil_y + 1; add_child(own_ceiling)
	# the throat and the raft of the last phase
	raft = AnimatableBody3D.new(); raft.sync_to_physics = false; raft.collision_layer = 0; raft.collision_mask = 0; var rc := CollisionShape3D.new(); rc.shape = CylinderShape3D.new(); rc.shape.radius = 24; rc.shape.height = 2; raft.add_child(rc); raft.position.y = RAFT - 1; model.add_child(raft)
	var rk := BossMesh.new(); rk.xf = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO); rk.loft([BossMesh.ngon(12, 24, 24, 1.0), BossMesh.ngon(12, 24.6, 24.6, .2), BossMesh.ngon(12, 17, 17, -3.0), BossMesh.ngon(12, 5, 5, -8)], [Color(1.2, 0, 1, 1), Color(0, 0, .4, 1), Color(.2, 0, .4, 1)], false)
	for r in 5: for i in 12: var a := TAU * i / 12.0; var b := TAU * (i + 1) / 12.0; var r0 := r * 4.8; var r1 := r0 + 4.8; rk.quad(Vector3(cos(a) * r0, sin(a) * r0, 1), Vector3(cos(b) * r0, sin(b) * r0, 1), Vector3(cos(b) * r1, sin(b) * r1, 1), Vector3(cos(a) * r1, sin(a) * r1, 1), Color(.35 if (i + r * 5) % 9 == 0 else 0.0, .0, .5 + .1 * ((i + r) % 3), .8), Vector3(0, 0, -30))
	raft_mesh = BossFX.inst(rk.commit(), dark, raft); raft_mesh.hide()
	var cy := CylinderMesh.new(); cy.top_radius = 37; cy.bottom_radius = 37; cy.height = 190; cy.cap_top = false; cy.cap_bottom = true; cy.radial_segments = 48; cy.rings = 12; m_tun = BossFX.mat("tunnel", {"fade": 1.0}); tunnel = BossFX.inst(cy, m_tun, model); tunnel.position.y = 99; tunnel.hide()
func _facing() -> Basis: var d := player_pos() - at; return Basis.looking_at(-d.normalized(), Vector3.UP if absf(d.normalized().y) < .98 else Vector3.FORWARD) if d.length() > 1.0 else Basis()
func entrance(t: float, _d: float) -> void:
	size_goal = .8 if t < 1.6 else 16.0; FX.shake(.06 + t * .03)
	if t > 1.6 and not has_meta("a"): set_meta("a", 1); Audio.play("collapse", at); FX.distort(at, 90, 1.5); FX.glitch(.5, .4); FX.flash(VIOLET, .4, .5)
	if t > 4.0 and not has_meta("b"): set_meta("b", 1); open_goal = 1.0; Audio.play("boss_eye", at); Audio.play("boss_roar", at); FX.ring(at, color, 110, 1.3, Vector3.BACK); FX.shake(1.0); FX.glitch(.8, .5)
	if t > 1.6 and BossFX.alive_player() and t < 4.0: Game.player.impulse(flat(at - player_pos()).normalized() * 12.0 * _d)

func animate(delta: float) -> void:
	var g := glide(at, at_v, goal + Vector3(sin(clock * .37) * 3.0, sin(clock * .6) * 1.5, 0), pace, delta); at = g[0]; at_v = g[1]; size = lerpf(size, size_goal, 1.0 - exp(-delta * 1.8)); open = lerpf(open, open_goal * (1.0 if fmod(clock, 7.0) > .16 or dead else 0.0), 1.0 - exp(-delta * 11.0))
	pivot.position = at; pivot.basis = Basis.from_scale(Vector3.ONE * size / .24); body.position = at; (body.get_child(0) as CollisionShape3D).shape.radius = maxf(.5, size * .97); body.size = size; core_pos = at; m_hole.set_shader_parameter("open", open); gaze = gaze.lerp(Vector2(sin(clock * .9), sin(clock * 1.3) * .5) * (.25 if mode == "fight" else 1.0), .05); m_hole.set_shader_parameter("gaze", gaze)
	if open > .5: body.set_meta("weak", 1.6)
	elif body.has_meta("weak"): body.remove_meta("weak")
	for a in arms: a.step(delta, clock)
	for s in stones:
		s.a += delta * 6.0 / s.r; var y: float = s.h + 1.5 * sin(clock * .7 + s.a) + (RAFT - 4.0 if rising else 0.0); var r: float = s.r if not rising else 28.5; if age < 3.0: y = lerpf(-40.0, y, inout(age / 3.0))
		if flipped: y = ceil_y - y
		s.p.position = s.p.position.lerp(Vector3(cos(s.a) * r, y, sin(s.a) * r), 1.0 - exp(-delta * 3.0)); s.p.rotation = Vector3(sin(clock * .5 + s.a) * .1, -s.a, 0)
	for w in wells.duplicate():
		w.t += delta; var v: Vector3 = w.at - player_pos(); var l := v.length()
		if BossFX.alive_player() and l < 20.0 and l > 1.0: Game.player.impulse(v / l * 46.0 * delta * (1.0 - l / 20.0))
		if w.t >= w.dur: wells.erase(w); FX.explosion(w.at, color, 7.0); Audio.play("explode_big", w.at); ring_shots(w.at, 14, 16.0, randf(), 0, 0, Vector3.UP, .0, 9.0); if BossFX.alive_player() and player_pos().distance_to(w.at) < 7.0: hit_player(22.0, w.at); Game.player.impulse(-v.normalized() * 24 + Game.up * 8)
	if serpent and serpent_on > 0.0:
		serpent_on -= delta; serpent.step(delta); var hp_ := serpent.head.global_position; if not dead and BossFX.alive_player() and player_pos().distance_to(hp_) < 6.5: hit_player(20.0, hp_)
		if serpent_on <= 0.0: _serpent_show(false)
	if rising or raft_on: _rise(delta)

# ---- attacks ----
func rounds() -> Array: return [[["stare", "lash", "wells"], ["spiral", "lash", "flip"]], [["echoes", "freeze", "lash"], ["echoes", "stare", "flip"]], [["grids", "debris", "iris"], ["echoes", "spiral", "grids"]]][phase]
func texts() -> Dictionary: return {"spiral": ["SPIRAL", "MOVE WITH THE ARMS"], "wells": ["LITTLE HOLES", "RUN OUT OF THEIR PULL"], "lash": ["WHIPS", "STEP ASIDE"], "stare": ["STARE", "KEEP RUNNING"], "iris": ["STARE", "KEEP RUNNING"], "flip": ["UP IS A LIE", "FIGHT ON THE CEILING"], "freeze": ["TIME OUT", "LEAVE BEFORE IT RUNS AGAIN"], "echoes": ["MEMORY", "YOU KNOW THIS ONE"], "grids": ["FALLING NETS", "STAND IN THE GAPS"], "debris": ["ROCK RAIN", "KEEP MOVING"]}
func settle() -> void:
	open_goal = .7
	if rising: goal = Vector3(0, RAFT + 62, 0); size_goal = 17.0; pace = 1.2
	else: _settle()
func tire(on: bool) -> void:                        # the eye comes down, wide open
	if not on: return
	open_goal = 1.5; pace = 1.3; size_goal = 12.0; goal = Vector3(0, RAFT + 36, 0) if rising else Vector3(0, 19, -32)
func atk_spiral() -> float:
	var n := 2 + phase; var w: float = [-1.0, 1.0].pick_random(); Audio.play("boss_charge", at); open_goal = 1.2
	for k in 34: after(.6 + k * .13, func():
		if k % 4 == 0: Audio.play("enemy_shoot", at, .7, -4.0)
		var d := (player_pos() - at).normalized(); var b := BossFX.along(Vector3.ZERO, d); for i in n: for j in 2: var a := TAU * i / n + w * k * .21 + j * .16; bullet(at + d * size, (d * 1.0 + (b.x * cos(a) + b.z * sin(a)) * (.1 + .5 * absf(sin(k * .19)))).normalized() * (21.0 + j * 3), 9.0, Color(.95, .9, 1) if j else VIOLET))
	after(5.4, func(): open_goal = 1.0); return 6.0
func atk_wells() -> float:                          # little holes that pull, then burst
	for i in 4: after(i * .9, func(): var p := player_pos() + flat(player_vel()) * .6 + Vector3(randfn(0, 3), 2, randfn(0, 3)); FX.black_hole(p, 3.0, 2.3, VIOLET); FX.telegraph_circle(floor_under(p), 7.0, 2.2, color); Audio.play("singularity", p); wells.append({"at": p, "t": 0.0, "dur": 2.25}))
	return 5.4
func atk_lash() -> float:
	for i in 6 + phase * 2: after(i * .55, func(): arms[(i * 3) % 8].lash(player_pos() + player_vel() * .3, .95))
	return 4.6 + phase
func atk_stare() -> float:                          # the gaze follows you, a little slower than you run
	var aim := [floor_under(player_pos()) + Vector3(0, 0, -18)]; Audio.play("boss_eye", at); open_goal = 1.4; m_hole.set_shader_parameter("power", 1.8)
	during(5.6, func(t: float, d: float): if t > 1.2: aim[0] = (aim[0] as Vector3).move_toward(floor_under(player_pos()), (13.0 + phase * 1.5) * d); if int(t * 30) % 4 == 0: FX.explosion(aim[0], color, 3.0); FX.shake(.15, aim[0]))
	beam(at, at, 4.5, 1.2, 4.4, 20.0, Color(.8, .6, 1), func(_t): return [at, (aim[0] as Vector3) - (at - (aim[0] as Vector3)).normalized() * 4.0]).snd = "boss_beam"; after(5.7, func(): open_goal = 1.0; m_hole.set_shader_parameter("power", 1.0)); return 6.4
func atk_iris() -> float: return atk_stare()
func atk_flip() -> float:                           # up is a lie
	if rising: return .1
	Events.announce.emit("UP IS A LIE", "", color); Audio.play("event_warn"); FX.glitch(.5, .5); goal = Vector3(0, ceil_y * .5, 0); size_goal = 7.0; pace = 2.0; _ceiling(true)
	after(2.2, func(): _flip(true))
	for k in 9: after(3.4 + k * .75, func(): ring_shots(at, 26, 15.0, k * .11, 4, k * 5, Vector3.UP, .45 if k % 2 else .2, 9.0, VIOLET if k % 2 else Color(.95, .9, 1)); if k % 3 == 1: wave(Vector3(0, ceil_y, 0), 21.0); Audio.play("boss_slam", Vector3(0, ceil_y, 0)))
	after(10.4, func(): FX.glitch(.4, .4); Audio.play("event_warn")); after(11.4, func(): _flip(false)); after(12.0, func(): _settle()); return 13.4
func _settle() -> void: goal = Vector3(0, 30, -44); size_goal = 16.0; pace = 1.2
func _ceiling(on: bool) -> void:
	if own_ceiling: own_ceiling.collision_layer = 1 if on else 0
	elif is_instance_valid(Game.arena) and Game.arena.has_method("ceiling"): Game.arena.ceiling(on)
func _flip(on: bool) -> void:
	if on == flipped: return
	flipped = on
	if (Game.up.y < 0.0) != on: Game.flip_gravity()
	Audio.play("gravity_flip"); FX.glitch(.7, .4); FX.shake(.7); FX.distort(at, 70, .8)
	if not on: _ceiling(false)
func atk_freeze() -> float:                         # time stops. Not for you
	var mine := []; Audio.play("boss_charge", at)
	for k in 22: after(.1 + k * .09, func(): for i in 3: var d := Vector3(randfn(0, 1), absf(randfn(0, .6)) + .1, randfn(0, 1)).normalized(); var p := player_pos() + d * randf_range(20, 34); mine.append(bullet(p, (player_pos() - p).normalized().rotated(Vector3.UP, randf_range(-.6, .6)) * 9.0, 11.0, Color(.95, .9, 1) if i else VIOLET, "shard", 2.3)))
	after(2.3, func():
		for s in mine: s.data["v"] = s.vel; s.vel = s.vel.normalized() * .01; s.age = 0.0; s.life = 14.0
		frozen = mine; Audio.play("focus_on"); FX.glitch(.35, .3); FX.chroma(.8); FX.flash(Color(.8, .8, 1), .25, .4); Events.announce.emit("TIME OUT", "", Color.WHITE); m_hole.set_shader_parameter("power", .25)
		for k in 3: after(.3 + k * .35, func():
			Audio.play("countdown", null, 1.0 + k * .2)
			for i in 12: var a := TAU * i / 12.0 + k * .26; var p := player_pos() + Vector3(cos(a) * 15, 1.0 + k * 3.2, sin(a) * 15); var s := bullet(p, (player_pos() - p).normalized() * .01, 11.0, Color(1, .25, .5), "shard", 2.6); s.life = 14.0; mine.append(s); FX.trail_puff(p, VIOLET, 1.0)))
	after(4.0, func():
		m_hole.set_shader_parameter("power", 1.0); Audio.play("focus_off"); FX.shake(.5); var t := player_pos() + player_vel() * .2; var n := 0
		for s in mine: if not s.dead and not s.friendly: n += 1; s.vel = (t + Vector3(randfn(0, 2), randfn(0, .6), randfn(0, 2)) - s.pos).normalized() * (26.0 if n % 3 else 17.0); s.age = 0.0; s.life = 4.0
		frozen = [])
	return 6.4
func atk_mirror() -> float:
	if not EnemyDB.LIST.has("echo") or Game.enemies.size() > 4 or rising: return .1
	Events.announce.emit("HELLO, YOU", "", Color.WHITE); FX.glitch(.5, .4)
	for s in 1: var e := EnemyDB.make("echo"); var p := flat(-player_pos()).limit_length(40) + Vector3(0, 8, 0); e.position = p; Game.arena.add_child.call_deferred(e); FX.sphere(p, Color.WHITE, 9, .6)
	return 3.0
func atk_echoes() -> float:                         # it remembers the other four
	echo_i += 1; FX.glitch(.45, .35); Audio.play("teleport", at)
	match echo_i % 4:
		1: return _echo_serpent()
		2: return _echo_king()
		3: return _echo_choir()
	return _echo_sun()
func _serpent_show(on: bool) -> void:
	for p in [serpent.head] + serpent.segs: p.visible = on
func _echo_serpent() -> float:
	if serpent == null:
		var a := BossFX.mat("armor", {"col_a": Color(.9, .85, 1), "col_b": Color(.6, .2, 1), "base": Color(.01, .0, .02), "glow": 1.3}); var old := parts.size(); serpent = SerpentParts.make(self, 16, 1.15, [a, a, BossFX.mat("plasma", {"col_a": Color(1, .9, 1), "col_b": Color(.5, .1, 1)})], false); serpent.ghost = true
		for p in parts.slice(old): p.aim = 0.0; p.enable(false)
	serpent.throat.hide(); serpent_on = 6.4; _serpent_show(true); var b := randf() * TAU
	for r in 3: after(r * 2.0, func():
		var a := b + r * 2.1; var o := Vector3(cos(a) * 66, floor_y + 24, sin(a) * 66); serpent.start(o, -flat(o).normalized()); serpent.speed = 5.0; serpent.open = 1.0; serpent.turn = .5; serpent.snap = 60.0; serpent.step(.001); for p in [serpent.head] + serpent.segs: p.reset_physics_interpolation()
		var to := floor_under(player_pos() + player_vel() * .3); serpent.dir = (to - o).normalized(); FX.telegraph_line(o, to, 7.0, .8, color); Audio.play("boss_roar", o); after(.8, func(): serpent.speed = 92.0); after(.8 + o.distance_to(to) / 92.0, func(): slam(to, 8.5, 22.0)))
	return 6.8
func _echo_king() -> float:
	for r in 3: after(r * 1.5, func():
		var to := floor_under(player_pos() + player_vel() * .3); FX.telegraph_circle(to, 12.0, 1.25, color); var k := BossFX.inst(BossFace.mask(11.0, 0), BossFX.mat("armor", {"col_a": Color(.9, .85, 1), "col_b": Color(.6, .2, 1), "base": Color(.03, .0, .06), "glow": 1.4}), haz); k.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; k.basis = Basis(Vector3.RIGHT, PI / 2); k.position = to + Vector3.UP * 70; Audio.play("boss_charge", to)
		during(1.25, func(t: float, _d): k.position = to + Vector3.UP * (4.0 + 60.0 * (1.0 - pow(t / 1.25, 5.0))), func(): if is_instance_valid(k): melt(k, .5); k.create_tween().tween_callback(k.queue_free).set_delay(.7))
		after(1.25, func(): slam(to, 12.0, 26.0)))
	return 5.4
func _echo_choir() -> float:
	var side: int = Game.rng.randi() % 2
	for k in 7: after(k * bsec() * 1.5, func():
		for x in range(-3, 4): for z in range(-3, 4): if posmod(x + z, 2) == (k + side) % 2 and Vector2(x, z).length() < (3.7 if not rising else 2.2): var p := Vector3(x * 13.0, floor_y, z * 13.0); beam(p + Vector3.DOWN, p + Vector3.UP * 60, 8.0, bsec() * 1.8, .22, 17.0, Color(.85, .75, 1) if k % 2 else VIOLET).snd = "boss_laser" if x == 0 else "")
	return 7 * bsec() * 1.5 + 1.0
func _echo_sun() -> float:
	var a := atan2(player_pos().z, player_pos().x) + PI; var o := Vector3(cos(a) * (62 if not rising else 31), floor_y + 20, sin(a) * (62 if not rising else 31)); var s := BossFX.inst(BossFX.ball(1.0, 32), BossFX.mat("sun", {"dwarf": 1.0}), haz); s.position = o; s.create_tween().tween_property(s, "scale", Vector3.ONE * 8.0, .8).from(Vector3.ONE * .1); var c := atan2(player_pos().z - o.z, player_pos().x - o.x); var w: float = [-1.0, 1.0].pick_random()
	for i in 2: beam(o, o, 3.4, 1.2 + i * 2.3, 2.1, 22.0, Color(.7, .8, 1), func(t: float) -> Array: var q := c + w * (1 - 2 * i) * (-.9 + 1.8 * inout(maxf(t, 0) / 2.1)); return [o, Vector3(o.x + cos(q) * 110, floor_y - 18, o.z + sin(q) * 110)]).snd = "boss_beam"
	after(5.8, func(): if is_instance_valid(s): FX.explosion(o, color, 10.0); s.queue_free()); return 6.2
# the ascent
func atk_grids() -> float:                          # nets of light fall past you: stand in the gaps
	var n := 6
	for g in 5:
		var turn := randf() * TAU; var w := .25 * (1 if g % 2 else -1); var kind := g % 2
		for i in n: beam(Vector3.ZERO, Vector3.ONE, 1.1, .5 + g * 1.15, 2.7, 17.0, VIOLET if kind else Color(1, .35, .7), func(t: float) -> Array:
			var y := RAFT + 52.0 - 26.0 * maxf(t, 0.0); var c := Vector3(0, y, 0); var a := turn + w * maxf(t, 0.0)
			if kind: a += TAU * i / n; return [c, c + Vector3(cos(a), 0, sin(a)) * 36]
			var x := Vector3(cos(a), 0, sin(a)); var z := Vector3(-sin(a), 0, cos(a)); var o := (i - 2.5) * 9.5; return [c + x * o - z * 34, c + x * o + z * 34]).snd = "boss_laser" if i == 0 else ""
	return 7.4
func atk_debris() -> float:
	var m := BossFX.mat("armor", {"col_a": Color(.8, .5, 1), "col_b": Color(1, .3, .6), "base": Color(.05, .03, .08), "rock": 1.0}); var k := BossMesh.new(); k.rock(77, 1.0, 2, .3, Vector3(1, .9, 1.1), 7, Color(0, 0, .6, 0)); var mesh := k.commit()
	for i in 9: after(i * .5, func(): var to := floor_under(player_pos() + flat(player_vel()) * .4) + Vector3(randfn(0, 3), 0, randfn(0, 3)) * float(i % 3); to = Vector3(0, to.y, 0) + flat(to).limit_length(23); var o := to + Vector3(randf_range(-8, 8), 62, randf_range(-8, 8)); FX.telegraph_circle(to, 6.0, 1.3, color); giant(o, (to - o) / 1.3, mesh, m, 3.0, 24.0, 0.0, 12.0).s.life = 3.0)
	return 5.6

# ---- phases ----
func begin_shift(p: int) -> float:
	m_hole.set_shader_parameter("rage", .5 * p); open_goal = .0
	if p == 1:
		after(.5, func(): open_goal = 1.4; if is_inside_tree(): add_child(NullCrash.new()); Audio.play("collapse"); Game.slow("crash", .06, 1.7); Game.player.invuln = maxf(Game.player.invuln, 1.2))
		after(.9, func(): _settle(); size_goal = 16.0; Audio.play("boss_roar", at); Audio.play("glass"); FX.shake(1.0); FX.glitch(1.0, .5); FX.ring(at, color, 120, 1.2, Vector3.BACK); atk_mirror.call_deferred())
		return 3.4
	for e in Game.enemies.duplicate(): if is_instance_valid(e) and e != self: e.die()
	_add_t = 1e9; Events.announce.emit("RISE", "INTO THE EYE", Color.WHITE); rising = true; floor_y = RAFT; raft_mesh.show(); tunnel.show(); raft.position.y = RAFT - 1; raft_mesh.scale = Vector3.ONE * .05; create_tween().tween_property(raft_mesh, "scale", Vector3.ONE, 2.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_method(func(x: float): m_tun.set_shader_parameter("fade", x), 1.0, 0.0, 2.6); goal = Vector3(0, RAFT + 62, 0); pace = 1.6; size_goal = 17.0; Audio.play("gravity_flip"); Audio.play("collapse"); FX.shake(1.0)
	after(3.4, func(): open_goal = 1.3; Audio.play("boss_eye", at); Audio.play("boss_roar", at); FX.shake(.9); FX.glitch(.8, .5)); m_tun.set_shader_parameter("rage", .6); return 5.0
func _rise(delta: float) -> void:                   # the throat rushes past; who falls is thrown back up
	fall_speed = lerpf(fall_speed, 1.6 if mode == "fight" else 3.0, delta * .5); fall += delta * fall_speed; m_tun.set_shader_parameter("fall", fall); FX.speed_lines(.35); if mode == "fight" and fmod(clock, 9.0) < delta: Pickup.drop("health", Vector3(randf_range(-14, 14), RAFT + 4, randf_range(-14, 14)), 10.0)
	if not BossFX.alive_player(): return
	var p = Game.player; var y: float = p.global_position.y
	if y > RAFT + .6: raft_on = true
	elif y < RAFT - 1.5: raft_on = false
	raft.collision_layer = 1 if raft_on and not dead else 0
	var o := flat(p.global_position)
	if o.length() > 33.0: p.impulse(-o.normalized() * 90.0 * delta)
	if not raft_on and not dead: p.launch(Vector3(-o.x * 1.2, clampf((RAFT + 7.0 - y) * 2.5, 14.0, 42.0), -o.z * 1.2)); p.invuln = maxf(p.invuln, .2)
func cancel() -> void:
	super(); wells.clear(); _flip(false); _ceiling(false); frozen = []; serpent_on = 0.0
	if serpent: _serpent_show(false)
	for a in arms: a.calm()
	m_hole.set_shader_parameter("power", 1.0)
	if not rising: _settle()
func end_shift(_p: int) -> void: open_goal = 1.0
func _exit_tree() -> void: super(); if flipped and Game.up.y < 0.0: Game.flip_gravity()
func death(t: float, delta: float) -> void:         # it pulls you in, and cannot bear what it swallowed
	rising = true; var k := t / death_time; open_goal = 1.5 + sin(t * 30) * .3; m_hole.set_shader_parameter("rage", 1.0 - k); m_hole.set_shader_parameter("power", 1.0 + k * 1.6); size_goal = 17.0 + 16.0 * k; FX.shake(.1 + k * .5); fall_speed = 3.0 + k * 8.0
	if fmod(t, .5) < delta: FX.glitch(.2 + k * .5, .2); FX.ring(at, [VIOLET, Color.WHITE, Color(0, 1, 1), Color(1, .2, .6)][int(t * 2) % 4], 50 + 60 * k, .9); FX.sphere(at, Color.WHITE, 30 + 40 * k, .6)
	if BossFX.alive_player() and tunnel.visible: var v := at + Vector3.DOWN * (size + 12) - player_pos(); Game.player.launch(v.limit_length(1.0) * minf(6.0 + t * 6.0, v.length() * 2.0) + Vector3(cos(t * 2), 0, sin(t * 2)) * 5.0)
func burst() -> void:
	mode = "blown"; size_goal = .01; pace = .1; open_goal = 0.0; create_tween().tween_method(func(x: float): m_hole.set_shader_parameter("fade", x), 1.0, 0.0, 1.4); create_tween().tween_method(func(x: float): m_tun.set_shader_parameter("fade", x), 0.0, 1.0, 1.6)
	raft_on = false; rising = false; raft.collision_layer = 0; raft_mesh.hide(); for a in arms: a.hide()
	for i in 7: FX.ring(at, Color.from_hsv(i / 7.0, .7, 1), 40 + i * 25.0, .8 + i * .2, Vector3(randfn(0, .5), 1, randfn(0, .5)).normalized()); FX.explosion(at + Vector3(randfn(0, 12), randfn(0, 12), randfn(0, 12)), Color.from_hsv(i / 7.0, .7, 1), 16.0)
	for s in stones: melt(s.p.mesh, 1.5, randf())
	if is_instance_valid(Game.arena): Game.arena.outro()
