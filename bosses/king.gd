extends Boss
## Sector 1. Forty-odd moon fragments that build a body: a colossus at the edge (climb the arm to the core in its chest),
## a walking spider over the arena (the core hangs below), and at last the whole moon with a face and two hands.
const HOME := Vector3(0, 0, -64)
const S := 1.32               ## size of the torso
var frags: Array = []          ## {p: BossPart, pos, rot: Quaternion, goal: Transform3D, k, vel, size}
var body: Array = []           ## indices by role in the colossus
var arms := [[], []]           ## shoulder to fist
var fists := [[], []]          ## main rock and knuckles
var form := "rubble"
var form_t := 0.0
var core: BossPart
var mask: BossPart
var upper: MeshInstance3D
var lower: MeshInstance3D
var crown: Node3D
var mask_size := 1.0
var mouth := 0.0
var _mouth := 0.0
var ribs_open := 0.0
var _ribs := 0.0
var lean := Vector3.ZERO
var fist_goal := [Vector3(-24, 14, -30), Vector3(24, 14, -30)]
var fist_pos := [Vector3(-24, -40, -30), Vector3(24, -40, -30)]
var fist_k := [3.0, 3.0]
var fist_v := [Vector3.ZERO, Vector3.ZERO]
var _lean := Vector3.ZERO      ## lean follows slowly: a mountain bends, it does not jump
var _lean_v := Vector3.ZERO
var step_side := 0
var _bare := 0.0               ## spider: how far the core hangs out
var fist_free := [true, true]
var feet: Array = []           ## {pos, from, to, t}
var spider := Vector3(0, 40, -20)
var spider_h := 17.0
var debris: ShaderMaterial
var dust := 0.25
var hooks: Array = []
var m_rock: ShaderMaterial
var rocks: Array = []
func _init() -> void: sector = 1; color = Color(1, .72, .15); enter_time = 5.5; death_time = 4.4; parry_reach = 12.0
func build() -> void:
	m_rock = BossFX.mat("armor", {"col_a": Color(1, .62, .1), "col_b": Color(.55, .1, 1), "base": Color(.16, .13, .17), "rock": 1.0})
	var m_mask := BossFX.mat("armor", {"col_a": Color(1, .66, .12), "col_b": Color(.75, .2, 1), "base": Color(.3, .2, .1), "panel": .07})
	for i in 7: var k := BossMesh.new(); k.rock(100 + i * 7, 1.0, 2, .3, Vector3(1, [1, .8, 1.15, .9, 1, .75, 1][i], [1, 1.1, .9, 1.25, 1.3, 1, .85][i]), 7, Color(0, 0, .7, .0)); rocks.append(k.commit())
	var add := func(at: Vector3, r: float, aim := .4) -> int:
		var i := frags.size(); var mesh: Mesh = rocks[i % rocks.size()]; var c := ConvexPolygonShape3D.new(); var pts := PackedVector3Array(); var src: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for n in range(0, src.size(), 5): pts.append(src[n] * r)
		c.points = pts; var p := BossPart.make(self, c); p.size = r; p.mult = .5; p.aim = aim; model.add_child(p); p.mesh = BossFX.inst(mesh, m_rock, p); p.mesh.scale = Vector3.ONE * r; p.set_i("phase", fmod(i * .381, 1.0))
		var a := i * 2.4; var s := Vector3(cos(a) * randf_range(20, 70), randf_range(-60, -25), sin(a) * randf_range(20, 70)); p.position = s
		frags.append({"p": p, "pos": s, "rot": Quaternion(Vector3(randf(), randf(), randf()).normalized(), randf() * TAU), "goal": Transform3D(Basis(), at), "k": 2.5, "size": r, "home": at, "base": Quaternion(Vector3(.3, 1, .2).normalized(), i * 1.7)}); return i
	# torso, home = offset from HOME
	for b in [[Vector3(0, 0, 0), 10.0], [Vector3(0, 12, -1), 8.5], [Vector3(-9.5, 24, -2), 9.5], [Vector3(9.5, 24, -2), 9.5], [Vector3(0, 35, -5), 9.5], [Vector3(-10, 13, -3), 5.5], [Vector3(10, 13, -3), 5.5], [Vector3(-20, 36, -1), 7.5], [Vector3(20, 36, -1), 7.5]]: body.append(add.call(b[0] * S, b[1] * S))
	for b in [[Vector3(-5.5, 27, 8), 3.4], [Vector3(5.5, 27, 8), 3.4], [Vector3(-5.5, 18, 8), 3.4], [Vector3(5.5, 18, 8), 3.4]]: body.append(add.call(b[0] * S, b[1] * S))     # ribs 9..12
	for s in 2:
		for i in 6: arms[s].append(add.call(Vector3.ZERO, [6.4, 5.6, 5.8, 5.4, 5.8, 6.2][i]))
		for i in 4: fists[s].append(add.call(Vector3.ZERO, [8.6, 4.0, 4.3, 4.0][i], 1.0))
	for i in 9: body.append(add.call(Vector3.ZERO, randf_range(2.6, 4.2), .2))       # loose pieces 13..21
	# gold grows out of the moon stone: shoulders, arms and knuckles
	var m_gold := BossFX.mat("armor", {"col_a": Color(1, .66, .12), "col_b": Color(.75, .2, 1), "base": Color(.34, .22, .1), "panel": .05})
	for i in body.slice(2, 9) + arms[0] + arms[1] + fists[0] + fists[1]:
		var gk := BossMesh.new(); var gr := RandomNumberGenerator.new(); gr.seed = 50 + i; var sz: float = frags[i].size
		for q in 5: var d := Vector3(gr.randfn(), gr.randfn(), gr.randfn()).normalized(); gk.crystal(Transform3D(BossFX.along(Vector3.ZERO, d), d * sz * .72), 5, sz * gr.randf_range(.1, .2), sz * gr.randf_range(.45, .95), sz * .2, Color(0, 0, .8, .8), Color(.12, 0, 1.2, .9))
		BossFX.inst(gk.commit(), m_gold, frags[i].p)
	var cs := SphereShape3D.new(); cs.radius = 4.6; core = BossPart.make(self, cs, false); core.size = 4.4; core.weak(2.4); core.aim = 3.0; model.add_child(core); core.position = Vector3(0, -40, -60)
	core.mesh = BossFX.inst(BossFX.ball(4.0, 32), BossFX.mat("plasma", {"col_a": Color(1, .55, .1), "col_b": Color(.6, 0, 1), "scale": .5}), core)
	var l := OmniLight3D.new(); l.light_color = Color(1, .6, .2); l.light_energy = 6.0; l.omni_range = 45.0; core.add_child(l)
	var ms := SphereShape3D.new(); ms.radius = 7.0; mask = BossPart.make(self, ms, false); mask.size = 7.0; mask.mult = .9; model.add_child(mask); mask.position = Vector3(0, -60, -60)
	var face := Node3D.new(); face.name = "face"; mask.add_child(face); upper = BossFX.inst(BossFace.mask(7.0, 1), m_mask, face); lower = BossFX.inst(BossFace.mask(7.0, 2), m_mask, face); mask.mesh = upper
	crown = Node3D.new(); face.add_child(crown); var ck := BossMesh.new()
	for i in 11: var a := TAU * i / 11.0; var h := 5.5 + 3.5 * absf(cos(a * 1.5)) + (4.0 if i % 11 == 3 else 0.0); ck.crystal(Transform3D(Basis(Vector3(sin(a), 0, -cos(a)), -.22), Vector3(cos(a) * 7.6, 0, sin(a) * 7.6)), 4, 1.0, h, 2.6, Color(.5, 0, 1, 0), Color(1.5, 0, 1, 0))
	BossFX.inst(ck.commit(), m_mask, crown); crown.position = Vector3(0, 9.5, -1.0)
	# the dust of the moon
	debris = BossFX.mat("debris"); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var rk := BossMesh.new(); rk.rock(5, 1.0, 1, .3, Vector3(1, .8, 1.2), 4); mm.mesh = rk.commit(); mm.instance_count = [200, 400, 700, 1000][clampi(int(Save.setting("quality")), 0, 3)]
	for i in mm.instance_count: mm.set_instance_transform(i, Transform3D()); mm.set_instance_custom_data(i, Color(18 + 60 * sqrt(randf()), randf_range(-25, 62), randf_range(.25, .9) * 25.0 / (20.0 + 10.0 * randf()), pow(randf(), 4.0) * 1.9 + .25))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = debris; mi.custom_aabb = AABB(Vector3.ONE * -150, Vector3.ONE * 300); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; model.add_child(mi)
	for s in 2: hooks.append(hook(frags[fists[s][0]].p, Vector3(0, 9, 0))); hooks.append(hook(frags[arms[s][3]].p, Vector3(0, 7, 0))); hooks.append(hook(frags[arms[s][0]].p, Vector3(0, 7, 0))); hooks.append(hook(frags[body[9 + s]].p, Vector3(0, 1, 4.5)))
	for i in 6: feet.append({"pos": Vector3(cos(TAU * i / 6.0) * 30, 0, sin(TAU * i / 6.0) * 30), "from": Vector3.ZERO, "to": Vector3.ZERO, "t": 1.0})
	for f in frags: f.p.position = f.pos
