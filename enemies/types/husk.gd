extends Foe
## GHOUL: a hunched, starved runner with long claws. Comes in packs, ducks with both claws back, then jumps at you. Punch it out of the air.
const SKIN := Color("8fae7a"); const DARK := Color("4c6350"); const BONE := Color("e8dcb8"); const RAG := Color("6b2f4a")
var _cool := .6
func _init() -> void: title = "GHOUL"; max_hp = 44.0; radius = .85; height = 1.15; speed = 12.5; touch_damage = 0.0; credits = 2; color = Color(.45, 1, .5); second = Color(1, .9, .3); poise = .3
func build() -> void:
	var m := {"uarm": Rig.uarm(.58, .1, SKIN), "thigh": Rig.thigh(.5, .13, RAG), "shin": Rig.shin(.56, .1, SKIN, DARK),
	"farm": Kit.painted("ghoul_farm", func(k: Kit):
		k.ink(SKIN, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -.62), .1, .075, .3); k.ink(DARK, true); k.orb(Vector3(0, 0, -.68), Vector3(.14, .09, .15), 6, 8)
		k.ink(BONE); for i in 4: var x := -.11 + i * .073; k.spike(Vector3(x, 0, -.76), Vector3(x * 1.7, -.1, -1.2), .035, 5, Vector3(0, -.1, 0))),
	"pelvis": Kit.painted("ghoul_pelvis", func(k: Kit):
		k.ink(RAG, true); k.orb(Vector3(0, -.02, 0), Vector3(.25, .19, .2)); k.ink(RAG.darkened(.25)); for i in 6: var a := i * TAU / 6; var p := Vector3(cos(a) * .22, -.08, sin(a) * .18); k.blade([p, p * 1.15 + Vector3.DOWN * .25, p * 1.05 + Vector3.DOWN * .5], .11, .15, Vector3(-sin(a), 0, cos(a)).cross(Vector3.UP), 1.0)),
	"chest": Kit.painted("ghoul_chest", func(k: Kit):
		k.ink(SKIN, true); k.loft([[Vector3(0, -.05, 0), .15, .13], [Vector3(0, .15, .03), .2, .15], [Vector3(0, .42, .06), .36, .24], [Vector3(0, .62, .04), .34, .21], [Vector3(0, .74, -.04), .14, .12]], 12, 0, Vector3.BACK)
		k.ink(BONE); for i in 4: k.arc(.26 + .03 * sin(i * 1.2), .022, .03, -PI * .95, -PI * .05, 9, Transform3D(Basis(Vector3.RIGHT, .25).scaled(Vector3(1, 1, .82)), Vector3(0, .22 + i * .11, .02)))
		for i in 6: k.spike(Vector3(0, .1 + i * .11, .2 + .06 * sin(i * .7)), Vector3(0, .2 + i * .12, .42), .05, 4)),
	"head": Kit.painted("ghoul_head", func(k: Kit):
		k.ink(SKIN, true); k.orb(Vector3(0, .12, -.06), Vector3(.19, .21, .24), 9, 12); k.ink(DARK, true); k.orb(Vector3(0, -.06, -.14), Vector3(.13, .08, .16), 6, 9)
		k.ink(Color("2a0d14"), true); k.orb(Vector3(0, .0, -.235), Vector3(.115, .075, .07), 5, 8); k.mirror = true
		k.ink(Color("1a2018"), true); k.orb(Vector3(.085, .145, -.225), Vector3(.066, .06, .05), 5, 8); k.ink(Color(1, .85, .15), true, false, 1.0); k.orb(Vector3(.085, .14, -.255), Vector3(.036, .033, .03), 5, 7)
		k.ink(SKIN); k.spike(Vector3(.17, .15, 0), Vector3(.42, .3, .12), .07, 4)
		k.ink(BONE); for i in 3: var x := .02 + i * .035; k.spike(Vector3(x, .055, -.29), Vector3(x, -.02, -.3), .016, 4); k.spike(Vector3(x, -.055, -.28), Vector3(x, .01, -.3), .015, 4))}
	Rig.make(self, {"hip": .98, "torso": .6, "wide": .34, "arm": [.58, .6], "leg": [.5, .56], "gap": .15, "stance": .12, "stride": .6, "time": .1, "lift": .35, "neck": .1, "head_z": -.16}, m)
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			var side := flat(d).cross(Game.up).normalized() * _side * (.55 if l > 9.0 else .15)
			walk((flat(d).normalized() + side).normalized() * speed * (1.0 if l > 3.4 else .0), delta); look(velocity if l > 12.0 else d, delta)
			if _cool <= 0.0 and l < 11.0 and is_on_floor() and can_attack(): wind("crouch", PARRY, .55, 1.1)
		"crouch":
			steer(Vector3.ZERO, delta, 60.0); moving = Vector3.ZERO; look(d, delta, 14.0)
			if st > due:
				go("lunge"); heat(1.0); parry_open = true; var t := clampf(l / 24.0, .2, .48)
				velocity = (pc + pv * t * .6 - center()).limit_length(13.0) / t + Game.up * Game.GRAVITY * t * .5; _was_air = true; Audio.play("enemy_leap", center())
		"lunge":
			moving = velocity; look(velocity, delta, 20.0)
			if strike(12.0, 2.3): parry_open = false; st = .5
			if st > .5 or (st > .15 and is_on_floor()): go("rest"); heat(0.0)
		"rest":
			steer(Vector3.ZERO, delta, 30.0); look(d, delta, 3.0)
			if st > .9: _cool = randf_range(1.0, 2.0); go("move")
func pose(delta: float) -> void:
	var p := {"lean": .55, "nod": -.15, "l": Vector3(-.42, -.75, -.45), "r": Vector3(.42, -.75, -.45)}; var r := 10.0
	match state:
		"crouch": p = {"lean": .85, "drop": .42, "nod": -.35, "l": Vector3(-.75, .1, .55), "r": Vector3(.75, .1, .55)}
		"lunge": p = {"lean": .95, "nod": -.4, "l": Vector3(-.3, .25, -1.1), "r": Vector3(.3, .25, -1.1)}; r = 22.0; if st > .22: p.l = Vector3(.15, -.6, -.9); p.r = Vector3(-.15, -.6, -.9)
		"rest": p = {"lean": .9, "drop": .3, "nod": .3, "l": Vector3(-.3, -.95, -.5), "r": Vector3(.3, -.95, -.5)}
	if stun > 0.0: p = {"lean": -.5, "roll": .3, "nod": .5, "l": Vector3(-.9, -.1, .1), "r": Vector3(.9, .2, .1)}; r = 20.0
	rig.pose(p, delta, r)
