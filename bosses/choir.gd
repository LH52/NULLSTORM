extends Boss
## Sector 2. Thousands of hexagons that sing: one swarm, many bodies, and every blow lands on the beat.
var mat: ShaderMaterial
var mmi: MultiMeshInstance3D
var form := "cloud"
var morph := 1.0
var morph_time := 1.0
var at := Transform3D(Basis(), Vector3(0, 26, -12))      ## where the form stands now
var goal := Transform3D(Basis(), Vector3(0, 26, -12))
var follow := 3.0
var _prev := Transform3D()
var old := Transform3D()                                 ## where the last form stood
var old_pull := 0.0
var pull := 0.0
var pull_goal := 0.0
var _pull := 0.0
var mouth := 0.0
var _mouth := 0.0
var spin := 0.0
var _spin := 0.0
var bodies := {}                                         ## form -> BossPart
var core: BossPart
var core_at := Vector3.ZERO                              ## in the form's space
var bq: Array = []                                       ## [beats left, callable]
var idle := "sphere"
var hooks := {}
var rip := 9.0
var anger := 0.0
var want_gen := ["cloud", "sphere", "face", "spear", "hand", "hands", "drill", "wheels", "sponge", "fist"]
const CORE := {"cloud": Vector3(0, 0, 0), "sphere": Vector3(0, 1.8, 17.5), "face": Vector3(0, 21.5, 7), "spear": Vector3(0, 0, 66), "hand": Vector3(0, 7.5, 2), "fist": Vector3(0, 8, 2), "hands": Vector3(0, 30, -6), "drill": Vector3(0, 42, 0), "wheels": Vector3.ZERO, "sponge": Vector3(0, 0, 0)}
func hurt_mult() -> float: return super() * .85      # the owner found it far too hard: it teaches timing, it does not punish
func _init() -> void: sector = 2; color = Color(1, .12, .65); enter_time = 5.0; death_time = 4.6
func build() -> void:
	mat = BossFX.mat("choir"); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = ChoirForms.mesh(); mm.instance_count = ChoirForms.count()
	for i in mm.instance_count: mm.set_instance_transform(i, Transform3D())
	mmi = MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = mat; mmi.custom_aabb = AABB(Vector3.ONE * -250, Vector3.ONE * 500); mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mmi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(mmi)
	ChoirForms.form("cloud"); ChoirForms.form("sphere"); _tex("pa", "da", "cloud"); _tex("pb", "db", "cloud")
	var sph := SphereShape3D.new(); sph.radius = 18; _body("sphere", [[sph, Transform3D()]], 18)
	_body("face", [[_box(44, 54, 14), Transform3D()], [_box(14, 20, 8), Transform3D(Basis(), Vector3(0, 0, 8))]], 26)
	for f in ["hand", "fist"]:
		var l := [[_box(19, 9, 22), Transform3D(Basis(), Vector3(0, 0, 2))], [_box(8, 8, 16), Transform3D(Basis(), Vector3(0, 1, -14))]]
		for c in ChoirForms._hand(f == "fist").slice(4): var k := CapsuleShape3D.new(); k.radius = c[2] * .9; k.height = (c[0] as Vector3).distance_to(c[1]) + c[2] * 2; l.append([k, Transform3D(BossFX.along(c[0], c[1]), (c[0] + c[1]) * .5)])
		_body(f, l, 15)
	var cap := CapsuleShape3D.new(); cap.radius = 2.4; cap.height = 62; _body("spear", [[cap, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, 31))]], 20, false)
	var l2 := []
	for i in 5: var c := CylinderShape3D.new(); c.radius = 2.0 + i * 3.4; c.height = 8; l2.append([c, Transform3D(Basis(), Vector3(0, 4 + i * 7.6, 0))])
	_body("drill", l2, 16); var mid := SphereShape3D.new(); mid.radius = 6.0; _body("wheels", [[mid, Transform3D()]], 8, false); bodies.wheels.weak(1.6)
	_body("hands", [[_box(13, 46, 24), Transform3D(Basis(), Vector3(-9, 18, 0))], [_box(13, 46, 24), Transform3D(Basis(), Vector3(9, 18, 0))]], 20, false)
	_body("sponge", [[_box(17, 57, 17), Transform3D(Basis(), Vector3(20, 0, 20))], [_box(17, 57, 17), Transform3D(Basis(), Vector3(-20, 0, 20))], [_box(17, 57, 17), Transform3D(Basis(), Vector3(20, 0, -20))], [_box(17, 57, 17), Transform3D(Basis(), Vector3(-20, 0, -20))], [_box(57, 17, 57), Transform3D(Basis(), Vector3(0, 20, 0))], [_box(57, 17, 57), Transform3D(Basis(), Vector3(0, -20, 0))]], 30)
	for k in bodies: bodies[k].enable(false)
	var cs := SphereShape3D.new(); cs.radius = 4.0; core = BossPart.make(self, cs, false); core.size = 4.0; core.weak(2.4); core.aim = 3.0; add_child(core)
	core.mesh = BossFX.inst(BossFX.ball(3.0, 32), BossFX.mat("plasma", {"col_a": Color(1, .8, .2), "col_b": Color(1, .25, .05), "scale": .7}), core)
	var ck := BossMesh.new()                     # the golden cage of the Cantor
	for i in 12: var v := ChoirForms.fib(i, 12); ck.crystal(Transform3D(BossFX.along(Vector3.ZERO, v), v * 4.3), 4, .5, 2.4, 1.0, Color(.3, 0, 1, 0), Color(2, 0, 1, 0))
	var cm := BossFX.inst(ck.commit(), BossFX.mat("armor", {"col_a": Color(1, .7, .1), "col_b": Color(1, .7, .1), "base": Color(.5, .4, .1)}), core); cm.name = "cage"
	for f in {"sphere": [Vector3(0, 19, 3), Vector3(16, 9, 8), Vector3(-16, 9, 8)], "face": [Vector3(-20, 14, 10), Vector3(20, 14, 10), Vector3(0, 30, 8)], "hand": [Vector3(0, 9, -8)], "drill": [Vector3(15, 34, 0), Vector3(-15, 34, 0)], "sponge": [Vector3(0, 30, 24), Vector3(24, 0, 29), Vector3(-24, 0, 29)]}:
		hooks[f] = []
	for h in [["sphere", Vector3(0, 21, 3)], ["sphere", Vector3(18, 10, 8)], ["sphere", Vector3(-18, 10, 8)], ["face", Vector3(-20, 16, 12)], ["face", Vector3(20, 16, 12)], ["hand", Vector3(0, 10, -8)], ["drill", Vector3(17, 36, 0)], ["drill", Vector3(-17, 36, 0)], ["sponge", Vector3(0, 31, 24)], ["sponge", Vector3(0, 0, 31)], ["wheels", Vector3(0, 9, 0)]]:
		var k := hook(self, h[1]); k.set_meta("at", h[1]); hooks.get_or_add(h[0], []).append(k); k.enable(false)
	_prev = at