func entrance(t: float, _d: float) -> void:
	dust = 1.0 - t / 7.0; FX.shake(.15)
	if form == "rubble" and t > .6: _set_form("colossus", 1.1)
	for s in 2:
		if t > 2.8 + s * .5 and not has_meta("fist%d" % s): set_meta("fist%d" % s, 1); _fist(s, Vector3(-22 + 44 * s, 5, -32), 9.0); after(.35, func(): FX.shake(.8); Audio.play("boss_slam", fist_goal[s]); FX.explosion(fist_goal[s], color, 9.0); FX.ring(fist_goal[s] + Vector3.DOWN * 4, color, 24.0))
	if t > 4.2 and not has_meta("roar"): set_meta("roar", 1); mouth = 1.0; Audio.play("boss_roar", mask.position); FX.distort(mask.position, 30, .8); after(1.0, func(): mouth = 0.0)
func _set_form(f: String, k := 1.0) -> void:
	form = f; form_t = 0.0
	for x in frags: x.k = k * randf_range(.8, 1.3)
func _fist(s: int, at: Vector3, k := 4.0) -> void: fist_goal[s] = at; fist_k[s] = k

func animate(delta: float) -> void:
	form_t += delta; _ribs = lerpf(_ribs, ribs_open, 1.0 - exp(-delta * 5.0)); _mouth = lerpf(_mouth, mouth, 1.0 - exp(-delta * 6.0))
	debris.set_shader_parameter("clock", clock * (1.0 + dust)); debris.set_shader_parameter("tall", 1.0); _dust = lerpf(_dust, dust, 1.0 - exp(-delta * 1.5)); debris.set_shader_parameter("amount", .35 + _dust * .65)
	match form:
		"colossus": _colossus(delta)
		"storm": _storm(delta)
		"spider": _spider(delta)
		"moon": _moon(delta)
		"rubble": pass
	if not dead or form != "blown":
		for f in frags:
			f.k = minf(f.k + delta * f.k * .5, 14.0); var w := 1.0 - exp(-delta * f.k); f.pos = f.pos.lerp(f.goal.origin, w); f.rot = f.rot.slerp(f.goal.basis.get_rotation_quaternion(), minf(1.0, w)); f.p.transform = Transform3D(Basis(f.rot), f.pos)
	else:
		for f in frags: f.vel = f.get("vel", Vector3.ZERO) * (1.0 - delta * .4); f.pos += f.vel * delta; f.rot = Quaternion(Vector3(.3, .8, .5).normalized(), delta * 1.5) * f.rot; f.p.transform = Transform3D(Basis(f.rot), f.pos)
	crown.rotate_y(delta * .35); lower.position = Vector3(0, -_mouth * 4.6, -_mouth * .8); lower.rotation.x = _mouth * .35
	core_pos = core.position
