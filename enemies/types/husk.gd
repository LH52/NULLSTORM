extends Foe
## GHOUL: a hunched, starved runner with long claws. Comes in packs, ducks with both claws back, then jumps at you. Punch it out of the air.
const SKIN := Color("5f7f74"); const DARK := Color("35454a"); const BONE := Color("e8dcb8"); const RAG := Color("2c2440")
var _cool := .6
func _init() -> void: title = "GHOUL"; max_hp = 44.0; radius = .85; height = 1.15; speed = 12.5; touch_damage = 0.0; credits = 2; color = Color(.45, 1, .5); second = Color(1, .9, .3); poise = .3
func build() -> void:
	var m := {"uarm": Rig.uarm(.58, .1, SKIN), "thigh": Rig.thigh(.5, .13, RAG), "shin": Rig.shin(.56, .1, SKIN, DARK),
	"farm": Kit.painted("ghoul_farm", func(k: Kit):
		k.ink(SKIN, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -.62), .09, .065, .3, 7); k.ink(DARK, false, true); k.loft([[Vector3(0, .02, -.1), .1, .1], [Vector3(0, .05, -.3), .135, .14], [Vector3(0, .02, -.6), .08, .08]], 6, .5); k.blade([Vector3(0, .1, -.35), Vector3(0, .26, -.05), Vector3(0, .32, .3)], .07, .3, Vector3.RIGHT, .9)
		k.box(Vector3(0, 0, -.68), Vector3(.24, .12, .2), .3); k.ink(BONE, false, true); for i in 4: var x := -.12 + i * .08; k.blade([Vector3(x, 0, -.72), Vector3(x * 1.7, .08, -1.0), Vector3(x * 2.0, -.16, -1.38)], .035, .8, Vector3.RIGHT, 1.0)),
	"pelvis": Kit.painted("ghoul_pelvis", func(k: Kit):
		k.ink(RAG, true); k.orb(Vector3(0, -.02, 0), Vector3(.25, .19, .2)); k.ink(RAG.darkened(.25)); for i in 6: var a := i * TAU / 6; var p := Vector3(cos(a) * .22, -.08, sin(a) * .18); k.blade([p, p * 1.15 + Vector3.DOWN * .25, p * 1.05 + Vector3.DOWN * .5], .11, .15, Vector3(-sin(a), 0, cos(a)).cross(Vector3.UP), 1.0)),
	"chest": Kit.painted("ghoul_chest", func(k: Kit):
		k.ink(SKIN, true); k.loft([[Vector3(0, -.05, .04), .1, .09], [Vector3(0, .15, .08), .11, .1], [Vector3(0, .42, .1), .24, .16], [Vector3(0, .62, .04), .33, .2], [Vector3(0, .74, -.04), .13, .11]], 9, 0, Vector3.BACK); k.neon(); k.gem(Vector3(0, .36, -.06), Vector3(.12, .2, .1))
		k.ink(BONE, false, true); for i in 4: k.arc(.25 + .035 * sin(i * 1.2), .02, .032, -PI * .97, -PI * .56, 6, Transform3D(Basis(Vector3.RIGHT, .25).scaled(Vector3(1, 1, .85)), Vector3(0, .18 + i * .12, .02)), true); k.arc(.25 + .035 * sin(i * 1.2), .02, .032, -PI * .44, -PI * .03, 6, Transform3D(Basis(Vector3.RIGHT, .25).scaled(Vector3(1, 1, .85)), Vector3(0, .18 + i * .12, .02)), true)
		k.ink(DARK, false, true); k.fins(Vector3(0, .1, .16), Vector3(0, .74, .12), Vector3(0, .12, .42), 5, .07); k.mirror = true; k.blade([Vector3(.2, .66, .04), Vector3(.42, .8, .1), Vector3(.62, 1.02, .3)], .12, .4, Vector3.BACK, .9)),
	"head": Kit.painted("ghoul_head", func(k: Kit):
		k.ink(SKIN, true); k.loft([[Vector3(0, .1, .3), .05, .05], [Vector3(0, .15, .12), .18, .17], [Vector3(0, .14, -.1), .19, .17], [Vector3(0, .07, -.26), .13, .1], [Vector3(0, .04, -.36), .07, .05]], 8, .5); k.ink(DARK, false, true); k.loft([[Vector3(0, .26, .34), .02, .02], [Vector3(0, .28, .08), .12, .06], [Vector3(0, .22, -.2), .1, .05], [Vector3(0, .1, -.38), .02, .02]], 6)
		k.loft([[Vector3(0, -.08, -.02), .13, .05], [Vector3(0, -.13, -.2), .11, .04], [Vector3(0, -.1, -.36), .05, .03]], 6, .5); k.neon(.8); k.box(Vector3(0, -.03, -.2), Vector3(.17, .05, .22), .2)
		k.eyes(Vector3(.095, .13, -.235), Vector3(.1, .035, .05), .5, DARK); k.mirror = true; k.ink(BONE); for i in 4: var z := -.16 - i * .06; k.spike(Vector3(.11 - i * .02, .02, z), Vector3(.1 - i * .02, -.07, z - .01), .018, 4); k.spike(Vector3(.1 - i * .018, -.1, z), Vector3(.1 - i * .018, -.0, z - .01), .016, 4)
		k.ink(DARK, false, true); k.horns([Vector3(.15, .2, .05), Vector3(.28, .32, .2), Vector3(.3, .42, .46)], .05))}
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
