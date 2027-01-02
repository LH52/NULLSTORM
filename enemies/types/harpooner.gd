extends Foe
## DIVER: brass helmet, harpoon gun. The harpoon drags you to him, then comes the fist. Dash to tear off the line, or punch his fist back.
const SUIT := Color("4e4640"); const BRASS := Color("b07c28"); const DARK := Color("33271e")
var line: MeshInstance3D
var _cool := 2.0
var _tip := Vector3.ZERO
var _v := Vector3.ZERO
var _to := Vector3.ZERO
func _init() -> void: title = "DIVER"; max_hp = 115.0; radius = 1.05; height = 1.45; speed = 6.5; touch_damage = 0.0; credits = 6; color = Color(1, .75, .3); poise = .4; knock_resist = .5
func build() -> void:
	var gun := Kit.painted("harpoon_gun", func(k: Kit):
		k.ink(DARK); k.box(Vector3(0, -.02, .15), Vector3(.12, .2, .5), .2); k.ink(BRASS, false, true); k.drum(Vector3(0, .04, -.4), .09, .85, 10); k.drum(Vector3(0, -.14, -.1), .15, .14, 12, Basis(Vector3.UP, PI / 2)); k.ink(Color("cfd6e0"), false, true); k.drum(Vector3(0, .04, -1.0), .025, .5, 6); k.spike(Vector3(0, .04, -1.15), Vector3(0, .04, -1.55), .09, 4); k.mirror = true; k.spike(Vector3(.02, .04, -1.28), Vector3(.2, .04, -1.02), .04, 4))
	var m := {"uarm": Rig.uarm(.5, .15, SUIT), "farm": Rig.farm(.5, .14, SUIT, DARK), "thigh": Rig.thigh(.54, .18, SUIT), "shin": Rig.shin(.58, .17, SUIT, Color("59616e"), true), "weapon": gun,
	"pelvis": Kit.painted("diver_pelvis", func(k: Kit): k.ink(SUIT, true); k.orb(Vector3.ZERO, Vector3(.35, .25, .28)); k.ink(DARK); k.arc(.34, .05, .06, 0, TAU, 12, Transform3D(Basis().scaled(Vector3(1, 1, .85)), Vector3(0, .14, 0))); k.ink(Color("59616e"), false, true); for i in 6: var a := i * TAU / 6 + .5; k.box(Vector3(cos(a) * .36, .1, sin(a) * .31), Vector3(.14, .18, .1), .2, Basis(Vector3.UP, PI / 2 - a))),
	"chest": Kit.painted("diver_chest", func(k: Kit):
		k.ink(SUIT, true); k.loft([[Vector3(0, -.05, 0), .3, .25], [Vector3(0, .3, 0), .4, .31], [Vector3(0, .58, 0), .42, .3], [Vector3(0, .74, 0), .28, .24]], 12, 0, Vector3.BACK); k.ink(BRASS, false, true); k.loft([[Vector3(0, .5, 0), .46, .36], [Vector3(0, .62, 0), .44, .34], [Vector3(0, .8, 0), .25, .25]], 12, 0, Vector3.BACK); k.ink(Color("59616e"), false, true); k.box(Vector3(0, .28, -.33), Vector3(.3, .32, .1), .2); k.mirror = true; k.drum(Vector3(.17, .35, .36), .13, .6, 10, Basis(Vector3.RIGHT, PI / 2))),
	"head": Kit.painted("diver_head", func(k: Kit):
		k.ink(BRASS, false, true); k.loft([[Vector3(0, -.1, 0), .27, .27], [Vector3(0, .06, 0), .35, .34], [Vector3(0, .34, 0), .34, .33], [Vector3(0, .52, .02), .2, .2], [Vector3(0, .58, .03), .1, .1]], 8, .5, Vector3.BACK); k.ink(BRASS.darkened(.35), false, true); k.drum(Vector3(0, .22, -.3), .24, .14, 8); k.ink(Color("08141a")); k.drum(Vector3(0, .22, -.36), .19, .04, 8)
		k.ink(Color(.35, 1, .9), false, false, 1.0); k.gem(Vector3(0, .25, -.39), Vector3(.07, .07, .03)); k.ink(BRASS.darkened(.35), false, true); for i in 3: k.box(Vector3(-.1 + i * .1, .22, -.41), Vector3(.03, .36, .03), .2)
		k.fins(Vector3(0, .54, -.14), Vector3(0, .42, .3), Vector3(0, .24, .08), 4, .11); k.mirror = true; k.drum(Vector3(.34, .22, 0), .13, .12, 8, Basis(Vector3.UP, PI / 2)); k.ink(Color(.35, 1, .9), false, false, .9); k.drum(Vector3(.41, .22, 0), .08, .03, 8, Basis(Vector3.UP, PI / 2)); k.ink(BRASS, false, true); k.blade([Vector3(.28, .4, .05), Vector3(.5, .56, .14), Vector3(.56, .74, .36)], .09, .4, Vector3.BACK, .9))}
	Rig.make(self, {"s": 1.14, "hip": 1.06, "gap": .22, "stance": .14, "wide": .46, "leg": [.54, .58], "stride": .5, "time": .2}, m); line = beam(Color(.95, .8, .5)); heavy = true
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			walk(flat(d).normalized() * speed * (1.0 if l > 12.0 else -.3), delta); look(d, delta, 6.0)
			if _cool <= 0.0 and is_on_floor():
				if l < 6.0 and can_attack(1.3): wind("cock", PARRY, .55, .8)
				elif l < 36.0 and l > 8.0 and can_attack(1.5): wind("aim", SHOT, .9, .7)
		"aim":
			steer(Vector3.ZERO, delta, 50.0); look(d, delta, 8.0); if st < due * .8: _to = pc + pv * .12
			aim_beam(line, rig.muzzle(1.6), rig.muzzle(1.6) + (_to - rig.muzzle(1.6)).normalized() * 38.0, .03, .8)
			if st > due: go("shot"); heat(0.0); _tip = rig.muzzle(1.6); _v = (_to - _tip).normalized() * 62.0 * Game.pace.shot; Audio.play("grapple_fire", _tip, .6)
		"shot":
			steer(Vector3.ZERO, delta, 50.0); var was := _tip; _tip += _v * delta; aim_beam(line, rig.muzzle(1.0), _tip, .07, 1.3)
			if P and not P.dead and Geometry3D.get_closest_point_to_segment(pc, was, _tip).distance_to(pc) < 1.25 and harm(7.0, _tip): go("drag"); Audio.play("grapple_hit", pc, .7)
			elif st > .75 or cast(was, _tip): go("miss")
		"drag":
			_tip = pc; aim_beam(line, rig.muzzle(1.0), pc - Game.up * .3, .08, 1.5); look(d, delta, 12.0)
			if P == null or P.dead or P.dashing: go("miss"); stagger(.8); FX.hit_spark(pc, Game.up, null); return
			P.velocity = P.velocity.move_toward(-d.normalized() * 30.0 + Game.up * 2.0, 260.0 * delta); P._leave_ground(.05)
			if l < 4.5 or st > 1.3: P.velocity *= .2; wind("cock", PARRY, .5, .8)
		"cock":
			steer(Vector3.ZERO, delta, 50.0); look(d, delta, 12.0)
			if st > due: go("punch"); heat(1.0); parry_open = true; velocity = flat(d).normalized() * clampf(l * 4.0, 6.0, 20.0)
		"punch":
			steer(Vector3.ZERO, delta, 40.0)
			if st < .2 and strike(18.0, 3.4): parry_open = false; P.launch(flat(d).normalized() * 17.0 + Game.up * 8.0); FX.shake(.4)
			if st > .2: parry_open = false; heat(0.0)
			if st > 1.0: _cool = randf_range(1.5, 2.5); go("move")
		"miss":
			_tip = _tip.move_toward(rig.muzzle(1.0), 50.0 * delta); aim_beam(line, rig.muzzle(1.0), _tip, .05, .8)
			if st > 1.1: _cool = randf_range(2.2, 3.4); go("move")