var _dust := 1.0
func _goal(i: int, at: Vector3, r := Quaternion.IDENTITY) -> void: frags[i].goal = Transform3D(Basis((r * frags[i].base).normalized()), at)
func _mask_to(at: Vector3, look: Vector3, k: float, size: float) -> void:
	mask.position = mask.position.lerp(at, k); var d := look - at; d = d.normalized() if d.length() > 1.0 else Vector3.BACK; var q := toward(-d).get_rotation_quaternion()
	mask.basis = Basis(mask.basis.get_rotation_quaternion().slerp(q, k)); mask_size = lerpf(mask_size, size, k * .6); (mask.get_child(1) as Node3D).scale = Vector3.ONE * mask_size; mask.size = 7.0 * mask_size
func _arm(s: int, shoulder: Vector3, fist: Vector3, side: float) -> void:
	var l := shoulder.distance_to(fist); var e := shoulder.lerp(fist, .45) + Vector3(side * 9.0, 9.0, 0) * clampf(60.0 / maxf(l, 20.0), .5, 1.6) * .8
	for i in 6: var t := (i + .6) / 6.9; var p := shoulder.lerp(e, t).lerp(e.lerp(fist, t), t); _goal(arms[s][i], p, Quaternion(Vector3.RIGHT, fist.x * .01))
	var d := (fist - e).normalized(); var x := d.cross(Vector3.UP).normalized(); var fw := flat(d).normalized()
	_goal(fists[s][0], fist)
	for i in 3: _goal(fists[s][1 + i], fist + x * (i - 1) * 5.6 + fw * 7.0 + Vector3.DOWN * 1.2)
