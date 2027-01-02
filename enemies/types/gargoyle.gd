extends Foe
## GARGOYLE: a stone demon with bat wings and fire in its cracks. Flies low and slowly. Throws one big ball of fire, or pulls its wings back and dives with the claws first: punch it then.
const Maw := preload("res://enemies/types/maw.gd")
const STONE := Color("5c5a70"); const DARK := Color("38364a"); const FIRE := Color(1, .5, .08)
var wings: Array[Node3D] = []
var _cool := 1.5
var _n := 0
var _fold := 0.0
func _init() -> void: title = "GARGOYLE"; max_hp = 85.0; radius = 1.3; flying = true; speed = 10.0; touch_damage = 0.0; credits = 5; color = Color(1, .5, .1); second = Color(1, .8, .3); knock_resist = .35; poise = .4
func build() -> void:
	var m := {"uarm": Rig.uarm(.5, .15, STONE), "farm": Kit.painted("garg_farm", func(k: Kit): k.ink(STONE, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -.45), .15, .13, .2); k.orb(Vector3(0, 0, -.56), Vector3(.17, .13, .17), 6, 8); k.ink(DARK); for i in 3: k.spike(Vector3((i - 1) * .1, 0, -.66), Vector3((i - 1) * .15, -.1, -1.0), .05, 5)),
	"pelvis": Kit.painted("garg_pelvis", func(k: Kit):
		k.ink(STONE, true); k.orb(Vector3.ZERO, Vector3(.32, .26, .28)); k.ink(DARK, true); k.tube_(Vector3(0, -.05, .2), Vector3(0, -.4, .9), .12, .07); k.tube_(Vector3(0, -.4, .9), Vector3(0, -.3, 1.5), .07, .03); k.ink(FIRE, false, false, .8); k.spike(Vector3(0, -.32, 1.45), Vector3(0, -.15, 1.9), .13, 4); k.mirror = true; k.ink(STONE, true); k.tube_(Vector3(.2, -.08, 0), Vector3(.34, -.45, -.4), .2, .15, .1); k.tube_(Vector3(.34, -.45, -.4), Vector3(.3, -.95, .05), .14, .1); k.orb(Vector3(.3, -1.02, -.05), Vector3(.14, .09, .2), 6, 8); k.ink(DARK); for i in 3: k.spike(Vector3(.3 + (i - 1) * .08, -1.03, -.2), Vector3(.3 + (i - 1) * .12, -1.14, -.44), .045, 4)),
	"chest": Kit.painted("garg_chest", func(k: Kit):
		k.ink(STONE, true); k.loft([[Vector3(0, -.05, 0), .25, .22], [Vector3(0, .25, 0), .36, .29], [Vector3(0, .52, .02), .48, .33], [Vector3(0, .7, 0), .32, .24], [Vector3(0, .82, -.02), .15, .14]], 12, 0, Vector3.BACK); k.ink(FIRE, false, false, 1.0); for q in [[Vector3(0, .55, -.33), Vector3(.1, .4, -.33)], [Vector3(.1, .4, -.33), Vector3(-.03, .28, -.31)], [Vector3(-.03, .28, -.31), Vector3(.05, .1, -.27)], [Vector3(.1, .4, -.33), Vector3(.28, .45, -.27)], [Vector3(-.03, .28, -.31), Vector3(-.24, .33, -.27)]]: k.loft([[q[0], .025, .03], [q[1], .025, .03]], 4)
		k.ink(DARK); k.mirror = true; for i in 3: k.spike(Vector3(.42 + i * .05, .68 - i * .1, 0), Vector3(.62 + i * .1, .95 - i * .16, .08), .09, 5)),
	"head": Kit.painted("garg_head", func(k: Kit):
		k.ink(STONE, true); k.loft([[Vector3(0, .12, .26), .12, .12], [Vector3(0, .16, .04), .23, .21], [Vector3(0, .12, -.16), .2, .16], [Vector3(0, .0, -.32), .13, .1]], 8, .5); k.ink(DARK, false, true); k.loft([[Vector3(0, .36, .18), .06, .05], [Vector3(0, .32, -.04), .19, .08], [Vector3(0, .2, -.27), .15, .05], [Vector3(0, .05, -.42), .04, .04]], 6, .5); k.loft([[Vector3(0, -.1, -.08), .16, .06], [Vector3(0, -.15, -.26), .13, .05], [Vector3(0, -.12, -.4), .06, .03]], 6, .5)
		k.ink(FIRE, false, false, 1.0); k.box(Vector3(0, -.065, -.27), Vector3(.2, .04, .18), .2); k.eyes(Vector3(.105, .13, -.28), Vector3(.12, .04, .05), .5, DARK); k.mirror = true; k.ink(Color("c9cede"), false, true); for i in 3: k.spike(Vector3(.12 - i * .035, -.02, -.3 - i * .05), Vector3(.12 - i * .035, -.13, -.32 - i * .05), .025, 4)
		k.ink(DARK, false, true); k.horns([Vector3(.15, .28, .02), Vector3(.36, .44, .12), Vector3(.42, .74, .12), Vector3(.3, .98, -.02)], .09); k.blade([Vector3(.2, .1, .05), Vector3(.4, .16, .2), Vector3(.56, .3, .46)], .1, .35, Vector3.UP, .9))}
	Rig.make(self, {"s": 1.35, "hip": -.35, "wide": .48, "arm": [.5, .56], "neck": .2, "head_z": -.06}, m)
	for s in [-1.0, 1.0]: var w := pivot(rig.chest, Vector3(.25 * s, .8, .35)); wings.append(w); part(w, Maw.wing("garg", s, 2.5, DARK, Color("7a3020")))
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			fly(orbit(16.0, 4.5 + sin(age * .8 + _slot), .5), speed, delta, 20.0); look(d, delta, 6.0)
			if _cool <= 0.0 and l < 40.0 and can_attack(1.3): _n += 1; if _n % 2 and l < 26.0: wind("back", PARRY, .7, .8)
			else: wind("ball", SHOT, .8, .8)
		"ball":
			fly(center(), 1.0, delta); look(d, delta, 9.0)
			if st > due: go("after"); var from := center() + d.normalized() * 1.6 + Game.up * .8; var s := shoot_at(lead(20.0, .5), 20.0, 13.0, from); s.look = "orb"; s.size = 3.2; s.radius = .8; s.blast = 3.0; s.color = FIRE; s.homing = .35; s.life = 5.0; Audio.play("enemy_shoot", from, .55); FX.muzzle(from, FIRE, d.normalized())
		"back":
			fly(center() - d.normalized() * 2.0 + Game.up, 4.0, delta); look(d, delta, 12.0)
			if st > due: go("dive"); parry_open = true; heat(1.0); velocity = (pc + pv * .25 - center()).normalized() * 36.0 * Game.pace.enemy; Audio.play("enemy_leap", center(), .7)
		"dive":
			moving = velocity; look(velocity, delta, 20.0)
			if strike(15.0, 2.5): parry_open = false; st = 1.2
			if st > .95 or is_on_wall() or is_on_floor(): go("after"); heat(0.0)
		"after":
			fly(center() + Game.up * 2.0, 4.0, delta); look(d, delta, 4.0)
			if st > .8: _cool = randf_range(1.6, 2.8); go("move")
