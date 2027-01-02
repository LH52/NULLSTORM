extends Foe
## KNIGHT: blue steel, red plume, a sword as long as you. Two or three wide cuts, each one drawn back where you can see it. Every cut can be punched back.
const STEEL := Color("5f7fb8"); const DARK := Color("27304a"); const GOLD := Color("f2c14e"); const RED := Color("d8263c")
var _cool := 1.0
var _n := 0
var _cuts := 2
func _init() -> void: title = "KNIGHT"; max_hp = 130.0; radius = 1.05; height = 1.55; speed = 8.0; touch_damage = 0.0; credits = 6; color = Color(.4, .65, 1); poise = .4; knock_resist = .45
static func sword(l: float, w: float, key: String, blade_: Color, hilt: Color, edge := Color(0, 0, 0, 0)) -> Mesh:
	return Kit.painted(key, func(k: Kit):
		k.ink(blade_, false, true); k.rails = -1; k.loft([[Vector3(0, 0, -.16), .03, w], [Vector3(0, 0, -l * .8), .025, w * .86], [Vector3(0, 0, -l), 0, 0]], 4); k.ink(hilt, false, true); k.box(Vector3(0, 0, -.14), Vector3(.09, w * 3.8, .09), .25); k.orb(Vector3(0, 0, .3), Vector3(.06, .06, .06), 5, 7)
		k.ink(Color("4a2a1c"), true); k.tube_(Vector3(0, 0, -.1), Vector3(0, 0, .26), .035, .035, 0, 7); if edge.a > 0.0: k.ink(edge, false, false, 1.0); k.box(Vector3(0, 0, -l * .45), Vector3(.064, w * .28, l * .6), .2))