func _fists(delta: float) -> void:
	for s in 2: var g := glide(fist_pos[s], fist_v[s], fist_goal[s], fist_k[s], delta); fist_pos[s] = g[0]; fist_v[s] = g[1]
	var q := glide(_lean, _lean_v, lean, 3.5, delta); _lean = q[0]; _lean_v = q[1]
func settle() -> void:
	ribs_open = 0.0; mouth = 0.0; lean = Vector3.ZERO; spider_h = 17.0
	if form == "colossus": for s in 2: _fist(s, Vector3(-24 + 48 * s, 16, -28), 2.0)
	if form == "moon": for s in 2: _fist(s, Vector3(-34 + 68 * s, 18, -34), 2.0)
func tire(on: bool) -> void:                   # leans on its fists, the chest open; the spider sits down; the moon sinks
	if not on: return
	ribs_open = 1.0; mouth = .8; spider_h = 9.0
	if form == "colossus": lean = Vector3(0, -5, 24); for s in 2: _fist(s, Vector3(-27 + 54 * s, 5, -14), 2.5)
	if form == "moon": lean = Vector3(0, 3, 22); for s in 2: _fist(s, Vector3(-32 + 64 * s, 6, -18), 2.5)
func _colossus(delta: float) -> void:
	_fists(delta); var breathe := Vector3(sin(clock * .7) * 1.2, sin(clock * 1.1) * .8, 0); var o := HOME + breathe + _lean; var rise := Vector3.DOWN * 70.0 * (1.0 - inout(age / 3.0))
	for i in 9: _goal(body[i], o + rise + frags[body[i]].home * Vector3(1, 1, 1) + _lean * frags[body[i]].home.y * .012)
	for i in 4:
		var h: Vector3 = frags[body[9 + i]].home; _goal(body[9 + i], o + rise + h + Vector3(signf(h.x) * 6.5, signf(h.y - 22.0 * S) * 2.5, -1.5) * _ribs + _lean * .25)
	for i in 9: var a := clock * .5 + TAU * i / 9.0; _goal(body[13 + i], o + rise + Vector3(cos(a) * 34, 34 + 12 * sin(a * 2.0 + i), sin(a) * 18 - 6))
	for s in 2: _arm(s, o + rise + Vector3(-20 + 40 * s, 34, 1) * S, fist_pos[s], -1.0 + 2.0 * s)
	core.position = core.position.lerp(o + rise + Vector3(0, 22.5, 6.5) * S + _lean * .25, 1.0 - exp(-delta * 8.0)); _mask_to(o + rise + Vector3(0, 48, 3) * S + _lean * .6, player_pos(), 1.0 - exp(-delta * 3.5), 1.9)
func _storm(delta: float) -> void:             # a tornado of stone around the arena: jump on!
	for i in frags.size():
		var a := clock * (.55 + .25 * (i % 3)) + i * 2.4; var r := 24.0 + 9.0 * (i % 5) + 4.0 * sin(clock + i); _goal(i, Vector3(cos(a) * r, 5.0 + fmod(i * 7.3, 38.0) + 2.0 * sin(clock * 1.4 + i), sin(a) * r), Quaternion(Vector3.UP, clock * (1.0 + i % 3)))
	core.position = core.position.lerp(Vector3(0, 24 + 2 * sin(clock * 2), 0), 1.0 - exp(-delta * 2.0)); _mask_to(Vector3(cos(clock * .9) * 14, 38, sin(clock * .9) * 14), player_pos(), 1.0 - exp(-delta * 2.5), 1.2)