func _box(x: float, y: float, z: float) -> BoxShape3D: var b := BoxShape3D.new(); b.size = Vector3(x, y, z); return b
func _body(f: String, shapes: Array, size: float, solid := true) -> void:
	var p := BossPart.make(self, null, solid); p.size = size; p.mult = .6; p.mesh = mmi; p.aim = .6
	for s in shapes: p.add_shape(s[0], s[1])
	add_child(p); bodies[f] = p
func _tex(a: String, b: String, f: String) -> void: var t := ChoirForms.form(f); mat.set_shader_parameter(a, t[0]); mat.set_shader_parameter(b, t[1])
## Fly into another shape. where: null = stay here
func become(f: String, beats := 2.0, where = null, swirl := 16.0) -> void:
	if f == form and where == null: return
	_tex("pa", "da", form); _tex("pb", "db", f)
	for k in hooks.get(form, []): k.enable(false)
	if bodies.has(form): bodies[form].enable(false)
	old = at; old_pull = _pull; form = f; morph = 0.0; morph_time = beats * bsec(); mat.set_shader_parameter("swirl", swirl); _solid = false
	if where != null: at = where; goal = where
	pull = 0.0; _pull = 0.0; mouth = 0.0; spin = 0.0; _spin = 0.0; follow = 3.0; _prev = at; Audio.play("summon", at.origin); FX.distort(at.origin, 26, .5)
