extends Foe
## ARCHANGEL: a white and gold archer with wide wings and a halo. Draws the bow while a line of light follows you; when the line turns white it stands still, then the arrow comes. Step out of the white line, or dash.
const ROBE := Color("b9b6c6"); const GOLD := Color("f2b632"); const SKIN := Color("c98d63"); const BLUE := Color("3a3560")
var wings: Array[Node3D] = []
var ring: Node3D
var _line: MeshInstance3D
var _cool := 2.0
var _aim_at := Vector3.ZERO
var _shotp := 0.0
var _to := Vector3.ZERO
var _locked := false
func _init() -> void: title = "ARCHANGEL"; max_hp = 58.0; radius = 1.2; flying = true; speed = 11.0; touch_damage = 0.0; credits = 5; color = Color(1.0, 0.85, 0.35); second = Color(1, 1, 1); poise = .3
func build() -> void:
	var bow := Kit.painted("angel_bow", func(k: Kit): k.ink(GOLD, false, true); k.mirror = false; for x in [-1.0, 1.0]: k.blade([Vector3(0, 0, 0), Vector3(0, .6 * x, -.1), Vector3(0, 1.1 * x, .2), Vector3(0, 1.35 * x, .12)], .09, .6, Vector3.RIGHT, 1.0); k.ink(Color(1, .95, .7), false, false, 1.0); for z in [-1.0, 1.0]: k.loft([[Vector3(0, 1.3 * z, .14), .012, .012], [Vector3(0, 0, .62), .012, .012]], 4); k.ink(Color(1, .95, .7), false, false, .9); k.loft([[Vector3(0, 0, .6), .022, .022], [Vector3(0, 0, -.7), .022, .022]], 5); k.spike(Vector3(0, 0, -.68), Vector3(0, 0, -1.0), .09, 4))
	var m := {"uarm": Rig.uarm(.46, .1, SKIN, GOLD), "farm": Rig.farm(.46, .09, SKIN, GOLD, true), "left": bow,
	"pelvis": Kit.painted("angel_pelvis", func(k: Kit):
		k.ink(ROBE, true); k.loft([[Vector3(0, .12, 0), .22, .17], [Vector3(0, -.15, 0), .3, .25], [Vector3(0, -.7, .1), .36, .32], [Vector3(0, -1.25, .28), .46, .4], [Vector3(0, -1.5, .4), .4, .34]], 14, 0, Vector3.BACK); k.ink(BLUE, true); k.loft([[Vector3(0, .1, -.16), .1, .04], [Vector3(0, -.5, -.27), .13, .04], [Vector3(0, -1.3, -.12), .17, .05]], 6, 0, Vector3.BACK); k.ink(GOLD, false, true); k.arc(.24, .045, .05, 0, TAU, 14, Transform3D(Basis().scaled(Vector3(1, 1, .8)), Vector3(0, .1, 0))); k.arc(.43, .03, .05, 0, TAU, 16, Transform3D(Basis(Vector3.RIGHT, -.35).scaled(Vector3(1.05, 1, .92)), Vector3(0, -1.28, .3)))),
	"chest": Kit.painted("angel_chest", func(k: Kit): k.ink(GOLD, false, true); k.loft([[Vector3(0, .0, 0), .22, .17], [Vector3(0, .25, -.01), .29, .21], [Vector3(0, .5, -.01), .35, .23], [Vector3(0, .66, 0), .22, .17]], 10, .5, Vector3.BACK); k.ink(SKIN, true); k.tube_(Vector3(0, .66, 0), Vector3(0, .8, 0), .1, .09); k.ink(BLUE, false, false, .5); k.gem(Vector3(0, .42, -.24), Vector3(.07, .1, .05), 5); k.mirror = true; k.ink(ROBE, true); k.orb(Vector3(.38, .6, 0), Vector3(.17, .16, .18), 6, 9)),
	"head": Kit.painted("angel_head", func(k: Kit):
		k.ink(GOLD, false, true); k.loft([[Vector3(0, -.12, .0), .08, .09], [Vector3(0, .04, -.03), .16, .18], [Vector3(0, .22, -.01), .18, .2], [Vector3(0, .36, .04), .1, .12], [Vector3(0, .42, .08), .0, .0]], 8, .5, Vector3.BACK); k.ink(ROBE, false, true); k.loft([[Vector3(0, .34, -.13), .05, .03], [Vector3(0, .15, -.22), .12, .04], [Vector3(0, -.14, -.16), .02, .02]], 4, 0, Vector3.BACK); k.neon(); k.box(Vector3(0, .1, -.262), Vector3(.025, .32, .03), .2); k.box(Vector3(0, .15, -.255), Vector3(.17, .025, .03), .2)
		k.ink(GOLD.lightened(.2), false, true); k.mirror = true; for i in 3: k.blade([Vector3(.15, .2 + i * .07, .0), Vector3(.28 + i * .02, .36 + i * .1, .14), Vector3(.26, .58 + i * .12, .34)], .07, .35, Vector3.BACK, .9))}
	Rig.make(self, {"s": 1.3, "hip": -.3}, m); ring = pivot(rig.head, Vector3(0, .65, .1)); part(ring, Kit.painted("angel_halo", func(k: Kit): k.neon(); k.arc(.36, .025, .025, 0, TAU, 20); k.ink(GOLD, false, true); for i in 8: var a := i * TAU / 8; var d := Vector3(cos(a), 0, sin(a)); k.spike(d * .38, d * (.72 if i % 2 else .55), .04, 4)))
	for s in [-1.0, 1.0]:
		for j in 2:
			var w := pivot(rig.chest, Vector3(.16 * s, .72 - j * .22, .28)); wings.append(w); part(w, Kit.painted("angel_wing%d%d" % [j, s], func(k: Kit):
				var l: float = [3.0, 2.0][j]; k.ink(ROBE, true); k.tube_(Vector3.ZERO, Vector3(l * .45 * s, l * .2, .05), .12, .09); k.tube_(Vector3(l * .45 * s, l * .2, .05), Vector3(l * .85 * s, l * .16, .1), .09, .05)
				for q in 9: var t := (q + 1) / 9.0; var a := Vector3(l * .9 * t * s, l * (.24 * sin(t * 2.2)), .08); k.ink(Color.BLACK if q % 3 == 1 else (ROBE if q % 2 else GOLD), false, q % 3 != 1, .75 if q % 3 == 1 else 0.0); k.blade([a, a + Vector3(.12 * s, -.35 - .35 * sin(t * 2.6), .06), a + Vector3((.2 + t * .35) * s, -.65 - .75 * sin(t * 2.4), .1)], .17, .12, Vector3.BACK, .8)))
	_line = beam(Color(1, .25, .2)); _to = Vector3.ZERO
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			fly(orbit(34.0, 15.0, .35), speed * (1.6 if l < 14.0 else 1.0), delta, 22.0); look(d, delta, 5.0)
			if _cool <= 0.0 and l < 95.0 and can_attack(1.5): wind("aim", SHOT, 1.5, 1.2); _locked = false; _aim_at = pc + pv * .6 + Game.up * 2.0; Audio.play("laser_sight", center())
		"aim":
			fly(center(), 1.0, delta, 30.0); look(_aim_at - center(), delta, 14.0)
			if st < due - .4: _aim_at = _aim_at.lerp(pc + pv * .06, 1.0 - exp(-delta * (2.0 + st * 4.0)))
			elif not _locked: _locked = true; Audio.play("laser_sight", center(), 1.8); FX.ring(_eye(), Color.WHITE, 1.6, .2, d.normalized())
			if st > .4 and not sees() and st < 1.0: _cool = .7; _line.visible = false; go("move"); return
			if st > due: _fire()
		"after":
			fly(center(), 1.0, delta, 30.0)
			if st > .45: _line.visible = false; _cool = randf_range(2.6, 4.0); go("move")
