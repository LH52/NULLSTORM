extends Foe
## BREACHER: red, wide, with a drum shotgun. Walks straight at you. He plants his feet, the cone on the floor shows where it goes, then two blasts. Far away it is harmless.
const Trooper := preload("res://enemies/types/lancer.gd")
const SUIT := Color("3a2530"); const ARMOR := Color("d9303a"); const REACH := 15.0
var _cool := 1.2
var _n := 0
var _dir := Vector3.FORWARD
func _init() -> void: title = "BREACHER"; max_hp = 105.0; radius = 1.05; height = 1.45; speed = 8.5; touch_damage = 0.0; credits = 5; color = Color(1, .25, .25); poise = .4; knock_resist = .35
static func shotgun() -> Mesh:
	return Kit.painted("shotgun", func(k: Kit):
		k.ink(Color("3a3f4a"), false, true); k.box(Vector3(0, .06, -.15), Vector3(.17, .22, .5), .15); k.mirror = true; k.drum(Vector3(.06, .1, -.7), .065, .8, 9); k.ink(Color("15171c")); k.drum(Vector3(.06, .1, -1.11), .05, .02, 9); k.mirror = false
		k.ink(ARMOR, false, true); k.drum(Vector3(0, -.14, -.25), .19, .2, 12, Basis(Vector3.UP, PI / 2)); k.box(Vector3(0, .02, -.72), Vector3(.24, .13, .3), .25); k.ink(Color("6b4630")); k.box(Vector3(0, -.02, .28), Vector3(.1, .2, .4), .2))
func build() -> void:
	var m := Trooper.trooper("breacher", SUIT, ARMOR, Color(1, .8, .2), shotgun(), func(k: Kit):
		k.mirror = true; k.ink(ARMOR.darkened(.2), false, true); k.box(Vector3(.46, .66, 0), Vector3(.38, .3, .46), .2, Basis(Vector3.BACK, -.25)); k.ink(Color("f2e6c8"), false, true); k.box(Vector3(.46, .74, -.23), Vector3(.24, .07, .03), .2, Basis(Vector3.BACK, -.25)); k.mirror = false; k.ink(SUIT.lightened(.1)); k.box(Vector3(0, .78, .05), Vector3(.5, .22, .36), .2))
	Rig.make(self, {"s": 1.2, "hip": 1.06, "wide": .42, "gap": .2, "stance": .16, "leg": [.52, .56]}, m)
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			walk(flat(d).normalized() * speed * (1.0 if l > 6.0 else 0.0), delta); look(d, delta, 7.0)
			if _cool <= 0.0 and l < 12.0 and is_on_floor() and can_attack(1.5): _n = 0; wind("plant", SHOT, .7, .8)
		"plant":
			steer(Vector3.ZERO, delta, 60.0); look(d, delta, 9.0)
			if st < due * .75: _dir = d.normalized()
			if tick % 5 == 0: var s := flat(_dir).normalized(); for a in [-.24, .24]: FX.telegraph_line(global_position + Game.up * .1, global_position + Game.up * .1 + s.rotated(Game.up, a) * REACH, .35, .12, WARN[SHOT])
			if st > due: go("blast"); _blast()
		"blast":
			steer(Vector3.ZERO, delta, 30.0)
			if st > .45:
				_n += 1
				if _n < 2 and l < 16.0: wind("plant", SHOT, .4, .9)
				elif st > 1.1: _cool = randf_range(1.6, 2.6); go("move")
func _blast() -> void:
	var from := rig.muzzle(1.3); heat(0.0); FX.muzzle(from, color, _dir); FX.explosion(from + _dir * .4, color, 1.3); Audio.play("enemy_shoot", from, .55, 3.0); velocity -= flat(_dir) * 7.0; rig.hand[1].z += .35; var r := _dir.cross(Game.up).normalized(); var u := r.cross(_dir)
	for i in 11: var a := i * 2.4; var q := .22 * sqrt(i / 11.0); var s := shoot_at(from + _dir * 10.0 + (r * cos(a) + u * sin(a) * .7) * q * 10.0, 34.0, 4.5, from); s.look = "shard"; s.size = .9; s.life = REACH / 34.0 / Game.pace.shot; s.trail = i % 3 == 0
func pose(delta: float) -> void:
	var p := {"r": Vector3(.34, -.5, -.3), "w": Vector3(-.3, -.15, -1), "two": .7, "lean": .12}; var r := 9.0
	if state in ["plant", "blast"]: var v := (model.global_basis.inverse() * _dir).normalized(); p = {"drop": .25, "lean": .22, "twist": .3, "push": .1, "r": Vector3(.28, -.3, -.32), "w": v, "two": .7}; r = 14.0
	if stun > 0.0: p = {"lean": -.45, "roll": -.2, "r": Vector3(.8, .2, 0), "w": Vector3(.3, .9, -.4), "l": Vector3(-.8, 0, .1)}; r = 18.0
	rig.pose(p, delta, r)