func build() -> void:
	var m := {"uarm": Rig.uarm(.58, .14, DARK, STEEL), "farm": Rig.farm(.56, .13, DARK, STEEL, true), "thigh": Rig.thigh(.66, .17, DARK, STEEL), "shin": Rig.shin(.72, .15, DARK, STEEL, true), "weapon": sword(2.3, .13, "greatsword", Color("dfe8f5"), GOLD),
	"pelvis": Kit.painted("knight_pelvis", func(k: Kit):
		k.ink(DARK, true); k.orb(Vector3.ZERO, Vector3(.34, .24, .25)); k.ink(STEEL, false, true); k.loft([[Vector3(0, .16, 0), .34, .25], [Vector3(0, -.12, 0), .5, .4]], 10, 0, Vector3.BACK); k.ink(GOLD, false, true); k.arc(.34, .05, .045, 0, TAU, 12, Transform3D(Basis().scaled(Vector3(1, 1, .75)), Vector3(0, .16, 0)))
		k.ink(RED); k.blade([Vector3(0, .1, -.34), Vector3(0, -.3, -.42), Vector3(0, -.8, -.36)], .2, .1, Vector3.BACK, 1.0)),
	"chest": Kit.painted("knight_chest", func(k: Kit):
		k.ink(STEEL, false, true); k.loft([[Vector3(0, -.03, 0), .27, .2], [Vector3(0, .25, -.03), .38, .28], [Vector3(0, .58, -.03), .46, .31], [Vector3(0, .78, 0), .3, .22], [Vector3(0, .9, 0), .17, .16]], 10, 0, Vector3.BACK); k.ink(GOLD, false, true); k.box(Vector3(0, .5, -.34), Vector3(.07, .42, .05)); k.box(Vector3(0, .56, -.34), Vector3(.3, .07, .05)); k.arc(.2, .03, .04, 0, TAU, 12, Transform3D(Basis(), Vector3(0, .87, 0)))
		k.ink(RED); k.loft([[Vector3(0, .8, .24), .34, .05], [Vector3(0, .2, .42), .45, .05], [Vector3(0, -.9, .58), .55, .03]], 6, 0, Vector3.BACK)
		k.mirror = true; for i in 3: k.ink(STEEL.lightened(.12 * i), false, true); k.orb(Vector3(.54 + i * .05, .8 - i * .12, 0), Vector3(.25 - i * .03, .15, .27 - i * .03), 6, 9)
		k.ink(GOLD, false, true); k.spike(Vector3(.5, .88, 0), Vector3(.72, 1.15, 0), .07, 5)),
	"head": Kit.painted("knight_head", func(k: Kit):
		k.ink(STEEL, false, true); k.loft([[Vector3(0, -.08, 0), .17, .18], [Vector3(0, .1, -.02), .22, .25], [Vector3(0, .3, -.01), .2, .23], [Vector3(0, .42, .02), .08, .1]], 10, 0, Vector3.BACK); k.ink(Color("0a0c12")); k.box(Vector3(0, .17, -.235), Vector3(.34, .07, .08), .2); k.ink(Color(.4, .8, 1), false, false, 1.0); k.box(Vector3(.08, .17, -.27), Vector3(.09, .035, .03)); k.box(Vector3(-.08, .17, -.27), Vector3(.09, .035, .03))
		k.ink(GOLD, false, true); k.box(Vector3(0, .05, -.26), Vector3(.045, .3, .04)); k.ink(RED); for i in 5: k.blade([Vector3(0, .38, -.05 + i * .05), Vector3(0, .72 - i * .05, .12 + i * .1), Vector3(0, .5 - i * .1, .42 + i * .1)], .09, .5, Vector3.RIGHT, .8))}
	Rig.make(self, {"hip": 1.35, "torso": .8, "wide": .5, "arm": [.58, .6], "leg": [.66, .72], "gap": .22, "stance": .14, "stride": .7, "time": .17, "neck": .16}, m)
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			walk(flat(d).normalized() * speed * (1.0 if l > 4.0 else 0.0), delta); look(d, delta, 8.0)
			if _cool <= 0.0 and l < 7.0 and absf(d.dot(Game.up)) < 4.5 and can_attack(1.5): _n = 0; _cuts = 2 + int(randf() < .4); wind("draw", PARRY, .6, .9)
		"draw":
			walk(flat(d).normalized() * speed * (.55 if l > 3.5 else 0.0), delta); look(d, delta, 10.0)
			if st > due: go("cut"); parry_open = true; heat(1.0); velocity = flat(d).normalized() * clampf((l - 2.0) * 5.0, 2.0, 20.0) + Game.up * velocity.dot(Game.up); Audio.play("blade", center(), .6)
		"cut":
			steer(Vector3.ZERO, delta, 45.0)
			if st > .06 and st < .24 and strike(15.0, 4.3, center() + d.normalized() * .6): parry_open = false; st = .24; P.impulse(flat(d).normalized() * 9.0)
			if st > .24: parry_open = false
			if st > .42:
				_n += 1
				if _n < _cuts and l < 9.0: wind("draw", PARRY, .38, 1.0 + .1 * _n)
				else: go("rest"); heat(0.0)
		"rest":
			steer(Vector3.ZERO, delta, 40.0); look(d, delta, 2.0)
			if st > 1.1: _cool = randf_range(.8, 1.8); go("move")
func pose(delta: float) -> void:
	var p := {"r": Vector3(.35, -.55, -.35), "w": Vector3(.15, .9, -.45), "two": -.16}; var r := 9.0; var f := 1.0 if _n % 2 == 0 else -1.0
	match state:
		"draw": p = {"twist": .9 * f, "lean": .1, "drop": .15, "r": Vector3(.75 if f > 0 else -.45, .15, .1), "w": Vector3(.9 * f, .55, .8), "two": -.16, "wu": Vector3(0, .5, -1)}; r = 11.0
		"cut": p = {"twist": -1.0 * f, "lean": .35, "push": .3, "drop": .2, "r": Vector3(-.5 * f, -.45, -.75), "w": Vector3(-1.0 * f, -.25, -.5), "two": -.16, "wu": Vector3(-f, 0, 0)}; r = 20.0
		"rest": p = {"lean": .5, "drop": .25, "nod": .2, "r": Vector3(.25, -.8, -.5), "w": Vector3(.1, -.75, -.9), "two": -.16}; r = 6.0
	if stun > 0.0: p = {"lean": -.4, "roll": -.3, "r": Vector3(.95, .3, .1), "w": Vector3(.7, .7, .6), "l": Vector3(-.9, -.1, 0)}; r = 18.0
	rig.pose(p, delta, r)