func _eye() -> Vector3: return rig.off.to_global(Vector3(0, 0, -1.2))
func _process(delta: float) -> void:
	super(delta)
	if state == "aim":
		var a := _eye(); var dir := (_aim_at - a).normalized(); var r := cast(a, a + dir * 140.0) if Engine.get_process_frames() % 2 == 0 else {}
		if Engine.get_process_frames() % 2 == 0: _to = r.position if r else a + dir * 140.0
		aim_beam(_line, a, _to if _to != Vector3.ZERO else a + dir * 50.0, .1 if _locked else .025 + st * .02, 2.5 if _locked else .5 + st * .6); _line.set_instance_shader_parameter("tint", Color.WHITE if _locked else Color(1, .25, .2))
	elif state == "after": aim_beam(_line, _eye(), _to, maxf(.001, .5 * (1.0 - st * 2.4)), 2.5)
func _fire() -> void:
	var a := _eye(); var dir := (_aim_at - a).normalized(); var r := cast(a, a + dir * 140.0); _to = r.position if r else a + dir * 140.0; go("after"); heat(.4); _shotp = 1.0
	if P and Geometry3D.get_closest_point_to_segment(pc, a, _to).distance_to(pc) < 1.15: harm(22.0)
	FX.beam(a, _to, color, .35, .35); FX.explosion(_to, color, 1.6); FX.shake(.25, _to); Audio.play("enemy_shoot", a, .5, 4.0); velocity -= dir * 14.0
func on_stagger() -> void: _line.visible = false; _cool = 1.5
func pose(delta: float) -> void:
	_shotp = maxf(0.0, _shotp - delta * 2.0); var p := {"l": Vector3(-.5, -.55, -.35), "ow": Vector3(-.3, -.5, -1), "r": Vector3(.45, -.65, -.1)}; var r := 8.0; ring.rotation.y += delta * (1.0 + lights * 8.0); ring.scale = Vector3.ONE * (1.0 + lights * .3)
	if state in ["aim", "after"]: var v := (model.global_basis.inverse() * (_aim_at - center())).normalized(); p = {"twist": .7, "l": Vector3(-.1, -.05, 0) + v * .85, "ow": v, "r": (Vector3(.25, .0, -.1) if state == "aim" else Vector3(.7, .1, .2))}; r = 13.0
	if stun > 0.0: p = {"lean": -.5, "roll": .3, "l": Vector3(-.8, .2, 0), "r": Vector3(.8, .1, 0)}; r = 18.0
	rig.pose(p, delta, r); model.position.y = sin(age * 2.2) * .15
	for i in 4: var s := -1.0 if i < 2 else 1.0; var j := i % 2; wings[i].rotation = Vector3(0, -s * (.25 + (.35 if state == "aim" else 0.0)), s * (sin(age * 3.4 - j * .6) * .32 + (.35 if state == "aim" else .1) - j * .45))
