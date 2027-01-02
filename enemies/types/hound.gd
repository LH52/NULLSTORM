extends Foe
## DIRE WOLF: as tall as you, blue-grey with a white mane. Runs around you in a circle, ducks, howls up and jumps for your throat from far away. Punch it in the jump.
const FUR := Color("48587c"); const MANE := Color("8fb4e0"); const DARK := Color("232a3a")
var b: Beast
var _cool := 1.0
func _init() -> void: title = "DIRE WOLF"; max_hp = 62.0; radius = 1.05; height = 1.15; speed = 15.0; touch_damage = 0.0; credits = 3; color = Color(.45, .75, 1); poise = .35; climbs = 9.0
func build() -> void:
	b = Beast.make(self, {"y": 1.3, "front": .62, "back": .68, "gap": .27, "leg": [.66, .72], "neck": Vector3(0, .32, -.95), "jaw": Vector3(0, -.06, -.1), "tail": Vector3(0, .1, 1.0), "stride": .95, "time": .12, "lift": .4}, {
	"body": Kit.painted("wolf_body", func(k: Kit):
		k.ink(FUR, true); k.loft([[Vector3(0, .12, 1.1), 0, 0], [Vector3(0, .08, .95), .2, .22], [Vector3(0, .0, .55), .29, .3], [Vector3(0, .02, .1), .22, .24], [Vector3(0, .02, -.45), .36, .42], [Vector3(0, .18, -.85), .26, .31], [Vector3(0, .28, -1.05), 0, 0]], 9)
		k.ink(MANE.darkened(.35), false, true); k.loft([[Vector3(0, .22, -.2), .2, .16], [Vector3(0, .2, -.5), .44, .36], [Vector3(0, .3, -.9), .32, .28]], 6, .5); k.loft([[Vector3(0, .12, .95), .16, .16], [Vector3(0, .1, .65), .33, .3], [Vector3(0, .1, .35), .24, .22]], 6, .5)
		k.neon(); for i in 5: k.blade([Vector3(0, .36, -.75 + i * .3), Vector3(0, .62, -.6 + i * .3), Vector3(0, .84 - .05 * i, -.25 + i * .3)], .09, .35, Vector3.RIGHT, .9)
		k.mirror = true; k.ink(MANE.darkened(.35), false, true); for i in 3: k.blade([Vector3(.3, .22, -.75 + i * .2), Vector3(.48, .46, -.6 + i * .2), Vector3(.5, .6, -.2 + i * .22)], .11, .35, Vector3.UP, .9)
		k.neon(); k.box(Vector3(.36, .02, -.42), Vector3(.05, .07, .4), .2)),
	"head": Kit.painted("wolf_head", func(k: Kit):
		k.ink(FUR, true); k.loft([[Vector3(0, .1, .28), .1, .1], [Vector3(0, .12, .05), .25, .22], [Vector3(0, .12, -.2), .2, .17], [Vector3(0, .07, -.45), .11, .1], [Vector3(0, .05, -.72), .08, .07], [Vector3(0, .05, -.78), 0, 0]], 8, .5); k.ink(MANE.darkened(.35), false, true); k.loft([[Vector3(0, .3, .2), .05, .03], [Vector3(0, .31, -.02), .17, .06], [Vector3(0, .24, -.3), .1, .05], [Vector3(0, .15, -.74), .04, .03]], 6)
		k.ink(Color(1, .25, .1), false, false, 1.0); k.mirror = true; k.box(Vector3(.155, .17, -.25), Vector3(.05, .045, .17), .3, Basis(Vector3.RIGHT, .35) * Basis(Vector3.UP, .3)); k.ink(MANE.darkened(.35), false, true); k.blade([Vector3(.15, .26, .1), Vector3(.24, .5, .2), Vector3(.27, .78, .42)], .11, .35, Vector3.BACK, .9); k.blade([Vector3(.22, .05, .05), Vector3(.34, .0, .25), Vector3(.36, -.02, .5)], .13, .3, Vector3.UP, .9)
		k.ink(Color("e6ecf5"), false, true); for i in 4: k.spike(Vector3(.095 - i * .008, .0, -.36 - i * .1), Vector3(.095 - i * .008, -.13 - (.08 if i == 3 else 0.0), -.37 - i * .1), .03, 4)),
	"jaw": Kit.painted("wolf_jaw", func(k: Kit): k.ink(DARK, true); k.loft([[Vector3(0, 0, .0), .14, .07], [Vector3(0, -.03, -.3), .1, .05], [Vector3(0, -.02, -.55), .06, .04], [Vector3(0, -.02, -.6), 0, 0]], 8); k.ink(Color("c4394d"), true); k.orb(Vector3(0, .03, -.28), Vector3(.06, .025, .22), 5, 7); k.mirror = true; k.ink(Color("f6f0dc")); for i in 3: k.spike(Vector3(.065, .0, -.28 - i * .11), Vector3(.065, .12, -.29 - i * .11), .024, 4)),
	"tail": Kit.painted("wolf_tail", func(k: Kit): k.ink(FUR, true); k.loft([[Vector3.ZERO, .08, .08], [Vector3(0, -.05, .35), .16, .16], [Vector3(0, -.2, .75), .13, .13], [Vector3(0, -.32, 1.05), .0, .0]], 9); k.neon(); k.blade([Vector3(0, -.12, .6), Vector3(0, -.2, 1.0), Vector3(0, -.1, 1.5)], .14, .3, Vector3.UP, .9)),
	"thigh": Kit.painted("wolf_thigh", func(k: Kit): k.ink(FUR, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -.66), .19, .09, .1, 7); k.neon(); k.drum(Vector3(0, 0, -.66), .09, .06, 8)), "shin": Kit.painted("wolf_shin", func(k: Kit): k.ink(DARK, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -.62), .09, .06, 0); k.ink(MANE.darkened(.35), false, true); k.loft([[Vector3(0, .05, -.1), .07, .07], [Vector3(0, .05, -.25), .1, .1], [Vector3(0, .02, -.5), .07, .07]], 6, .5); k.box(Vector3(0, .05, -.67), Vector3(.2, .28, .1), .3); for i in 3: k.spike(Vector3((i - 1) * .07, .16, -.68), Vector3((i - 1) * .08, .32, -.72), .035, 4))})
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			var f := flat(d).normalized(); walk((f.cross(Game.up) * _side + f * clampf((l - 13.0) / 6.0, -.8, 1.0)).normalized() * speed, delta, 40.0); look(velocity, delta, 10.0)
			if _cool <= 0.0 and l < 20.0 and is_on_floor() and can_attack(): wind("crouch", PARRY, .6, 1.3)
		"crouch":
			steer(Vector3.ZERO, delta, 50.0); moving = Vector3.ZERO; look(d, delta, 12.0)
			if st > due: go("jump"); heat(1.0); parry_open = true; var t := clampf(l / 27.0, .28, .7); velocity = (pc + pv * t * .5 - center()).limit_length(20.0) / t + Game.up * Game.GRAVITY * t * .5; _was_air = true; Audio.play("enemy_leap", center(), .8)
		"jump":
			moving = velocity; look(velocity, delta, 20.0)
			if strike(14.0, 2.4): parry_open = false; st = 1.0
			if st > .8 or (st > .2 and is_on_floor()): go("rest"); heat(0.0)
		"rest":
			steer(Vector3.ZERO, delta, 22.0)
			if st > .9: _side = -_side; _cool = randf_range(1.3, 2.4); go("move")
func pose(delta: float) -> void:
	var p := {"jaw": .08, "nod": -.05}; var r := 10.0
	match state:
		"crouch": p = {"drop": .5, "pitch": .22, "jaw": .7, "nod": .15, "push": -.25, "wag": .6}
		"jump": p = {"pitch": .3 if st < .25 else -.15, "jaw": .9, "nod": .1, "push": .2}; r = 18.0
		"rest": p = {"drop": .25, "nod": -.35, "jaw": .35}
	if stun > 0.0: p = {"drop": .4, "roll": .6, "nod": .4, "jaw": .5}; r = 16.0
	b.pose(p, delta, r)