var _solid := false
func entrance(t: float, _d: float) -> void:
	if t > 1.0 and form == "cloud": become("sphere", 5, null, 40.0)
	if t > 4.0 and not has_meta("roar"): set_meta("roar", 1); Audio.play("boss_roar", at.origin); FX.ring(at.origin, color, 60, .8); FX.shake(.7); rip = 0.0
func animate(delta: float) -> void:
	if want_gen and clock > .3: ChoirForms.form(want_gen.pop_front())
	_prev = at; var w := 1.0 - exp(-delta * follow); at = Transform3D(Basis(at.basis.get_rotation_quaternion().slerp(goal.basis.get_rotation_quaternion(), w)), at.origin.lerp(goal.origin, w))
	morph = minf(1.0, morph + delta / maxf(.05, morph_time)); _mouth = lerpf(_mouth, mouth, 1.0 - exp(-delta * 9.0)); _pull = lerpf(_pull, pull, 1.0 - exp(-delta * (22.0 if pull < _pull else 4.0))); _spin += spin * delta; rip += delta
	if morph >= .85 and not _solid and mode != "blown" and not dead:
		_solid = true
		if bodies.has(form): bodies[form].enable(true)
		for k in hooks.get(form, []): k.enable(true)
	if bodies.has(form):
		bodies[form].transform = now()
		if form == "hands": for i in 2: bodies.hands.get_child(i).position.x = (9 + _pull) * (1 if i else -1)
	for k in hooks.get(form, []): k.position = at * k.get_meta("at")
	if form == "sphere" and opening <= 0.0 and mode == "fight": var d := flat(player_pos() - at.origin); if d.length() > 4.0: goal.basis = Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.RIGHT, .42)      # the face looks down at you
	var c: Vector3 = CORE[form]
	if form == "sphere" and opening <= 0.0: c = Basis(Vector3.UP, sin(clock * .7) * .5) * c
	core.position = core.position.lerp(at * c, 1.0 - exp(-delta * 10.0)); (core.get_node("cage") as Node3D).rotate(Vector3(.3, 1, .1).normalized(), delta * 2.0); core_pos = at.origin
	mat.set_shader_parameter("anger", lerpf(anger, 1.0, .0))
func now() -> Transform3D: return at * Transform3D(Basis(Vector3.UP, _spin), Vector3.ZERO)
func _process(delta: float) -> void:
	super(delta); var f := Engine.get_physics_interpolation_fraction(); var x := _prev.interpolate_with(at, f) * Transform3D(Basis(Vector3.UP, _spin), Vector3.ZERO)
	mat.set_shader_parameter("xa", old); mat.set_shader_parameter("xb", x); mat.set_shader_parameter("morph", morph); mat.set_shader_parameter("clock", clock); mat.set_shader_parameter("mouth", _mouth); mat.set_shader_parameter("pull_a", old_pull); mat.set_shader_parameter("pull_b", _pull)
	mat.set_shader_parameter("ripple", Vector4(rip_at.x, rip_at.y, rip_at.z, rip))
var rip_at := Vector3.ZERO
func on_hurt(hit: Hit) -> void: if rip > .25: rip = 0.0; rip_at = hit.pos

# ---- the score ----
func beats(n: float, fn: Callable) -> void: bq.append([n, fn])
func cancel() -> void: super(); bq.clear()
func on_beat(_i: int) -> void:
	for x in bq.duplicate():
		x[0] -= 1.0
		if x[0] <= 0.0 and x in bq: bq.erase(x); x[1].call()
func rounds() -> Array: return [[["pulse", "spear"], ["sing", "spear"]], [["hand", "clap", "sing"], ["march", "drill", "hand"]], [["sponge", "wheels", "clap"], ["march", "medley"]]][phase]
func texts() -> Dictionary: return {"pulse": ["RINGS", "GO THROUGH THE GAP"], "sing": ["SONG", "STEP TO THE DARK SQUARES"], "spear": ["SPEAR, THREE TIMES", "MOVE WHEN THE LINE STOPS"], "hand": ["HAND, THREE TIMES", "GET OUT OF THE CIRCLE"], "clap": ["CLAP, THREE TIMES", "OUT OF THE LANE"], "drill": ["DRILL", "RUN, JUMP THE WAVES"], "march": ["WALL", "THROUGH THE MOUTH"], "wheels": ["WHEELS", "TURN WITH THE BEAMS"], "sponge": ["CUBE, THREE TIMES", "STAND IN ITS TUNNELS"], "medley": ["EVERYTHING", "SPEAR, FIST, CLAP, RINGS"]}
func settle() -> void:                         # between attacks it is always the same ball
	mouth = 0.0; spin = 0.0; pull = 0.0
	if form != "sphere": become("sphere", 2, _home(24), 10.0)
	else: goal = _home(24); follow = 2.5
