extends Foe
## BOXER: a fat purple fellow with two giant gloves. He cannot hurt you: all he can do is bump you away. Watch the edges.
const SKIN := Color("6a4a9c"); const GLOVE := Color("ff3b4e"); const SHORTS := Color("2e2a48")
var _cool := 1.0
func _init() -> void: title = "BOXER"; max_hp = 70.0; radius = 1.2; height = 1.35; speed = 10.0; touch_damage = 0.0; credits = 3; color = Color(.75, .5, 1); second = Color(1.0, 0.3, 0.8); poise = 2.0; knock_resist = .3
func build() -> void:
	var glove := Kit.painted("glove", func(k: Kit):
		k.ink(SKIN, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -.4), .15, .12, 0, 7); k.ink(Color("3a4054"), false, true); k.mirror = true; k.drum(Vector3(.13, .05, -.24), .045, .36, 6); k.mirror = false; k.drum(Vector3(0, 0, -.4), .2, .14, 8); k.neon(); k.drum(Vector3(0, 0, -.49), .2, .05, 8)
		k.ink(GLOVE, false, true); k.loft([[Vector3(0, 0, -.5), .24, .22], [Vector3(0, .03, -.64), .42, .38], [Vector3(0, .02, -.9), .42, .36], [Vector3(0, 0, -1.02), .32, .27]], 6, .5); k.ink(Color("c9cede"), false, true); for i in 4: k.box(Vector3(-.22 + i * .147, .04, -1.03), Vector3(.12, .24, .12), .3)
		k.neon(); k.box(Vector3(0, .32, -.77), Vector3(.1, .06, .3), .2))
	var m := {"uarm": Rig.uarm(.46, .16, SKIN), "farm": glove, "thigh": Rig.thigh(.4, .2, SHORTS), "shin": Rig.shin(.46, .15, SKIN, GLOVE),
	"pelvis": Kit.painted("boxer_pelvis", func(k: Kit):
		k.ink(SHORTS, true); k.orb(Vector3(0, .02, 0), Vector3(.4, .28, .34), 6, 8); k.ink(GLOVE, false, true); k.arc(.43, .06, .08, 0, TAU, 8, Transform3D(Basis().scaled(Vector3(1, 1, .9)), Vector3(0, .17, 0))); k.core(Vector3(0, .17, -.42), .08); k.ink(SHORTS.lightened(.1), false, true); for x in [-.24, .0, .24]: k.blade([Vector3(x, .1, -.36), Vector3(x * 1.1, -.15, -.42), Vector3(x * 1.1, -.42, -.34)], .15, .2, Vector3.BACK, 1.0)),
	"chest": Kit.painted("boxer_chest", func(k: Kit):
		k.ink(SKIN, true); k.loft([[Vector3(0, -.08, 0), .32, .28], [Vector3(0, .2, -.02), .42, .36], [Vector3(0, .5, -.02), .6, .42], [Vector3(0, .74, .02), .48, .34], [Vector3(0, .84, .04), .2, .2]], 9, 0, Vector3.BACK); k.ink(Color("3a4054"), false, true); k.loft([[Vector3(0, .24, -.1), .36, .32], [Vector3(0, .5, -.14), .5, .34], [Vector3(0, .72, -.06), .36, .28]], 6, .5, Vector3.BACK); k.core(Vector3(0, .46, -.48), .13)
		k.mirror = true; k.ink(GLOVE, false, true); k.loft([[Vector3(.42, .84, 0), .16, .24], [Vector3(.66, .82, 0), .24, .34], [Vector3(.84, .6, 0), .2, .28], [Vector3(.88, .4, 0), .06, .12]], 6, .5, Vector3.BACK); k.ink(Color("3a4054"), false, true); k.drum(Vector3(.3, .82, .36), .1, .5, 8, Basis(Vector3.RIGHT, PI / 2 - .3)); k.neon(); k.drum(Vector3(.3, 1.05, .43), .075, .04, 8, Basis(Vector3.RIGHT, PI / 2 - .3))),
	"head": Kit.painted("boxer_head", func(k: Kit):
		k.ink(Color("3a4054"), false, true); k.loft([[Vector3(0, -.14, .02), .16, .16], [Vector3(0, .04, -.03), .22, .23], [Vector3(0, .2, -.01), .22, .23], [Vector3(0, .32, .04), .12, .13]], 8, .5, Vector3.BACK); k.ink(GLOVE, false, true); k.fins(Vector3(0, .3, -.16), Vector3(0, .24, .2), Vector3(0, .26, .05), 4, .12, Vector3(0, 0, .08)); k.box(Vector3(0, -.06, -.22), Vector3(.24, .12, .1), .3)
		k.eyes(Vector3(.095, .1, -.235), Vector3(.13, .05, .05), .45, GLOVE); k.neon(); for i in 4: k.box(Vector3(-.075 + i * .05, -.06, -.275), Vector3(.018, .07, .02)))}
	Rig.make(self, {"s": 1.15, "hip": .84, "torso": .6, "neck": .28, "wide": .55, "arm": [.46, .5], "leg": [.4, .46], "gap": .24, "stance": .14, "stride": .5, "time": .12}, m)
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			walk(flat(d).normalized() * speed * (1.0 if l > 5.0 else 0.0), delta, 25.0); look(d, delta, 8.0)
			if _cool <= 0.0 and l < 13.0 and is_on_floor() and can_attack(.5): wind("draw", PARRY, .7, .8)
		"draw":
			steer(flat(d).normalized() * -2.0, delta, 60.0); moving = Vector3.ZERO; look(d, delta, 10.0)
			if st > due: go("ram"); heat(1.0); parry_open = true; velocity = (flat(d) + flat(pv) * .3).normalized() * 29.0 * Game.pace.enemy + Game.up * clampf(4.0 + d.dot(Game.up) * 1.5, 4.0, 16.0); _was_air = true; Audio.play("enemy_leap", center(), .8)
		"ram":
			moving = velocity; look(velocity, delta, 20.0)
			if P and pc.distance_to(center()) < radius + 1.5 and P.can_be_hit(): _bump(d)
			elif st > .9 or is_on_wall(): go("rest"); heat(0.0)
		"rest":
			steer(Vector3.ZERO, delta, 30.0); look(d, delta, 4.0)
			if st > 1.0: _cool = randf_range(1.5, 2.6); go("move")