func _spider(delta: float) -> void:
	var to := flat(player_pos() - spider); spider += to.normalized() * minf(to.length() * .25, 5.0) * delta * (1.0 if mode == "fight" and opening <= 0.0 and act in ["", "stride"] else 0.0); spider.y = lerpf(spider.y, spider_h + sin(clock * 1.7), 1.0 - exp(-delta * 4.0)); var at := flat(spider).limit_length(34.0); spider = Vector3(at.x, spider.y, at.z)
	for i in 13: var a := TAU * i / 13.0 + .2 * sin(clock * .5); var r := 11.5 if i % 2 else 8.0; _goal(body[i], spider + Vector3(cos(a) * r, 5.0 + 4.0 * (i % 2) * -.6 + (6.0 if i < 3 else 0.0), sin(a) * r), Quaternion(Vector3.UP, a))
	for i in 9: var a := TAU * i / 9.0 - clock * .4; _goal(body[13 + i], spider + Vector3(cos(a) * 15, 15 + 2 * sin(clock * 2 + i), sin(a) * 15))
	var n := 0
	for l in 6:
		var f: Dictionary = feet[l]; f.t = minf(1.0, f.t + delta / .7); var p: Vector3 = (f.from as Vector3).lerp(f.to, inout(f.t)) + Vector3.UP * sin(f.t * PI) * 9.0
		if f.t >= 1.0 and f.get("down", true) == false:
			f.down = true; FX.explosion(f.to, color, 4.5); FX.shake(.3, f.to); Audio.play("boss_slam", f.to, 1.3, -6.0)
			if BossFX.alive_player() and player_pos().distance_to(f.to) < 5.5: hit_player(20.0, f.to)
		f.pos = p; var a := TAU * l / 6.0; var d := flat(p - spider).normalized(); var hip := spider + d * 9.0 + Vector3.UP * 3.0; var knee := hip.lerp(p, .45) + Vector3.UP * (13.0 + 3.0 * sin(f.t * PI))
		for k in 3: _goal(_leg(l, k), hip.lerp(knee, (k + .7) / 3.0), Quaternion(Vector3.UP, a))
		_goal(_leg(l, 3), knee.lerp(p, .55)); _goal(_leg(l, 4) if l < 2 else _leg(l, 3), knee.lerp(p, .8 if l < 2 else .62)); n += 1
	_bare = move_toward(_bare, 1.0 if opening > 0.0 else 0.0, delta * .8); var b := inout(_bare); var front := flat(player_pos() - spider).normalized()
	# spent: the head falls back and the core hangs out in front, in reach of every weapon
	core.position = core.position.lerp(spider + (Vector3(0, -3.5, 0)).lerp(front * 25.0 + Vector3.UP * .5, b), 1.0 - exp(-delta * 9.0)); _mask_to(spider + front * lerpf(15.0, 9.0, b) + Vector3.UP * lerpf(6.0, 19.0, b), player_pos(), 1.0 - exp(-delta * 3.0), 1.15)
func _leg(l: int, k: int) -> int:              # 20 arm and fist stones: 6 legs of 3, the big fists become two of the feet
	var all: Array = _legs; return all[(l * 3 + k) if k < 3 else ([fists[0][0], fists[1][0]][l] if l < 2 and k == 4 else 0)] if k < 3 else ([fists[0][0], fists[1][0]][l] if l < 2 else all[l * 3 + 2])
var _legs: Array = []
func _moon(delta: float) -> void:              # the moon made whole, with the king's face
	_fists(delta); var c := Vector3(0, 27 + 2.0 * sin(clock * .8), -66) + _lean
	var n := 0
	for i in body:                             # a broken moon around the face: two rings of stone
		var inner := n < 12; var k := n if inner else n - 12; var a := TAU * k / (12.0 if inner else float(body.size() - 12)) + clock * (.1 if inner else -.16); var r := (30.0 + 1.5 * sin(clock + k * 2.0)) if inner else 42.0 + 2.0 * sin(clock * 1.3 + k)
		_goal(i, c + Vector3(cos(a) * r, sin(a) * r * 1.08 + 2.0, -5.0 - 8.0 * float(not inner) + 3.0 * sin(a * 3.0)), Quaternion(Vector3.BACK, a)); n += 1
	for s in 2:
		_goal(fists[s][0], fist_pos[s]); var side := -1.0 + 2.0 * s
		for i in 3: _goal(fists[s][1 + i], fist_pos[s] + Vector3((i - 1) * 5.0, -1.0, 6.5))
		for i in 6: var a := TAU * i / 6.0 + clock * side * .6; _goal(arms[s][i], fist_pos[s] + Vector3(cos(a) * 11.0, 9.0 + 3.5 * sin(a * 2), sin(a) * 9 - 7.0))
	_mask_to(c + Vector3(0, 0, 8), player_pos() * Vector3(1, 1, 1) + Vector3(0, 8, 30), 1.0 - exp(-delta * 2.5), 2.9); core.position = core.position.lerp(mask.position + mask.basis * Vector3(0, -12.5 - _mouth * 5.0, 9.5), 1.0 - exp(-delta * 9.0))

