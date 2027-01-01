extends Foe
## Flying strafer: darts sideways in jerks, opens its crescents, throws three orbs.
var ring: Node3D
var blades: Array[Node3D] = []
var eye: Node3D
var _cool := 1.0
var _dart := 0.0
var _open := 0.0
var _high := 5.0
func _init() -> void: title = "WISP"; max_hp = 22.0; radius = 0.8; flying = true; speed = 15.0; touch_damage = 0.0; credits = 2; color = Color(0.1, 0.95, 1.0); second = Color(0.5, 0.4, 1.0); poise = .25
func build() -> void:
	_high = randf_range(3.0, 9.0); eye = pivot(model)
	part(eye, Kit.made("wisp_eye", func(k: Kit):
		k.loft([[Vector3(0, 0, .55), 0, 0], [Vector3(0, 0, .2), .34, .34], [Vector3(0, 0, -.18), .36, .36], [Vector3(0, 0, -.3), .22, .22]], 8, .5)
		k.paint(1, 0); k.loft([[Vector3(0, 0, -.29), .2, .2], [Vector3(0, 0, -.4), .1, .1]], 8, .5)
		k.paint(0, 1); k.mirror = true; k.blade([Vector3(.2, .25, .1), Vector3(.45, .5, .45), Vector3(.4, .55, 1.0)], .09, .3)))
	halo(eye, Vector3(0, 0, -.3), 2.0); ring = pivot(model)
	for i in 3:
		var a := pivot(ring); a.rotation.z = i * TAU / 3; var b := pivot(a, Vector3(.55, 0, 0)); blades.append(b)
		part(b, Kit.made("wisp_blade", func(k: Kit):
			k.paint(0, 1.5); k.arc(.75, .16, .03, -.95, .95, 9, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-.45, 0, 0)), true)
			k.paint(1, 0, 1, 1); k.arc(.72, .05, .04, -.6, .6, 7, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-.45, 0, 0)), true)))
	for i in 2: var c := Cord.make(self, Vector3(.12 - .24 * i, 0, .45), Vector3(.25 - .5 * i, -.1, 1), 2.6, .07, 1.0, 0.0); c.wave = .35; c.stiff = 12.0
func ai(delta: float) -> void:
	_cool -= delta; _dart -= delta; var d := to_player(); var l := d.length()
	if _dart <= 0.0: _dart = randf_range(.5, 1.2); _side = -_side if randf() < .6 else _side; _high = clampf(_high + randf_range(-3, 3), 2.5, 9.0)
	match state:
		"move":
			fly(orbit(14.0, _high, .9 if _dart > .2 else .15), speed * (1.3 if _dart > .3 else .5), delta, 60.0); look(d, delta, 9.0)
			if _cool <= 0.0 and l < 50.0 and can_attack(.8): go("open"); Audio.play("enemy_charge", center(), 1.6)
		"open":
			fly(center(), 2.0, delta, 40.0); look(d, delta, 14.0); heat(minf(1.0, st / .45))
			if st > .48:
				for s in fan((lead(22.0, .5) - center()).normalized(), 3, .13, 22.0, 8.0, center() + d.normalized() * .6): s.size = 1.5
				Audio.play("enemy_shoot", center(), 1.3); FX.muzzle(center(), color, d.normalized()); velocity -= d.normalized() * 9.0; _cool = randf_range(1.5, 2.6); go("move")
func pose(delta: float) -> void:
	_open = lerpf(_open, lights, 1.0 - exp(-delta * 14.0)); ring.rotation.z += delta * (3.0 + _open * 20.0)
	for b in blades: b.position.x = .5 + _open * .45; b.rotation.y = .5 - _open * 1.1
	var side := velocity.dot(model.global_basis.x.normalized()); eye.rotation.z = lerp_angle(eye.rotation.z, -side * .05, 1.0 - exp(-delta * 8.0)); eye.position.y = sin(age * 3.0) * .08
