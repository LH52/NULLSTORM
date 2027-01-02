extends Foe
## RIFLEMAN: an orange trooper. Walks, drops on one knee, a red line shows where he aims, then three shots.
const SUIT := Color("2c3444"); const ARMOR := Color("f08a1e"); const GUN := Color("59606e")
var laser: MeshInstance3D
var _cool := 1.5
var _n := 0
var _aimed := Vector3.FORWARD
func _init() -> void: title = "RIFLEMAN"; max_hp = 46.0; radius = .85; height = 1.25; speed = 7.5; touch_damage = 0.0; credits = 3; color = Color(1, .55, .1); poise = .3
static func trooper(key: String, suit: Color, armor: Color, eye: Color, weapon: Mesh, extra := Callable()) -> Dictionary:
	return {"uarm": Rig.uarm(.46, .105, suit), "farm": Rig.farm(.46, .1, suit, armor, true), "thigh": Rig.thigh(.54, .13, suit, armor), "shin": Rig.shin(.58, .115, suit, armor, true), "weapon": weapon,
	"pelvis": Kit.painted(key + "pelvis", func(k: Kit):
		k.ink(suit, true); k.orb(Vector3.ZERO, Vector3(.27, .2, .2)); k.ink(armor.darkened(.45), false); k.arc(.26, .05, .055, 0, TAU, 12, Transform3D(Basis().scaled(Vector3(1, 1, .8)), Vector3(0, .1, 0))); k.ink(GUN, false, true); k.box(Vector3(0, .1, -.23), Vector3(.14, .12, .06)); k.mirror = true; k.box(Vector3(.3, 0, .02), Vector3(.1, .18, .2), .2)),
	"chest": Kit.painted(key + "chest", func(k: Kit):
		k.ink(suit, true); k.loft([[Vector3(0, -.05, 0), .2, .15], [Vector3(0, .2, 0), .25, .18], [Vector3(0, .5, 0), .33, .21], [Vector3(0, .66, 0), .2, .15], [Vector3(0, .76, 0), .1, .1]], 12, 0, Vector3.BACK)
		k.ink(armor, false, true); k.loft([[Vector3(0, .16, -.06), .24, .17], [Vector3(0, .3, -.07), .34, .22], [Vector3(0, .52, -.06), .38, .23], [Vector3(0, .66, -.02), .24, .16]], 8, .5, Vector3.BACK)
		k.ink(armor.darkened(.5)); k.box(Vector3(0, .42, .25), Vector3(.42, .46, .2), .2); k.ink(eye, false, false, 1.0); k.box(Vector3(0, .47, -.302), Vector3(.12, .05, .03))
		k.mirror = true; k.ink(armor, false, true); k.orb(Vector3(.42, .6, 0), Vector3(.19, .16, .2), 6, 8); k.smooth = false; k.ink(armor.lightened(.35), false, true); k.arc(.17, .02, .03, 0, TAU, 10, Transform3D(Basis(Vector3.BACK, -.5), Vector3(.45, .56, 0)))
		if extra.is_valid(): k.mirror = false; extra.call(k)),
	"head": Kit.painted(key + "head", func(k: Kit):
		k.ink(armor, true, true); k.orb(Vector3(0, .15, 0), Vector3(.19, .21, .22), 9, 12); k.ink(suit, true); k.orb(Vector3(0, .05, -.06), Vector3(.15, .13, .18), 6, 10)
		k.ink(Color("10131a")); k.box(Vector3(0, .15, -.16), Vector3(.31, .13, .14), .25); k.ink(eye, false, false, 1.0); k.box(Vector3(0, .155, -.225), Vector3(.25, .055, .03), .2)
		k.ink(armor.darkened(.4)); k.box(Vector3(0, .33, .02), Vector3(.07, .1, .34), .3); k.mirror = true; k.ink(GUN, false, true); k.drum(Vector3(.19, .12, .02), .07, .07, 8, Basis(Vector3.UP, PI / 2)); k.box(Vector3(.1, .01, -.2), Vector3(.07, .08, .1), .3))}
static func rifle() -> Mesh:
	return Kit.painted("rifle", func(k: Kit):
		k.ink(GUN, false, true); k.box(Vector3(0, .05, -.25), Vector3(.1, .17, .62), .15); k.ink(Color("23272f"), false, true); k.drum(Vector3(0, .07, -.85), .035, .66, 8); k.drum(Vector3(0, .07, -1.15), .06, .16, 8); k.box(Vector3(0, .0, .22), Vector3(.08, .16, .34), .2); k.box(Vector3(0, -.13, -.32), Vector3(.07, .26, .12), .15, Basis(Vector3.RIGHT, .25)); k.box(Vector3(0, -.1, 0), Vector3(.06, .18, .08), .15)
		k.ink(ARMOR, false, true); k.box(Vector3(0, .1, -.55), Vector3(.13, .1, .34), .2); k.drum(Vector3(0, .2, -.2), .045, .26, 8); k.ink(Color(1, .3, .05), false, false, 1.0); k.drum(Vector3(0, .2, -.335), .03, .02, 8))
func build() -> void:
	Rig.make(self, {"hip": 1.1, "leg": [.54, .58]}, trooper("rifleman", SUIT, ARMOR, Color(1, .5, .05), rifle())); laser = beam(Color(1, .1, .05))
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			var side := flat(d).cross(Game.up).normalized() * _side; var want := side * .8 + flat(d).normalized() * clampf((l - 18.0) / 8.0, -1.0, 1.0)
			walk(want.limit_length(1.0) * speed, delta); look(d, delta, 9.0)
			if _turn_t <= 0.0 and randf() < delta * .4: _side = -_side
			if _cool <= 0.0 and l < 55.0 and is_on_floor() and can_attack(): wind("aim", SHOT, .75)
		"aim":
			steer(Vector3.ZERO, delta, 50.0); look(d, delta, 12.0); if st < due * .8: _aimed = lead(40.0, .45)
			if st > due: go("fire"); heat(.6); _n = 0
		"fire":
			steer(Vector3.ZERO, delta, 50.0); look(_aimed - center(), delta, 12.0)
			if _n < 3 and st > _n * .16:
				var m := rig.muzzle(1.25); var s := shoot_at(_aimed + Vector3(randf() - .5, randf() - .5, randf() - .5) * .9 * _n, 40.0, 7.0, m); s.look = "bolt"; s.size = 1.5; _n += 1; Audio.play("enemy_shoot", m, 1.25); FX.muzzle(m, color, s.vel.normalized()); rig.hand[1].z += .2
			if st > .8: _cool = randf_range(1.8, 3.2); go("move")
func _process(delta: float) -> void:
	super(delta)
	if laser: if state == "aim" and active: aim_beam(laser, rig.muzzle(1.25), _aimed, .015 + .03 * clampf(st / maxf(due, .01), 0, 1), 1.2)
	else: laser.visible = false
func pose(delta: float) -> void:
	var p := {"r": Vector3(.3, -.42, -.28), "w": Vector3(-.55, -.35, -1), "two": .5, "twist": .2}; var r := 10.0
	if state in ["aim", "fire"]:
		var v := (model.global_basis.inverse() * (_aimed - center())).normalized(); p = {"drop": .38, "lean": .12, "twist": .35, "r": Vector3(.17, -.13, -.3), "w": v, "two": .5, "nod": -.05}; r = 16.0
	if stun > 0.0: p = {"lean": -.45, "roll": .25, "nod": .4, "r": Vector3(.75, .1, -.1), "w": Vector3(.5, .8, -.5), "l": Vector3(-.8, 0, .1)}; r = 20.0
	rig.pose(p, delta, r)
