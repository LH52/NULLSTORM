extends Foe
## BOXER: a fat purple fellow with two giant gloves. He cannot hurt you: all he can do is bump you away. Watch the edges.
const SKIN := Color("9a6be0"); const GLOVE := Color("ff3b4e"); const SHORTS := Color("ffd23e")
var _cool := 1.0
func _init() -> void: title = "BOXER"; max_hp = 70.0; radius = 1.2; height = 1.35; speed = 10.0; touch_damage = 0.0; credits = 3; color = Color(.75, .5, 1); second = Color(1.0, 0.3, 0.8); poise = 2.0; knock_resist = .3
func build() -> void:
	var glove := Kit.painted("glove", func(k: Kit):
		k.ink(SKIN, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -.4), .15, .12); k.ink(Color("fff3e0"), true); k.drum(Vector3(0, 0, -.38), .17, .16, 12); k.ink(GLOVE, true); k.orb(Vector3(0, 0, -.68), Vector3(.33, .31, .36), 9, 12); k.orb(Vector3(.26, 0, -.56), Vector3(.12, .13, .2), 6, 8))
	var m := {"uarm": Rig.uarm(.46, .16, SKIN), "farm": glove, "thigh": Rig.thigh(.4, .2, SHORTS), "shin": Rig.shin(.46, .15, SKIN, GLOVE),
	"pelvis": Kit.painted("boxer_pelvis", func(k: Kit): k.ink(SHORTS, true); k.orb(Vector3(0, .02, 0), Vector3(.46, .3, .4)); k.ink(Color("fff3e0")); k.arc(.47, .05, .07, 0, TAU, 14, Transform3D(Basis().scaled(Vector3(1, 1, .9)), Vector3(0, .17, 0)))),
	"chest": Kit.painted("boxer_chest", func(k: Kit): k.ink(SKIN, true); k.orb(Vector3(0, .32, -.05), Vector3(.56, .48, .5), 10, 14); k.ink(SKIN.lightened(.35), true); k.orb(Vector3(0, .22, -.2), Vector3(.42, .36, .38), 9, 12); k.ink(SKIN.darkened(.5), true); k.orb(Vector3(0, .15, -.575), Vector3(.035, .04, .02), 4, 6)),
	"head": Kit.painted("boxer_head", func(k: Kit):
		k.ink(SKIN, true); k.orb(Vector3(0, .12, -.02), Vector3(.27, .25, .25), 9, 12); k.ink(GLOVE, false); k.arc(.265, .03, .05, 0, TAU, 14, Transform3D(Basis(Vector3.RIGHT, -.15), Vector3(0, .24, -.02))); k.ink(Color("fff3e0"), true); k.box(Vector3(0, -.01, -.25), Vector3(.24, .09, .06), .2); k.ink(Color("2a1540")); for i in 3: k.box(Vector3(-.07 + i * .07, -.01, -.285), Vector3(.012, .08, .02)); 
		k.mirror = true; k.ink(Color.WHITE, true, false, .4); k.orb(Vector3(.1, .13, -.23), Vector3(.065, .07, .05), 6, 8); k.ink(Color("2a1540"), true); k.orb(Vector3(.085, .12, -.275), Vector3(.028, .035, .02), 5, 6); k.ink(SKIN.darkened(.4)); k.box(Vector3(.1, .215, -.25), Vector3(.15, .04, .06), .2, Basis(Vector3.BACK, .45)))}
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