func tire(on: bool) -> void:                   # sinks to the floor, the golden heart toward you
	if not on: return
	var o := (flat(player_pos()) + flat(Vector3(0, 0, -14) - player_pos()).normalized() * 36.0).limit_length(40.0); var d := flat(player_pos() - o); var b := Basis(Vector3.UP, atan2(d.x, d.z)); become("sphere", 2.5, Transform3D(b, o + Vector3.UP * 13.0), 10.0); follow = 2.0
func _home(y := 26.0) -> Transform3D: return Transform3D(Basis(), Vector3(0, y, -14))
func atk_pulse() -> float:                     # rings of voices with a door that turns
	become("sphere", 2, _home(19)); var n := 30; var g := Game.rng.randi() % n; var w: int = [-1, 1].pick_random()
	for k in 6: beats(3 + k * 2, func():
		ring_shots(at.origin + Vector3.DOWN * 9, n, 14.0, 0.0, 8, g + k * 2 * w, Vector3.UP, -.42 if k % 2 else -.3, 10.0, Color(1, .1, .6) if k % 2 else Color(1, .8, .3)); rip = 0.0; rip_at = at.origin; Audio.play("enemy_shoot", at.origin)
		if k % 3 == 2: wave(Vector3(at.origin.x, 0, at.origin.z), 20.0); FX.shake(.3))
	return 15.0 * bsec()
func atk_sing() -> float:                      # columns of light: marked on one beat, real on the next but one
	become("face", 3, Transform3D(Basis(), Vector3(0, 30, -58))); Audio.play("boss_charge", at.origin); var bars := 5 + phase; var side: int = Game.rng.randi() % 2
	for k in bars: beats(4 + k * 2, func():
		mouth = 1.0 - mouth; var mark := (k + side) % 2; var px := player_pos()
		for x in range(-3, 4): for z in range(-3, 4):
			if posmod(x + z, 2) != mark or Vector2(x, z).length() > 3.7: continue
			var p := Vector3(x * 13.0, 0, z * 13.0)
			if p.distance_to(px) > 40.0 and (x + z * 3 + k) % 3: continue
			beam(p + Vector3.DOWN, p + Vector3.UP * 70, 7.0, bsec() * 2.0, .2, 12.0, color).snd = "boss_laser" if x == 0 else "")
	beats(5 + bars * 2, func(): mouth = 0.0)
	return (7.0 + bars * 2) * bsec()
func _aim(from: Vector3, to: Vector3) -> Transform3D: return Transform3D(toward(to - from), from)
func atk_spear() -> float:                     # aims for three beats, flies on the fourth
	var a0 := randf() * TAU
	for r in 3:
		beats(1 + r * 7, func(): var a := a0 + r * 2.1; become("spear", 1.6, _aim(Vector3(cos(a) * 46, 26, sin(a) * 46), player_pos()), 8.0))
		for k in 2: beats(2.5 + r * 7 + k * .9, func(): goal = _aim(at.origin, player_pos() + player_vel() * .3); follow = 12.0; Audio.play("boss_charge", at.origin, 1.0 + k * .2))
		beats(4 + r * 7, func(): var to := floor_under(player_pos() + player_vel() * .25); goal = _aim(at.origin, to); follow = 30.0; set_meta("to", to); FX.telegraph_line(at.origin, to, 5.0, 2 * bsec(), color); FX.telegraph_circle(to, 8.0, 2 * bsec(), color))
		beats(6 + r * 7, func(): var to: Vector3 = get_meta("to"); _dash(to); slam(to, 8.0, 19.0); ring_shots(to + Vector3.UP * 1.2, 9, 12.0))
	return 22.0 * bsec()