func pose(delta: float) -> void:
	var p := {"lean": .3, "l": Vector3(-.5, -.5, -.45), "r": Vector3(.5, -.5, -.45)}; var r := 9.0; var want := 0.0
	match state:
		"ball": p = {"lean": -.25, "l": Vector3(-.28, .6, -.35), "r": Vector3(.28, .6, -.35), "nod": .1}
		"back": p = {"lean": .1, "push": -.3, "l": Vector3(-.85, .2, .4), "r": Vector3(.85, .2, .4)}; want = .9
		"dive": p = {"lean": 1.0, "nod": -.4, "push": .3, "l": Vector3(-.3, .1, -1.0), "r": Vector3(.3, .1, -1.0)}; r = 20.0; want = 1.3
		"after": p = {"lean": .5, "l": Vector3(-.3, -.5, -.8), "r": Vector3(.3, -.5, -.8)}; r = 14.0
	if stun > 0.0: p = {"lean": -.5, "roll": .4, "l": Vector3(-.9, .2, .1), "r": Vector3(.9, -.1, .1)}; r = 18.0
	_fold = lerpf(_fold, want, 1.0 - exp(-delta * 9.0)); rig.pose(p, delta, r); model.position.y = sin(age * 5.0) * .12
	for i in 2: var s := -1.0 if i == 0 else 1.0; wings[i].rotation = Vector3(0, -s * (.35 + _fold * .85), s * (sin(age * 5.0) * .5 * (1.0 - _fold * .6) + _fold * .3))