# ---- attacks ----
func rounds() -> Array: return [[["slam", "slam", "sweep"], ["throw", "slam", "double"]], [["stride", "drop", "spray"], ["rain", "stride", "drop"]], [["clap", "hail", "gaze"], ["rain", "clap", "inhale"]]][phase]
func texts() -> Dictionary: return {"slam": ["FIST", "GET OUT OF THE CIRCLE"], "double": ["BOTH FISTS", "FAR AWAY, THEN JUMP THE WAVES"], "throw": ["ASTEROIDS", "PUNCH THEM BACK"], "sweep": ["SWEEP", "JUMP OVER THE ARM"], "drop": ["BELLY DROP", "GET OUT FROM UNDER IT"], "spray": ["FOUR BEAMS", "TURN WITH THEM"], "rain": ["ROCK RAIN", "KEEP MOVING"], "stride": ["WALK", "STAY IN THE GAPS"], "clap": ["CLAP", "OUT OF THE LANE"], "hail": ["FIVE FISTS", "KEEP MOVING"], "gaze": ["GAZE", "JUMP THE BEAMS"], "inhale": ["INHALE", "RUN AWAY FROM THE MOUTH"]}
func _reach(p: Vector3) -> Vector3: return Vector3(clampf(p.x, -52, 52), 0, clampf(p.z, -46, 22 if phase == 0 else 50))
func _strike(s: int, warm := 1.15, hold := 3.2, r := 10.5) -> void:       # a fist follows the player from above, stops, falls
	var box := [Vector3.ZERO]; Audio.play("boss_charge", fist_pos[s])
	during(warm, func(t: float, _d): if t < warm - .45: box[0] = _reach(player_pos() + player_vel() * .25); _fist(s, box[0] + Vector3.UP * (34.0 - 6.0 * t), 5.0); lean = Vector3((box[0] as Vector3).x * .15, 0, clampf((box[0] as Vector3).z + 40, 0, 50) * .35) if phase == 0 else lean)
	after(warm - .44, func(): FX.telegraph_circle(box[0], r, .55, color))
	after(warm, func(): _fist(s, box[0] + Vector3.UP * 4.5, 22.0))
	after(warm + .13, func(): slam(box[0], r, 26.0); ribs_open = 1.0; fist_k[s] = 30.0)
	after(warm + hold, func(): _fist(s, Vector3(-24 + 48 * s, 16, -28), 2.0); ribs_open = 0.0; lean = Vector3.ZERO)
func atk_slam() -> float: _strike(0 if player_pos().x < 0 else 1); return 4.9
func atk_hail() -> float:
	for i in 5: after(i * 1.15, _strike.bind(i % 2, .95, 1.0, 9.0))
	return 7.0
func atk_double() -> float:
	var at := _reach(player_pos()); Audio.play("boss_roar", mask.position); mouth = 1.0; lean = Vector3(at.x * .15, 0, 12)
	for s in 2: _fist(s, at + Vector3(-9 + 18 * s, 40, 0), 4.0)
	FX.telegraph_circle(at, 17.0, 1.5, color)
	after(1.5, func(): for s in 2: _fist(s, at + Vector3(-9 + 18 * s, 4.5, 0), 22.0))
	after(1.63, func():
		slam(at, 17.0, 28.0); ribs_open = 1.0; mouth = 0.0; after(.35, func(): wave(at, 26.0)); after(.7, func(): wave(at, 30.0))
		for i in 14: var a := TAU * i / 14.0; bullet(at + Vector3.UP * 2, Vector3(cos(a) * 13, 20, sin(a) * 13), 10.0, color, "shard", 2.6).drop = 22.0)
	after(4.8, func(): for s in 2: _fist(s, Vector3(-24 + 48 * s, 16, -28), 2.0); ribs_open = 0.0; lean = Vector3.ZERO)
	return 5.8
func atk_throw() -> float:                     # asteroids rise behind it, then fly one by one: parry them
	var n := 4 + phase; Audio.play("boss_charge", mask.position); ribs_open = .6
	for i in n:
		var at := HOME + Vector3((i - (n - 1) / 2.0) * 15.0, 26 + 8 * (i % 2), 12); var m := BossFX.inst(rocks[i % rocks.size()], m_rock, haz); m.scale = Vector3.ONE * .1; m.set_instance_shader_parameter("charge", 1.0); m.position = at + Vector3.DOWN * 55
		during(1.1 + i * .6, func(t: float, d: float): m.position = m.position.lerp(at, 1.0 - exp(-d * 4.0)); m.scale = Vector3.ONE * (.1 + 3.4 * out(t)); m.rotate_y(d * 2.0), func(): m.queue_free())
		after(1.1 + i * .6, func():
			if not BossFX.alive_player(): return
			var sp := 46.0; var v := (player_pos() + player_vel() * at.distance_to(player_pos()) / sp * .7 - at).normalized() * sp; giant(at, v, rocks[i % rocks.size()], m_rock, 3.5, 26.0, .25, 22.0); FX.ring(at, color, 9.0, .4, v.normalized()); Audio.play("enemy_shoot", at))
	after(1.4 + n * .6, func(): ribs_open = 0.0)
	return 2.6 + n * .6
