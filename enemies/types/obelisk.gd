extends Foe
## TOTEM: three wooden faces on top of each other. One face turns to you, its eyes light up and it opens its mouth: red shoots spirals, blue full rings with a gap, yellow a sweeping fan. Hard as stone, but soft while it shoots.
const PAINT := [Color("d8402a"), Color("2a84d8"), Color("dca028")]
const WOOD := Color("4a4560")
var faces: Array[Node3D] = []
var jaws: Array[Node3D] = []
var _cool := 1.5
var _open := 0.0
var _kind := 0
var _next := 0.0
var _a := 0.0
var _k := 0
var _spot := Vector3.ZERO
func _init() -> void: title = "TOTEM"; max_hp = 210.0; radius = 1.7; flying = true; speed = 6.0; touch_damage = 0.0; credits = 11; color = Color(1, .6, .2); second = Color(.3, .9, 1); knock_resist = .95; poise = 9.0; spawn_time = 1.0
func build() -> void:
	_kind = randi() % 3
	for i in 3:
		var c: Color = PAINT[i]; var f := pivot(model, Vector3(0, 2.0 - i * 2.0, 0)); faces.append(f); part(f, Kit.painted("totem_face%d" % i, func(k: Kit):
			k.ink(WOOD, false, true); k.loft([[Vector3(0, -.95, 0), .95, .95], [Vector3(0, -.6, 0), 1.3, 1.3], [Vector3(0, .5, 0), 1.25, 1.25], [Vector3(0, .95, 0), .95, .95]], 8, .5, Vector3.BACK); k.ink(c, false, false, .9); k.drum(Vector3(0, .97, 0), .8, .12, 8, Basis(Vector3.RIGHT, PI / 2)); k.drum(Vector3(0, -.97, 0), .8, .12, 8, Basis(Vector3.RIGHT, PI / 2))
			k.ink(c.darkened(.25), false, true); k.loft([[Vector3(0, .95, -.9), .5, .12], [Vector3(0, .5, -1.28), .95, .18], [Vector3(0, .1, -1.3), .6, .16], [Vector3(0, -.22, -1.42), .22, .12]], 6, .5, Vector3.BACK); k.ink(Color("0e0c16")); k.box(Vector3(0, -.45, -1.12), Vector3(1.4, .62, .25), .2); k.ink(c, false, false, .9); k.box(Vector3(0, -.5, -1.2), Vector3(1.1, .22, .16), .2)
			k.ink(Color("c9cede"), false, true); for q in 5: k.spike(Vector3(-.52 + q * .26, -.12, -1.28), Vector3(-.5 + q * .25, -.48, -1.36), .1, 4)
			k.mirror = true; k.ink(c, false, false, 1.0); k.box(Vector3(.5, .34, -1.38), Vector3(.62, .17, .14), .3, Basis(Vector3.UP, -.35) * Basis(Vector3.BACK, [.45, .15, -.25][i])); k.ink(c, false, true)
			k.blade([Vector3(1.0, .2, -.2), Vector3(1.75, .55 - i * .35, 0), Vector3(2.5, .95 - i * .95, .1)], .4, .25, Vector3.BACK, 1.0); k.blade([Vector3(1.0, -.2, -.3), Vector3(1.5, -.1 - i * .3, -.2), Vector3(1.95, .05 - i * .6, -.1)], .25, .25, Vector3.BACK, 1.0)))
		var j := pivot(f, Vector3(0, -.35, -1.0)); jaws.append(j); part(j, Kit.painted("totem_jaw%d" % i, func(k: Kit): k.ink(c.darkened(.15), false, true); k.box(Vector3(0, -.25, -.25), Vector3(1.5, .4, .55), .3); k.ink(Color("fff3da")); for q in 4: k.spike(Vector3(-.45 + q * .3, -.08, -.42), Vector3(-.45 + q * .3, .26, -.46), .1, 4)))
	part(faces[0], Kit.painted("totem_crown", func(k: Kit): for i in 7: var a := (i - 3) * .38; k.ink(PAINT[i % 3]); k.blade([Vector3(sin(a) * .5, .9, 0), Vector3(sin(a) * 1.2, .9 + cos(a) * 1.1, .05), Vector3(sin(a) * 1.5, .9 + cos(a) * 2.0, .2)], .24, .15, Vector3.BACK, .8)))
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			if _spot == Vector3.ZERO or center().distance_to(_spot) < 3.0: _spot = orbit(24.0, randf_range(3.0, 6.0), randf_range(.5, 1.4))
			fly(_spot, speed, delta, 10.0); guard = minf(guard, .45) if guard >= .45 else guard
			if _cool <= 0.0 and l < 70.0 and can_attack(3.0): _kind = (_kind + 1) % 3; wind("open", SHOT, 1.0, .45)
		"open":
			fly(center(), 1.0, delta); if guard > .44: guard = 1.0
			if st > due: go("fire"); _next = 0.0; _k = 0; _a = randf() * TAU
		"fire":
			fly(center(), 1.0, delta); heat(.25); _next -= delta; var b := flat(d).normalized(); var c: Vector3 = faces[_kind].global_position; var to := pc - c; var slope := clampf(to.dot(Game.up) / maxf(flat(to).length(), 4.0), -1.2, 1.2); var col: Color = PAINT[_kind]
			while _next <= 0.0:
				_k += 1
				match _kind:
					0:                                # three turning arms
						_next += .095; _a += .17
						for i in 3: _one(c, b, _a + i * TAU / 3, slope, 16.0, col)
					1:                                # full rings with a gap that wanders
						_next += .7; _a += .35; var n := 24
						for i in n: if absf(angle_difference(i * TAU / n, sin(_k * .9) * .7)) > .3: _one(c, b, i * TAU / n, slope, 14.0, col)
					2:                                # a fan that sweeps over you and back
						_next += .12; var w := sin(_k * .23) * .9
						for i in 2: _one(c, b, w + (i - .5) * .55, slope, 22.0, col)
				if _k % 4 == 0: Audio.play("enemy_shoot", c, 1.2, -8.0)
			if st > 3.8: _cool = randf_range(1.8, 2.8); _spot = Vector3.ZERO; go("move"); guard = .45 if guard >= 1.0 else guard
func _one(c: Vector3, b: Vector3, a: float, slope: float, sp: float, col: Color) -> void:
	var dir := b.rotated(Game.up, a); var s := shoot_at(c + dir + Game.up * slope * cos(a), sp, 8.0, c + dir * 1.5); s.color = col; s.size = 1.45; s.life = 4.5; s.trail = false
func pose(delta: float) -> void:
	var on := state in ["open", "fire"]; var k := 1.0 - exp(-delta * 7.0); _open = lerpf(_open, 1.0 if on else 0.0, k); var d := flat(to_player()); var yaw := atan2(-d.x, -d.z) if d.length() > .5 and P else 0.0; model.rotation.x = 0.0; model.position.y = sin(age * 1.4) * .15
	for i in 3:
		var mine := i == _kind; faces[i].rotation.y = lerp_angle(faces[i].rotation.y, yaw - model.rotation.y, k) if mine or not on else faces[i].rotation.y + delta * 5.0 * (1 if i % 2 else -1); faces[i].position = faces[i].position.lerp(Vector3(0, 2.0 - i * 2.0, 0) + (Vector3(-sin(yaw), 0, -cos(yaw)) * .5 if mine and on else Vector3.ZERO), k); faces[i].scale = Vector3.ONE * (1.0 + (_open * .15 if mine else 0.0)); jaws[i].position.y = lerpf(jaws[i].position.y, -.35 - (.55 if mine and on else 0.0), k)
