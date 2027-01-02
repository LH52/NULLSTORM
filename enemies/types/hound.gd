extends Foe
## DIRE WOLF: as tall as you, blue-grey with a white mane. Runs around you in a circle, ducks, howls up and jumps for your throat from far away. Punch it in the jump.
const FUR := Color("4f6080"); const MANE := Color("dfe8f5"); const DARK := Color("232a3a")
var b: Beast
var _cool := 1.0
func _init() -> void: title = "DIRE WOLF"; max_hp = 62.0; radius = 1.05; height = 1.15; speed = 15.0; touch_damage = 0.0; credits = 3; color = Color(.45, .75, 1); poise = .35; climbs = 9.0
func build() -> void:
	b = Beast.make(self, {"y": 1.3, "front": .62, "back": .68, "gap": .27, "leg": [.66, .72], "neck": Vector3(0, .32, -.95), "jaw": Vector3(0, -.06, -.1), "tail": Vector3(0, .1, 1.0), "stride": .95, "time": .12, "lift": .4}, {
	"body": Kit.painted("wolf_body", func(k: Kit):
		k.ink(FUR, true); k.loft([[Vector3(0, .12, 1.1), 0, 0], [Vector3(0, .08, .95), .2, .22], [Vector3(0, .0, .55), .29, .3], [Vector3(0, -.02, .1), .27, .29], [Vector3(0, .02, -.45), .39, .44], [Vector3(0, .18, -.85), .28, .33], [Vector3(0, .28, -1.05), 0, 0]], 12)
		k.ink(MANE); for i in 9: for j in 3: var a := (j - 1) * .75; var z := -.95 + i * .13; var r := .34 + .06 * sin(i * 1.3); var d := Vector3(sin(a), cos(a), 0); k.spike(Vector3(0, .12, z) + d * r * .8, Vector3(0, .18, z + .32) + d * (r + .26 - i * .018), .1, 4)
		k.ink(DARK); k.loft([[Vector3(0, -.22, .7), .1, .1], [Vector3(0, -.28, 0), .18, .1], [Vector3(0, -.36, -.5), .2, .14]], 8)),
	"head": Kit.painted("wolf_head", func(k: Kit):
		k.ink(FUR, true); k.orb(Vector3(0, .1, 0), Vector3(.27, .25, .3), 9, 12); k.loft([[Vector3(0, .1, -.1), .2, .17], [Vector3(0, .06, -.4), .13, .12], [Vector3(0, .05, -.68), .1, .09], [Vector3(0, .05, -.74), .0, .0]], 10); k.ink(Color("0d0f14"), true); k.orb(Vector3(0, .12, -.7), Vector3(.06, .05, .05), 5, 7); k.mirror = true
		k.ink(MANE, true); k.orb(Vector3(.2, .0, .0), Vector3(.13, .2, .22), 6, 8); k.ink(FUR.darkened(.2)); k.spike(Vector3(.16, .28, .08), Vector3(.25, .68, .14), .12, 4); k.ink(Color(1, .25, .1), true, false, 1.0); k.orb(Vector3(.13, .17, -.25), Vector3(.05, .035, .04), 5, 7)
		k.ink(Color("f6f0dc")); for i in 4: k.spike(Vector3(.085 - i * .006, .0, -.36 - i * .1), Vector3(.085 - i * .006, -.13 - (.06 if i == 3 else 0.0), -.37 - i * .1), .03, 4)),
	"jaw": Kit.painted("wolf_jaw", func(k: Kit): k.ink(DARK, true); k.loft([[Vector3(0, 0, .0), .14, .07], [Vector3(0, -.03, -.3), .1, .05], [Vector3(0, -.02, -.55), .06, .04], [Vector3(0, -.02, -.6), 0, 0]], 8); k.ink(Color("c4394d"), true); k.orb(Vector3(0, .03, -.28), Vector3(.06, .025, .22), 5, 7); k.mirror = true; k.ink(Color("f6f0dc")); for i in 3: k.spike(Vector3(.065, .0, -.28 - i * .11), Vector3(.065, .12, -.29 - i * .11), .024, 4)),
	"tail": Kit.painted("wolf_tail", func(k: Kit): k.ink(FUR, true); k.loft([[Vector3.ZERO, .08, .08], [Vector3(0, -.05, .35), .16, .16], [Vector3(0, -.2, .75), .13, .13], [Vector3(0, -.32, 1.05), .0, .0]], 9); k.ink(MANE, true); k.orb(Vector3(0, -.24, .85), Vector3(.12, .1, .2), 6, 8)),
	"thigh": Kit.painted("wolf_thigh", func(k: Kit): k.ink(FUR, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -.66), .19, .09, .1)), "shin": Kit.painted("wolf_shin", func(k: Kit): k.ink(DARK, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -.62), .09, .06, 0); k.ink(MANE, true); k.orb(Vector3(0, .05, -.68), Vector3(.11, .16, .07), 6, 8))})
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