func _dash(to: Vector3) -> void:
	var from := at.origin; goal = _aim(from, to); goal.origin = to; follow = 40.0; FX.beam(from, to, color, 2.0, .3)
	if BossFX.alive_player() and BossFX.player_dist(from, to) < 3.5: hit_player(19.0, from)
func atk_hand() -> float:                      # the hand of god. Climb its back while it rests
	become("hand", 2, Transform3D(Basis(), player_pos() + Vector3(0, 36, -6)))
	for r in 3:
		var fist := r == 2
		for k in 2: beats(2 + r * 7 + k, func(): if form == "hand" or form == "fist": goal = Transform3D(Basis(Vector3.UP, sin(k * 1.5) * .3) * Basis(Vector3.RIGHT, -.25), player_pos() * Vector3(1, 0, 1) + Vector3(0, 34, -4)); follow = 7.0; Audio.play("countdown", at.origin))
		if fist: beats(3 + r * 7, func(): become("fist", 1, null, 4.0))
		beats(3.9 + r * 7, func(): set_meta("to", flat(at.origin)); FX.telegraph_circle(flat(at.origin) + Vector3.BACK * 5, 13.0, 2 * bsec(), color); goal = Transform3D(Basis(Vector3.RIGHT, .3), flat(at.origin) + Vector3.UP * 44))
		beats(6 + r * 7, func():
			var to: Vector3 = get_meta("to"); goal = Transform3D(Basis(), to + Vector3.UP * 4.5); follow = 34.0; after(.06, func(): slam(to + Vector3.BACK * 5, 13.0, 19.0); if fist: after(.3, func(): wave(to, 22.0))))
	return 23.0 * bsec()
func atk_clap() -> float:
	become("hands", 2, Transform3D(Basis(), flat(player_pos()) + Vector3.DOWN * 3)); pull = 26.0; var turns := [0.0, PI / 2, PI / 4]
	for r in 3:
		for k in 2: beats(1.5 + r * 5 + k, func(): pull = 26.0; goal = Transform3D(Basis(Vector3.UP, turns[r]), flat(player_pos()) + Vector3.DOWN * 3); follow = 6.0)
		beats(3 + r * 5, func(): var d: Vector3 = goal.basis.x * 24.0; var o := flat(goal.origin); FX.telegraph_line(o - d, o + d, 20.0, 2 * bsec(), color); Audio.play("boss_charge", o))
		beats(5 + r * 5, func():
			pull = 0.0; var o := flat(goal.origin); after(.1, func():
				Audio.play("boss_slam", o); FX.shake(.9, o); FX.explosion(o + Vector3.UP * 8, color, 12.0); FX.ring(o + Vector3.UP * 12, color, 40, .5, goal.basis.x); var l := goal.affine_inverse() * player_pos()
				if absf(l.x) < 9.0 and absf(l.z) < 10.0 and l.y < 44.0: hit_player(20.0, o); Game.player.impulse(goal.basis.z * 26.0 * (1 if l.z > 0 else -1) + Vector3.UP * 12)
				ring_shots(o + Vector3.UP * 3, 10, 12.0, 0.0, 4)))
	return 19.0 * bsec()
func atk_drill() -> float:                     # bores into the floor and hunts you
	var p := flat(player_pos()); become("drill", 2, Transform3D(Basis(), p + Vector3.UP * 30)); spin = 3.0; FX.telegraph_circle(p, 9.0, 3 * bsec(), color); var on := [false]
	beats(3, func(): spin = 14.0; goal = Transform3D(Basis(), p + Vector3.DOWN * 4); follow = 20.0; after(.12, func(): slam(p, 10.0); on[0] = true))
	during(13 * bsec(), func(_t, d: float):
		if not on[0] or form != "drill": return
		var v := flat(player_pos() - at.origin); goal.origin += v.normalized() * 7.5 * d; goal.origin = flat(goal.origin).limit_length(56) + Vector3.DOWN * 4; goal.basis = Basis(Vector3(v.z, 0, -v.x).normalized() if v.length() > .5 else Vector3.RIGHT, .14); FX.shake(.15, at.origin)
		if v.length() < 7.0 and player_pos().y < 30: hit_player(12.0, at.origin); Game.player.impulse(v.normalized() * 26.0 + Vector3.UP * 9))
	for k in 5: beats(5 + k * 2, func(): wave(flat(at.origin), 19.0, 60.0, 11.0); ring_shots(flat(at.origin) + Vector3.UP * 1.3, 8, 15.0, k * .3, 0, 0, Vector3.UP, .25, 9.0, null, "shard"); Audio.play("boss_slam", at.origin))
	beats(14, func(): goal.origin.y = 24; on[0] = false)
	return 16.0 * bsec()