func _process(delta: float) -> void:
	super(delta)
	if line and not state in ["aim", "shot", "drag", "miss"]: line.visible = false
func pose(delta: float) -> void:
	var p := {"r": Vector3(.38, -.5, -.28), "w": Vector3(-.2, -.25, -1), "two": .45}; var r := 8.0
	match state:
		"aim", "shot", "drag", "miss": p = {"drop": .1, "twist": .3, "r": Vector3(.3, -.2, -.35), "w": (model.global_basis.inverse() * ((_to if state == "aim" else _tip) - center())).normalized(), "two": .45}; r = 12.0; if state == "drag": p.lean = -.4
		"cock": p = {"twist": -.8, "lean": -.1, "drop": .15, "l": Vector3(-.75, -.1, .5), "r": Vector3(.5, -.5, -.4), "w": Vector3(.3, -.4, -1)}; r = 11.0
		"punch": p = {"twist": .7, "lean": .45, "push": .35, "l": Vector3(.0, -.15, -1.05), "r": Vector3(.6, -.6, .1), "w": Vector3(.5, -.6, -.5)}; r = 26.0
	if stun > 0.0: p = {"lean": -.45, "r": Vector3(.8, -.2, 0), "w": Vector3(.6, -.4, -.4), "l": Vector3(-.85, .1, 0)}; r = 18.0
	rig.pose(p, delta, r)
