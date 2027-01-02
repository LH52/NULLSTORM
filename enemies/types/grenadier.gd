extends Foe
## GRENADIER: a round green soldier with a sack of bombs. Keeps his distance, swings his arm back and throws three. Red circles on the floor show where they land.
const Trooper := preload("res://enemies/types/lancer.gd")
const SUIT := Color("33452f"); const ARMOR := Color("6fa02e"); const R := 4.2
var _cool := 1.6
var _n := 0
func _init() -> void: title = "GRENADIER"; max_hp = 70.0; radius = 1.05; height = 1.3; speed = 6.5; touch_damage = 0.0; credits = 5; color = Color(.6, 1, .25); poise = .35; knock_resist = .2
func build() -> void:
	var bomb := Kit.painted("handbomb", func(k: Kit): k.ink(Color("3a4054"), false, true); k.drum(Vector3(0, 0, -.16), .17, .3, 6); k.neon(); k.arc(.17, .02, .03, 0, TAU, 6, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -.16))); k.ink(Color(1, .35, .05), false, false, 1.0); k.box(Vector3(0, .17, -.16), Vector3(.07, .05, .07), .2))
	var m := Trooper.trooper("grenadier", SUIT, ARMOR, Color(1, .9, .3), bomb, func(k: Kit):
		k.ink(Color("6e5535")); k.box(Vector3(0, .4, .46), Vector3(.66, .7, .42), .22); k.ink(Color("4b3a24")); k.box(Vector3(0, .66, .46), Vector3(.7, .1, .46), .2); for i in 3: k.ink(Color("3a4054"), false, true); k.drum(Vector3(-.24 + i * .24, .78, .5), .12, .42, 8, Basis(Vector3.RIGHT, PI / 2)); k.neon(); k.drum(Vector3(-.24 + i * .24, 1.0, .5), .09, .03, 8, Basis(Vector3.RIGHT, PI / 2))
		k.ink(ARMOR.darkened(.15), false, true); k.loft([[Vector3(0, -.08, -.08), .28, .24], [Vector3(0, .12, -.16), .42, .32], [Vector3(0, .3, -.14), .4, .28]], 8, .5, Vector3.BACK); k.ink(Color("4b3a24")); k.box(Vector3(.02, .38, -.3), Vector3(.1, .78, .08), .2, Basis(Vector3.BACK, .7)))
	Rig.make(self, {"s": 1.08, "hip": .9, "gap": .2, "stance": .16, "leg": [.44, .5], "wide": .42, "stride": .45}, m)
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			var side := flat(d).cross(Game.up).normalized() * _side; walk((side * .7 + flat(d).normalized() * clampf((l - 24.0) / 6.0, -1.0, 1.0)).limit_length(1.0) * speed, delta); look(d, delta, 7.0)
			if _turn_t <= 0.0 and randf() < delta * .3: _side = -_side
			if _cool <= 0.0 and l < 60.0 and is_on_floor() and can_attack(1.3): _n = 0; wind("draw", SHOT, .6, .8)
		"draw":
			steer(Vector3.ZERO, delta, 50.0); look(d, delta, 9.0)
			if st > due: go("throw"); heat(0.0); _throw()
		"throw":
			steer(Vector3.ZERO, delta, 50.0); look(d, delta, 9.0)
			if st > .3:
				_n += 1
				if _n < 3: wind("draw", SHOT, .22, 1.0 + _n * .1)
				elif st > .9: _cool = randf_range(2.6, 4.0); go("move")
func _throw() -> void:
	var t: float = 1.25 * Game.pace.tell; var to := pc + flat(pv) * (.25 + .3 * _n); var r := cast(to + Game.up, to - Game.up * 25.0); if r: to = r.position
	lob(self, rig.grip.global_position + Game.up * .3, to, t, 15.0, R, color); Audio.play("enemy_shoot", center(), .8)
## A bomb on an arc, with its circle on the floor
static func lob(foe: Foe, from: Vector3, to: Vector3, t: float, dmg: float, r: float, c: Color) -> Shot:
	var k: float = Game.pace.shot; var g := 24.0; var s := Shot.new(); s.pos = from; s.vel = ((to - from) / t + Game.up * .5 * g * t) / k; s.drop = g / k / k * k; s.damage = dmg; s.color = c; s.look = "star"; s.size = 2.2; s.radius = .4; s.blast = r; s.life = (t + .4) * k; s.owner_node = foe; s.parryable = true
	Shots.fire(s); FX.telegraph_circle(to, r, t, WARN[DODGE]); return s
func pose(delta: float) -> void:
	var p := {"r": Vector3(.5, -.55, -.35), "w": Vector3.UP, "l": Vector3(-.45, -.6, -.3)}; var r := 9.0
	match state:
		"draw": p = {"twist": .7, "lean": -.3, "push": -.1, "r": Vector3(.7, .2, .55), "w": Vector3.UP, "l": Vector3(-.35, .1, -.85)}; r = 11.0
		"throw": p = {"twist": -.6, "lean": .5, "push": .15, "r": Vector3(.1, -.1, -.95), "w": Vector3.FORWARD, "l": Vector3(-.5, -.5, .4)}; r = 24.0
	if stun > 0.0: p = {"lean": -.4, "r": Vector3(.8, .2, 0), "l": Vector3(-.8, .2, 0)}; r = 18.0
	rig.pose(p, delta, r)
	rig.grip.visible = not (state == "throw" and st < .25)