func atk_march() -> float:                     # a wall with a face crosses the arena. The way through is its mouth
	var s: float = -1.0 if player_pos().z > 0 else 1.0; var b := Basis() if s < 0 else Basis(Vector3.UP, PI); var y := 20.5; become("face", 3, Transform3D(b, Vector3(0, y, 62 * s))); mouth = 1.0; Audio.play("boss_roar", at.origin); var used := [false]
	beats(4, func():
		bodies.face.enable(false); follow = 60.0; Audio.play("boss_charge", at.origin)
		during(11 * bsec(), func(t: float, _d):
			mouth = 1.3; var z := 62.0 * s - 124.0 * s * t / (11 * bsec()); goal = Transform3D(b, Vector3(sin(t * .8) * 9.0, y, z)); FX.shake(.12); var l := player_pos() - at.origin
			if used[0] or absf(l.z) > 4.0 or absf(l.x) > 25.0 or l.y > 29: return
			if absf(l.x) < 10.5 and l.y < -9.5: return          # inside the mouth
			used[0] = true; hit_player(20.0, at.origin); Game.player.impulse(Vector3(0, 14, -30 * s))))
	for k in 4: beats(5 + k * 2, func(): for i in 2: var h := at * Vector3(-10 + 20 * i, 4, 9); bullet(h, (player_pos() - h).normalized() * 17.0, 8.0, Color(1, .8, .35), "star", 2.4))
	return 17.0 * bsec()
func atk_wheels() -> float:                    # the wheels turn, each ring fires from its eyes
	become("wheels", 3, _home(25)); var w: float = [-1.0, 1.0].pick_random()
	for i in 4: beam(Vector3.ZERO, Vector3.ONE, 1.6, 5.0 * bsec(), 11.0 * bsec(), 13.0, Color(1, .8, .35) if i % 2 else color, func(t: float) -> Array: var a := TAU * i / 4.0 + w * maxf(t, 0.0) * .42; return [at.origin, flat(at.origin) + Vector3(cos(a) * 75, 1.0 + 7.0 * float(i % 2) * absf(sin(t)), sin(a) * 75)]).snd = "boss_beam" if i == 0 else ""
	for k in 6: beats(4 + k * 2, func(): ring_shots(at.origin, 14, 13.0 + 3 * (k % 2), k * .17, 2, k * 3, Basis(Vector3.BACK, .35 * sin(k)) * Vector3.UP, -.5, 9.0, Color(1, .1, .25)))
	beats(10, func(): wave(flat(at.origin), 21.0))
	return 18.0 * bsec()
func atk_sponge() -> float:                    # an endless cube falls again and again. Its tunnels are safe
	become("sponge", 3, Transform3D(Basis(), Vector3(0, 60, 0)))
	for r in 3:
		beats(3 + r * 5, func(): goal = Transform3D(Basis(Vector3.UP, r * PI / 2), flat(player_pos()) * .8 + Vector3(0, 56, 0)); follow = 5.0)
		beats(5 + r * 5, func(): var o := flat(goal.origin); set_meta("to", o); for q in 4: FX.telegraph_circle(o + Basis(Vector3.UP, r * PI / 2) * Vector3(20 * (1 if q % 2 else -1), 0, 20 * (1 if q > 1 else -1)), 12.5, 2 * bsec(), color))
		beats(7 + r * 5, func():
			var o: Vector3 = get_meta("to"); bodies.sponge.enable(false); goal.origin = o + Vector3.UP * 26; follow = 26.0
			after(.12, func():
				FX.shake(1.0); Audio.play("boss_slam", o); var l := (goal.affine_inverse() * player_pos()).abs(); wave(o, 21.0, 80.0)
				for q in 4: FX.explosion(o + Vector3(24 * (1 if q % 2 else -1), 0, 24 * (1 if q > 1 else -1)), color, 9.0)
				if l.x < 28.5 and l.z < 28.5 and not (l.x < 11.5 or l.z < 11.5): hit_player(21.0, o); Game.player.impulse((flat(player_pos() - o).normalized() + Vector3.UP) * 24))
			after(.5, func(): if form == "sponge" and not dead and mode == "fight": goal.origin.y += 24; follow = 2.5))
	return 21.0 * bsec()
