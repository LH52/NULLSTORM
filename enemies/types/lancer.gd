extends Foe
## Stilt walker with one absurdly long gun. Keeps its distance, leads its aim, fires bursts of three.
var gun: Node3D
var hull: Node3D
var coil: Node3D
var _cool := 1.2
var _n := 0
var _line: MeshInstance3D
var _kick := 0.0
func _init() -> void: title = "LANCER"; max_hp = 42.0; radius = 0.95; height = 2.1; speed = 8.0; touch_damage = 0.0; credits = 3; color = Color(1.0, 0.55, 0.08); second = Color(1, 0.95, 0.6); climbs = 9.0
func build() -> void:
	hull = pivot(model, Vector3(0, 2.1, 0))
	part(hull, Kit.made("lancer_hull", func(k: Kit):
		k.rails = 0b001001; k.loft([[Vector3(0, -.5, 0), .1, .1], [Vector3(0, -.28, 0), .34, .3], [Vector3(0, .02, 0), .44, .42], [Vector3(0, .2, 0), .24, .24]], 6, 0.0, Vector3.BACK)
		k.paint(1, 0); k.loft([[Vector3(0, .18, 0), .2, .2], [Vector3(0, .27, 0), .2, .2]], 6, 0.0, Vector3.BACK)
		k.paint(0, 1); k.mirror = true; k.loft([[Vector3(.3, .0, .0), .1, .2], [Vector3(.62, .1, .05), .1, .18], [Vector3(.7, -.2, .05), .05, .1]], 5)))
	gun = pivot(hull, Vector3(0, .5, 0))
	part(gun, Kit.made("lancer_gun", func(k: Kit):
		k.rails = 0b0110; k.loft([[Vector3(0, .05, 1.0), .06, .08], [Vector3(0, .05, .75), .18, .24], [Vector3(0, .0, .2), .25, .3], [Vector3(0, 0, -.55), .2, .22], [Vector3(0, 0, -.7), .1, .12]], 6, .5)
		k.mirror = true                                       # two rails with light between them
		k.loft([[Vector3(.11, 0, -.5), .05, .15], [Vector3(.14, 0, -1.2), .045, .17], [Vector3(.1, 0, -2.3), .03, .1], [Vector3(.05, 0, -2.75), .0, .0]], 4, .5)
		k.blade([Vector3(.16, .2, .5), Vector3(.5, .5, .9), Vector3(.55, .6, 1.5)], .15, .2); k.mirror = false
		k.paint(1, 0); k.loft([[Vector3(0, 0, -.6), .035, .05], [Vector3(0, 0, -2.2), .02, .02]], 4, .5)
		k.paint(1, 0, 1, .6); k.gem(Vector3(0, .27, -.28), Vector3(.1, .16, .2), 4, Vector3.FORWARD)))
	coil = pivot(gun, Vector3(0, 0, -1.1))
	part(coil, Kit.made("lancer_coil", func(k: Kit):
		for i in 3: k.arc(.3, .03, .05, i * TAU / 3, i * TAU / 3 + 1.6, 7, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO))))
	halo(gun, Vector3(0, .27, -.45), 1.6)
	for i in 3:
		var a := i * TAU / 3 + PI / 2; var o := Vector3(cos(a), 0, sin(a))
		var l := Leg.make(self, Vector3(0, 1.9, 0) + o * .3, o * 1.25, 1.35, 2.0, .15, 1, o + Vector3.UP * .8); l.group = i % 2; l.stride = .9; l.lift = .8; l.time = .17
	_line = beam(color, .5)
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length(); var f := flat(d).normalized()
	match state:
		"move":
			look(d, delta, 6.0); var want := f if l > 34.0 or not sees() else -f if l < 15.0 else f.cross(Game.up) * _side * .6
			walk(want * speed * (1.3 if l < 15.0 else 1.0), delta)
			if _cool <= 0.0 and l < 70.0 and can_attack(): go("aim"); _n = 0; Audio.play("enemy_charge", center(), .9)
		"aim":
			walk(Vector3.ZERO, delta); look(d, delta, 10.0); heat(minf(1.0, st / .6))
			var m := _muzzle(); aim_beam(_line, m, m - gun.global_basis.z.normalized() * minf(l, 40.0), .02 + .03 * st, .5 + st)
			if st > .62: go("fire")
		"fire":
			walk(Vector3.ZERO, delta); look(d, delta, 10.0)
			if _n < 3 and st > _n * .16:
				_n += 1; _kick = 1.0; var sp := 36.0; var s := shoot_at(lead(sp, .55 + .2 * _n), sp, 9.0, _muzzle()); s.look = "bolt"; s.size = 1.5
				FX.muzzle(_muzzle(), color, -gun.global_basis.z); Audio.play("enemy_shoot", _muzzle(), .9 + _n * .08)
			if st > .7: _line.visible = false; _cool = randf_range(1.6, 2.8); _side = -_side if randf() < .4 else _side; go("move")
func on_stagger() -> void: _line.visible = false; _cool = 1.0
func _muzzle() -> Vector3: return gun.to_global(Vector3(0, 0, -2.6))
func pose(delta: float) -> void:
	_kick = maxf(0.0, _kick - delta * 6.0); var want := 0.0
	if active and P: var d := to_player(); want = atan2(d.dot(Game.up), flat(d).length())
	if stun > 0.0: want = -.7
	gun.rotation.x = lerp_angle(gun.rotation.x, want + _kick * .12, 1.0 - exp(-delta * 10.0)); gun.position.z = _kick * .35
	coil.rotation.z += delta * (1.5 + lights * 22.0); coil.scale = Vector3.ONE * (1.0 + lights * .45); coil.position.z = -1.1 - lights * .5
	hull.position.y = 2.1 + sin(age * 2.2) * .07 - lights * .25; hull.rotation.z = sin(age * 1.3) * .05
