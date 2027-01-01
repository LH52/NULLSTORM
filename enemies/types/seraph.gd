extends Foe
## Flying sniper: folds its six wings, draws a line of light to you, locks (white), fires. Break the line or dash at the lock.
var wings: Array[Node3D] = []
var ring: Node3D
var body: Node3D
var _line: MeshInstance3D
var _cool := 2.0
var _aim_at := Vector3.ZERO
var _fold := 0.0
var _shotp := 0.0
var _to := Vector3.ZERO
func _init() -> void: title = "SERAPH"; max_hp = 52.0; radius = 1.1; flying = true; speed = 11.0; touch_damage = 0.0; credits = 5; color = Color(1.0, 0.85, 0.25); second = Color(1, 1, 1); poise = .3
func build() -> void:
	body = pivot(model)
	part(body, Kit.made("seraph_body", func(k: Kit):
		k.rails = 0b001001; k.loft([[Vector3(0, 1.0, .05), 0, 0], [Vector3(0, .55, 0), .2, .2], [Vector3(0, .1, 0), .42, .34], [Vector3(0, -.4, .02), .24, .22], [Vector3(0, -1.9, .25), .0, .0]], 6, .5, Vector3.BACK)
		k.paint(1, 0); k.gem(Vector3(0, .1, -.3), Vector3(.13, .36, .16), 4); k.paint(0, 1.5); k.arc(.3, .04, .05, 0, TAU, 4, Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(.8, 1.7, 1)), Vector3(0, .1, -.32)))))
	halo(body, Vector3(0, .1, -.45), 2.6); ring = pivot(model, Vector3(0, .35, .5))
	part(ring, Kit.made("seraph_ring", func(k: Kit):
		k.paint(1, 0); k.arc(1.25, .025, .04, 0, TAU, 36, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)); k.paint(0, 1.4)
		for i in 12: var b := Basis(Vector3.BACK, i * TAU / 12); k.blade([b * Vector3(1.32, 0, 0), b * Vector3(1.55 if i % 3 else 1.75, 0, 0), b * Vector3(1.7 if i % 3 else 2.2, 0, 0)], .06, .4, Vector3.BACK)))
	for i in 6:
		var s := -1.0 if i < 3 else 1.0; var j := i % 3; var w := pivot(model, Vector3(.25 * s, .45 - j * .32, .25)); wings.append(w)
		part(w, Kit.made("seraph_wing%d%d" % [j, int(s)], func(k: Kit):
			var l: float = [3.0, 2.5, 1.8][j]
			for q in 5: var f := 1.0 - q * .17; k.paint(0.0, 1.3); k.blade([Vector3(.05 * s, -q * .1, q * .06), Vector3(l * .4 * f * s, .25 * f - q * .2, .1 + q * .06), Vector3(l * f * s, -.1 - q * .32, .35 + q * .05)], .17, .15, Vector3.BACK, .4)
			k.paint(1, 0); k.blade([Vector3(.1 * s, .03, -.03), Vector3(l * .4 * s, .28, .07), Vector3(l * .8 * s, .1, .25)], .04, .6, Vector3.BACK)))
	_line = beam(Color(1, .25, .2)); _to = Vector3.ZERO
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			fly(orbit(34.0, 15.0, .35), speed * (1.6 if l < 14.0 else 1.0), delta, 22.0); look(d, delta, 5.0)
			if _cool <= 0.0 and l < 95.0 and can_attack(1.5): go("aim"); _aim_at = pc + pv * .6 + Game.up * 2.0; Audio.play("laser_sight", center())
		"aim":
			fly(center(), 1.0, delta, 30.0); look(_aim_at - center(), delta, 14.0); heat(st / 1.5)
			_aim_at = _aim_at.lerp(pc + pv * .06, 1.0 - exp(-delta * (2.0 + st * 4.0)))
			if st > .4 and not sees() and st < 1.0: _cool = .7; _line.visible = false; go("move"); return
			if st > 1.3: go("lock"); heat(1.0); Audio.play("laser_sight", center(), 1.8); FX.ring(_eye(), Color.WHITE, 1.6, .2, d.normalized())
		"lock":
			fly(center(), 1.0, delta, 30.0)
			if st > .3: _fire()
		"after":
			fly(center(), 1.0, delta, 30.0)
			if st > .45: _line.visible = false; _cool = randf_range(2.6, 4.0); go("move")
func _eye() -> Vector3: return body.to_global(Vector3(0, .1, -.5))
func _process(delta: float) -> void:
	super(delta)
	if state == "aim" or state == "lock":
		var a := _eye(); var dir := (_aim_at - a).normalized(); var r := cast(a, a + dir * 140.0) if Engine.get_process_frames() % 2 == 0 else {}
		if Engine.get_process_frames() % 2 == 0: _to = r.position if r else a + dir * 140.0
		aim_beam(_line, a, _to if _to != Vector3.ZERO else a + dir * 50.0, .1 if state == "lock" else .025 + st * .02, 2.5 if state == "lock" else .5 + st * .6)
	elif state == "after": aim_beam(_line, _eye(), _to, maxf(.001, .5 * (1.0 - st * 2.4)), 2.5)
func _fire() -> void:
	var a := _eye(); var dir := (_aim_at - a).normalized(); var r := cast(a, a + dir * 140.0); _to = r.position if r else a + dir * 140.0; go("after"); heat(.4); _shotp = 1.0
	if P and Geometry3D.get_closest_point_to_segment(pc, a, _to).distance_to(pc) < 1.15: harm(22.0)
	FX.beam(a, _to, color, .35, .35); FX.explosion(_to, color, 1.6); FX.shake(.25, _to); Audio.play("enemy_shoot", a, .5, 4.0); velocity -= dir * 14.0
func on_stagger() -> void: _line.visible = false; _cool = 1.5
func pose(delta: float) -> void:
	_shotp = maxf(0.0, _shotp - delta * 2.0); var k := 1.0 - exp(-delta * 7.0); _fold = lerpf(_fold, 1.0 if state in ["aim", "lock"] else -.35 if state == "after" else 0.0, k); ring.rotation.z += delta * (.5 + lights * 9.0); ring.scale = Vector3.ONE * (1.0 - lights * .35 + _shotp * .6)
	for i in 6:
		var s := -1.0 if i < 3 else 1.0; var j := i % 3; var flap := sin(age * (3.2 + j * .2) - j * .7) * (.28 - j * .05) * (1.0 - absf(_fold))
		wings[i].rotation = Vector3(0, -s * (.25 + _fold * .9), s * ([.55, .0, -.55][j] + flap - _fold * (.1 if j == 0 else 0.0)))
	body.position.y = sin(age * 1.6) * .12