func atk_medley() -> float:                    # everything, faster
	beats(1, func(): become("spear", 1.5, _aim(Vector3(40, 30, -30), player_pos()), 8.0))
	beats(3, func(): var to := floor_under(player_pos()); set_meta("to", to); goal = _aim(at.origin, to); follow = 30.0; FX.telegraph_line(at.origin, to, 5.0, bsec(), color); FX.telegraph_circle(to, 8.0, bsec(), color))
	beats(4, func(): _dash(get_meta("to")); slam(get_meta("to"), 8.0, 17.0))
	beats(5, func(): become("fist", 1.5, Transform3D(Basis(), flat(player_pos()) + Vector3(0, 38, -4)), 8.0))
	beats(7, func(): var to := flat(player_pos()); set_meta("to", to); goal = Transform3D(Basis(), to + Vector3(0, 40, -5)); follow = 20.0; FX.telegraph_circle(to, 13.0, bsec(), color))
	beats(8, func(): var to: Vector3 = get_meta("to"); goal.origin = to + Vector3(0, 4.5, -5); follow = 34.0; after(.06, func(): slam(to, 13.0, 19.0)))
	beats(9, func(): become("hands", 1.5, Transform3D(Basis(Vector3.UP, PI / 2), flat(player_pos()) + Vector3.DOWN * 3), 8.0); pull = 26.0)
	beats(11, func(): var o := flat(at.origin); FX.telegraph_line(o - Vector3(0, 0, 24), o + Vector3(0, 0, 24), 22.0, bsec(), color))
	beats(12, func(): pull = 0.0; after(.1, func(): var o := flat(at.origin); slam(o + Vector3.UP * 4, 12.0, 20.0)))
	beats(13, func(): become("sphere", 1.5, _home(20), 30.0))
	for k in 2: beats(15 + k * 2, func(): ring_shots(at.origin + Vector3.DOWN * 9, 28, 15.0, k * .05, 8, k * 4, Vector3.UP, -.4))
	return 19.0 * bsec()

func begin_shift(p: int) -> float:
	bq.clear(); anger = .45 * p; mat.set_shader_parameter("anger", anger); Audio.play("boss_roar", at.origin)
	become("cloud" if p == 2 else "wheels", 2, Transform3D(Basis(), Vector3(0, 24, 0)), 60.0); spin = 1.5
	beats(4, func(): become("face", 3, Transform3D(Basis(), Vector3(0, 31, -52)), 50.0)); beats(7, func(): mouth = 1.0; Audio.play("boss_roar", at.origin); FX.ring(at.origin, color, 70, .8, Vector3.BACK); FX.shake(.9); FX.distort(at.origin, 50, .7)); beats(9, func(): mouth = 0.0)
	if p == 2: color = Color(.75, .15, 1); beats(10, func(): become("sponge", 2, Transform3D(Basis(Vector3(1, 1, 0).normalized(), .7), Vector3(0, 38, -6)))); return 12.5 * bsec()
	return 10.0 * bsec()
func death(t: float, _d: float) -> void:       # it can no longer decide what it is
	var k := int(t / .42)
	if k != get_meta("k", -1) and t < death_time - .5: set_meta("k", k); become(["face", "spear", "hand", "wheels", "drill", "sponge", "sphere"][k % 7], .7, Transform3D(Basis(Vector3.UP, randf() * .6), Vector3(0, 28, -8)), 14.0); mouth = 1.0; rip = 0.0; rip_at = at.origin
	anger = minf(1.0, t / 3.0); mat.set_shader_parameter("anger", anger)
func burst() -> void:
	mode = "blown"; become("sphere", .2, Transform3D(Basis(), Vector3(0, 28, -8))); melt(core.mesh, .5); (core.get_node("cage") as Node3D).hide()
	create_tween().tween_method(func(x: float): mat.set_shader_parameter("burst", x), 0.0, 2.0, 3.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	for f in hooks: for k in hooks[f]: k.enable(false)
