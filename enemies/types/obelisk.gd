extends Foe
## Floating monolith. Opens its armor and floods the room with patterns. Only the open core takes full damage.
var slabs: Array[Node3D] = []
var rings: Array[Node3D] = []
var core: Node3D
var _cool := 1.5
var _open := 0.0
var _kind := 0
var _next := 0.0
var _a := 0.0
var _k := 0
var _spot := Vector3.ZERO
func _init() -> void: title = "OBELISK"; max_hp = 210.0; radius = 1.5; flying = true; speed = 7.0; touch_damage = 0.0; credits = 11; color = Color(1.0, 0.1, 0.75); second = Color(.3, .9, 1); knock_resist = .95; poise = 9.0; spawn_time = 1.0
func build() -> void:
	_kind = randi() % 3; core = pivot(model)
	part(core, Kit.made("obelisk_core", func(k: Kit):
		k.paint(1, 0); k.gem(Vector3.ZERO, Vector3(.5, 1.3, .5), 4); k.paint(0, 1); k.loft([[Vector3(0, 3.1, 0), 0, 0], [Vector3(0, 2.0, 0), .34, .34], [Vector3(0, 1.35, 0), .22, .22]], 4, .5, Vector3.BACK); k.loft([[Vector3(0, -3.6, 0), 0, 0], [Vector3(0, -2.0, 0), .34, .34], [Vector3(0, -1.35, 0), .22, .22]], 4, .5, Vector3.BACK)))
	halo(core, Vector3.ZERO, 4.2)
	for i in 4:
		var a := pivot(model); a.rotation.y = i * PI / 2; var b := pivot(a); slabs.append(b)
		part(b, Kit.made("obelisk_slab", func(k: Kit):
			k.paint(0, 1.2); k.plate([Vector2(-.5, 2.3), Vector2(0, 2.9), Vector2(.5, 2.3), Vector2(.85, -.2), Vector2(.5, -2.5), Vector2(0, -3.1), Vector2(-.5, -2.5), Vector2(-.85, -.2)], .3, .22, Transform3D(Basis(), Vector3(0, 0, -.72)))
			k.paint(1, 0)                         # runes
			for j in 5: var y := 1.7 - j * .8; var w: float = [.16, .3, .12, .26, .18][j]; k.loft([[Vector3(-w, y, -.9), .035, .05], [Vector3(w, y - (.18 if j % 2 else 0.0), -.9), .035, .05]], 4); k.loft([[Vector3(w * .5, y + .05, -.9), .03, .04], [Vector3(w * .2, y - .38, -.9), .03, .04]], 4)))
	for i in 3:
		var r := pivot(model, Vector3(0, [1.7, 0.0, -1.8][i], 0)); rings.append(r); part(r, Kit.made("obelisk_ring%d" % i, func(k: Kit):
			var q: float = [1.7, 2.3, 1.5][i]; k.paint(0, 1.4); for j in 3: k.arc(q, .09, .13, j * TAU / 3, j * TAU / 3 + 1.6, 9)
			k.paint(1, 0); for j in 3: k.gem(Vector3(cos(j * TAU / 3 + 1.85), 0, sin(j * TAU / 3 + 1.85)) * q, Vector3(.1, .2, .1), 4)))
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			if _spot == Vector3.ZERO or center().distance_to(_spot) < 3.0: _spot = orbit(24.0, randf_range(3.0, 8.0), randf_range(.5, 1.4))
			fly(_spot, speed, delta, 10.0); guard = minf(guard, .45) if guard >= .45 else guard
			if _cool <= 0.0 and l < 70.0 and can_attack(3.0): go("open"); Audio.play("enemy_charge", center(), .45)
		"open":
			fly(center(), 1.0, delta); heat(minf(1.0, st / .9)); if guard > .44: guard = 1.0
			if st > .95: go("fire"); _next = 0.0; _k = 0; _a = randf() * TAU; _kind = (_kind + 1) % 3
		"fire":
			fly(center(), 1.0, delta); heat(.6); _next -= delta; var b := flat(d).normalized(); var slope := clampf(d.dot(Game.up) / maxf(flat(d).length(), 4.0), -1.2, 1.2); var c := center()
			while _next <= 0.0:
				_k += 1
				match _kind:
					0:                                # three turning arms
						_next += .085; _a += .17
						for i in 3: _one(c, b, _a + i * TAU / 3, slope, 17.0, color if i else second)
					1:                                # full rings with a gap that wanders
						_next += .62; _a += .35; var n := 26
						for i in n: if absf(angle_difference(i * TAU / n, sin(_k * .9) * .7)) > .28: _one(c, b, i * TAU / n, slope, 15.0, color)
					2:                                # a fan that sweeps over you and back, and a fast spear to the middle
						_next += .11; var w := sin(_k * .23) * .9
						for i in 2: _one(c, b, w + (i - .5) * .55, slope, 24.0, color)
						if _k % 9 == 0: var s := red(shoot_at(lead(34.0, .6), 34.0, 12.0)); s.size = 1.6
				if _k % 4 == 0: Audio.play("enemy_shoot", c, 1.2, -8.0)
			if st > 4.2: _cool = randf_range(1.8, 2.8); _spot = Vector3.ZERO; go("move"); guard = .45 if guard >= 1.0 else guard
func _one(c: Vector3, b: Vector3, a: float, slope: float, sp: float, col: Color) -> void:
	var dir := b.rotated(Game.up, a); var s := shoot_at(c + dir + Game.up * slope * cos(a), sp, 8.0, c + dir * .9); s.color = col; s.size = 1.35; s.life = 4.5; s.trail = false
func pose(delta: float) -> void:
	_open = lerpf(_open, 1.0 if state in ["open", "fire"] else 0.0, 1.0 - exp(-delta * 6.0)); model.rotation.y += delta * (.35 + _open * .9)
	for s in slabs: s.position.z = -_open * 1.15; s.rotation.x = -_open * .16
	for i in 3: rings[i].rotation.y += delta * (1.0 + _open * 5.0) * (1 if i % 2 else -1); rings[i].rotation.x = sin(age * .9 + i) * .14 * (1.0 + _open); rings[i].scale = Vector3.ONE * (1.0 + _open * .3)
	core.position.y = sin(age * 1.4) * .15; core.scale = Vector3.ONE * (1.0 + _open * .25 + (sin(age * 30.0) * .04 if _open > .5 else 0.0))