func _bump(d: Vector3) -> void:
	var w := flat(velocity) * .5 + flat(d); w = w.normalized() if w.length() > .1 else -P.flat_forward()
	P.launch(w * 24.0 + Game.up * 10.0); P.invuln = maxf(P.invuln, .3); velocity = -w * 6.0 + Game.up * 5.0; go("rest"); heat(0.0); FX.ring(pc, color, 5.0, .3, w); FX.shake(.3); Audio.play("shield_hit", center(), .6)
func pose(delta: float) -> void:
	var b := sin(age * 7.0 + _slot) * .08; var p := {"l": Vector3(-.32, -.2 + b, -.55), "r": Vector3(.32, -.2 - b, -.55), "lean": .1}; var r := 10.0
	match state:
		"draw": p = {"twist": .9, "lean": -.15, "drop": .2, "roll": sin(age * 60.0) * .04, "l": Vector3(-.25, -.1, -.6), "r": Vector3(.8, -.1, .6)}; r = 10.0
		"ram": p = {"twist": -.8, "lean": .6, "push": .3, "l": Vector3(-.6, -.4, .2), "r": Vector3(.05, -.05, -1.1)}; r = 26.0
		"rest": p = {"lean": .3, "nod": .3, "l": Vector3(-.6, -.75, -.2), "r": Vector3(.6, -.75, -.2)}
	if stun > 0.0: p = {"lean": -.5, "roll": .3, "l": Vector3(-.9, .3, 0), "r": Vector3(.9, 0, 0)}; r = 16.0
	rig.pose(p, delta, r)