func atk_sweep() -> float:                     # the arm wipes the floor: over it, or ride it
	var s := 0 if player_pos().x > 0 else 1; var side := -1.0 + 2.0 * s; var z := clampf(player_pos().z, -40, 20); _fist(s, Vector3(side * 58, 5, z), 3.0); lean = Vector3(0, -2, 20); FX.telegraph_line(Vector3(side * 58, .5, z), Vector3(-side * 58, .5, z), 12.0, 1.4, color); Audio.play("boss_charge", fist_pos[s]); ribs_open = .7
	after(1.4, func():
		Audio.play("boss_roar", mask.position)
		during(1.25, func(t: float, _d):
			_fist(s, Vector3(side * 58 - side * 112 * inout(t / 1.25), 5, z), 30.0); FX.trail_puff(fist_pos[s], color, 4.0)
			if BossFX.alive_player() and player_pos().distance_to(fist_pos[s]) < 8.5: hit_player(24.0, fist_pos[s]); Game.player.impulse(Vector3(-side * 30, 16, 0))))
	after(3.4, func(): _fist(s, Vector3(-24 + 48 * s, 16, -28), 2.0); lean = Vector3.ZERO; ribs_open = 0.0)
	return 4.2
# spider
func on_beat(i: int) -> void:
	if form != "spider" or mode != "fight": return
	if i % 2 or opening > 0.0 or feet.any(func(f): return f.t < 1.0): return
	for n in 3:                                # two opposite legs at a time, and only those that stand too far from where they belong
		step_side = (step_side + 1) % 3; var any := false
		for k in [step_side, step_side + 3]:
			var a: float = TAU * k / 6.0 + .2; var f: Dictionary = feet[k]; var to := flat(spider) + Vector3(cos(a), 0, sin(a)) * 27.0
			if flat(to - f.pos).length() < 6.0: continue
			any = true; f.from = f.pos; f.to = to + flat(player_pos() - spider).limit_length(4.0); f.t = 0.0; f.down = false; FX.telegraph_circle(f.to, 5.5, .7, color)
		if any: return
func atk_drop() -> float:
	var at := flat(spider); spider_h = 27.0; FX.telegraph_circle(at, 17.0, 1.3, color); Audio.play("boss_charge", spider)
	after(1.3, func(): spider_h = 7.5)
	after(1.6, func(): slam(flat(spider), 16.0, 28.0); after(.4, func(): wave(flat(spider), 27.0)))
	after(3.8, func(): spider_h = 17.0)
	return 4.8
func atk_spray() -> float:                     # four beams turn around under the belly
	var w: float = [-1.0, 1.0].pick_random(); Audio.play("boss_charge", spider)
	for i in 4: beam(Vector3.ZERO, Vector3.ONE, 1.5, 1.1, 4.2, 18.0, Color(1, .35, .1) if i % 2 else Color(.7, .2, 1), func(t: float) -> Array: var a := TAU * i / 4.0 + w * maxf(t, 0.0) * .75; return [core.position, flat(core.position) + Vector3(cos(a) * 62, -2, sin(a) * 62)]).snd = "boss_beam" if i == 0 else ""
	return 6.0
func atk_rain() -> float:                      # asteroids fall where circles fill
	for i in 7 + phase * 2:
		after(.2 + i * .45, func():
			var at := floor_under(player_pos() + player_vel() * .5 + Vector3(randfn(0, 1), 0, randfn(0, 1)) * 4.0 * (i % 3)); var from := at + Vector3(randf_range(-20, 20), 75, randf_range(-30, 0)); FX.telegraph_circle(at, 6.5, 1.35, color); giant(from, (at - from) / 1.35, rocks[i % rocks.size()], m_rock, 3.2, 24.0, 0.0, 16.0).s.life = 3.0)
	return 2.0 + (7 + phase * 2) * .45
func atk_stride() -> float:
	for k in 5: after(.5 + k * .5, func(): ring_shots(core.position, 20, 16.0, k * .13, 3, k * 4, Vector3.UP, -.5, 10.0, Color(.8, .3, 1)); Audio.play("enemy_shoot", core.position))
	return 3.8
# moon
func atk_clap() -> float:
	var at := _reach(player_pos()); for s in 2: _fist(s, at + Vector3(-34 + 68 * s, 6, 0), 4.0)
	FX.telegraph_line(at + Vector3(-34, .4, 0), at + Vector3(34, .4, 0), 15.0, 1.4, color); Audio.play("boss_charge", at)
	after(1.4, func(): for s in 2: _fist(s, at + Vector3(-7 + 14 * s, 6, 0), 20.0))
	after(1.56, func():
		slam(at + Vector3.UP * 3, 13.0, 28.0); wave(at, 30.0)
		for k in 3: ring_shots(at + Vector3.UP * 5, 22, 13.0 + k * 5, k * .1, 0, 0, Vector3(1, 0, 0), 0.0, 10.0, Color(.8, .3, 1)))
	after(3.2, func(): for s in 2: _fist(s, Vector3(-34 + 68 * s, 18, -34), 2.0))
	return 4.2
func atk_gaze() -> float:
	Audio.play("boss_charge", mask.position); mouth = .5
	for s in 2:
		var side := -1.0 + 2.0 * s; var path := func(t: float) -> Array:
			var k := inout(clampf(t / 2.6, 0, 1)); var e := mask.position + mask.basis * Vector3(side * 8.2, 3.0, 15.0); return [e, e + (Vector3(side * lerpf(52, -26, k), -1, 34 - 50 * absf(k - .5)) - e) * 1.25]
		beam(Vector3.ZERO, Vector3.ONE, 3.2, 1.2, 2.7, 24.0, Color(1, .6, .1) if s else Color(.7, .2, 1), path).snd = "boss_beam"
	after(4.0, func(): mouth = 0.0)
	return 4.8
func atk_inhale() -> float:                    # the mouth opens: shoot the core while it pulls you in
	mouth = 1.0; dust = 1.0; Audio.play("boss_roar", mask.position)
	during(4.2, func(t: float, d: float): if BossFX.alive_player() and t > .6: var v := core.position - player_pos(); Game.player.impulse(flat(v).normalized() * 27.0 * d); FX.shake(.1))
	for k in 8: after(.9 + k * .42, func(): var a := randf_range(-.9, .9); var from := Vector3(sin(a) * 66, randf_range(3, 14), 30 + 30 * cos(a)); bullet(from, (core.position - from).normalized() * 24.0, 12.0, Color(.8, .3, 1), "star", 3.0))
	after(4.3, func(): dust = .3; Audio.play("boss_roar", mask.position); FX.distort(core.position, 40, .6); var a := atan2(player_pos().z + 60, player_pos().x); for k in 3: after(k * .5, func(): wave(Vector3(0, 0, -50), 34.0, 125.0, 16.0, a + (k - 1) * .35, .17)))
	after(5.4, func(): mouth = 0.0)
	return 6.6
func on_parried() -> void: ribs_open = 1.0; mouth = 1.0; after(2.2, func(): ribs_open = 0.0; mouth = 0.0)

# ---- phases ----
func begin_shift(p: int) -> float:
	ribs_open = 0.0; mouth = 1.0; lean = Vector3.ZERO; dust = 1.3; Audio.play("boss_roar", mask.position)
	for f in frags: FX.explosion(f.pos, color, f.size * .8) if randf() < .3 else null
	_set_form("storm", .7); after(1.6, func(): mouth = 0.0)
	if p == 1:
		_legs = arms[0] + arms[1] + fists[0].slice(1) + fists[1].slice(1)
		after(4.6, func():
			spider = Vector3(0, 30, -8); spider_h = 17.0; _set_form("spider", 1.6)
			for i in 6: var a := TAU * i / 6.0 + .2; feet[i].to = Vector3(cos(a) * 27, 0, sin(a) * 27 - 8); feet[i].from = feet[i].to + Vector3.UP * 30; feet[i].t = -1.5 - i * .25; feet[i].down = false)
		return 7.6
	after(4.2, func(): fist_pos = [Vector3(-34, 40, -34), Vector3(34, 40, -34)]; for s in 2: _fist(s, Vector3(-34 + 68 * s, 18, -34), 2.0))
	after(4.2, func(): _set_form("moon", 1.0); m_rock.set_shader_parameter("glow", 1.5))
	after(6.2, func(): mouth = 1.0; Audio.play("boss_roar", mask.position); FX.ring(mask.position, color, 60, 1.0, Vector3.BACK))
	return 7.4
func end_shift(_p: int) -> void: dust = .3; mouth = 0.0
func death(t: float, _d: float) -> void:
	mouth = 1.0; dust = 1.5; m_rock.set_shader_parameter("glow", 1.5 + t * 1.5); lean = Vector3(randfn(0, .8), randfn(0, .8), t * 3.0)
	for s in 2: _fist(s, Vector3(-30 + 60 * s + randfn(0, 2), 12 - t * 4, -36), 2.0)
func burst() -> void:
	form = "blown"; mode = "blown"
	for f in frags: f["vel"] = (f.pos - core_pos).normalized() * randf_range(20, 65) + Vector3.UP * 12; melt(f.p.mesh, 1.2, randf_range(.8, 2.2))
	melt(core.mesh, .4); melt(upper, 1.6, .6); melt(lower, 1.6, .6); crown.hide(); dust = .2
	for h in hooks: h.enable(false)
