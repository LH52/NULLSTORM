extends Foe
## A rubber ball with a grin. It can not hurt you: all it does is bump you away. Watch the edges.
var roll: Node3D
var _cool := 1.0
var _squash := 0.0
func _init() -> void: title = "BUMPER"; max_hp = 55.0; radius = 1.25; height = 1.25; speed = 12.0; touch_damage = 0.0; credits = 3; color = Color(1.0, 0.85, 0.1); second = Color(1.0, 0.3, 0.8); poise = 2.0
func build() -> void:
	roll = pivot(model, Vector3(0, 1.25, 0))
	part(roll, Kit.made("bumper_ball", func(k: Kit):
		k.paint(0, .6); k.ball(Vector3.ZERO, 1.05, 8, 12); k.paint(.3, .4, 1, .5)
		for i in 3: k.arc(1.1, .09, .09, 0, TAU, 20, Transform3D(Basis(Vector3(0, 0, 1), i * PI / 3), Vector3.ZERO))
		k.paint(.15, .8); for a in 2: for i in 4: k.ball(Basis(Vector3.UP, i * PI / 2 + a * PI / 4) * Vector3(0, .75 if a else -.75, -.8), .2, 4, 6)))
	halo(roll, Vector3.ZERO, 1.3)
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			walk(flat(d).normalized() * speed * (1.0 if l > 4.0 else 0.3), delta, 25.0)
			if _cool <= 0.0 and l < 14.0 and is_on_floor() and can_attack(0.5): go("wind"); Audio.play("enemy_charge", center(), 0.8)
		"wind":                                       # shakes and glows: get out of the way
			steer(flat(d).normalized() * -2.0, delta, 60.0); moving = Vector3.ZERO; heat(minf(1.0, st / 0.6))
			if st > 0.6: go("ram"); heat(1.0); parry_open = true; velocity = (flat(d) + flat(pv) * 0.3).normalized() * 30.0 * Game.pace.enemy + Game.up * clampf(4.0 + d.dot(Game.up) * 1.5, 4.0, 16.0); Audio.play("enemy_leap", center(), 0.8)
		"ram":
			moving = velocity
			if P and pc.distance_to(center()) < radius + 1.2 and P.can_be_hit(): _bump(d)
			elif st > 0.9 or is_on_wall(): go("rest"); heat(0.0)
		"rest":
			walk(-flat(d).normalized() * 3.0, delta)
			if st > 0.8: _cool = randf_range(1.5, 2.6); go("move")
func _bump(d: Vector3) -> void:
	var w := flat(velocity) * 0.5 + flat(d); w = w.normalized() if w.length() > 0.1 else -P.flat_forward()
	P.launch(w * 24.0 + Game.up * 10.0); P.invuln = maxf(P.invuln, 0.3); velocity = -w * 9.0 + Game.up * 7.0; _squash = 1.0; go("rest"); heat(0.0)
	FX.ring(pc, color, 5.0, 0.3, w); FX.shake(0.3); Audio.play("shield_hit", center(), 0.6)
func pose(delta: float) -> void:
	var v := flat(velocity); var s := v.length(); _squash = maxf(0.0, _squash - delta * 3.0)
	if s > 0.3 and state != "wind": roll.global_rotate(Game.up.cross(v / s).normalized(), s / 1.25 * delta)
	var k := sin(_squash * 14.0) * _squash * 0.3; var shake := sin(age * 70.0) * 0.07 if state == "wind" else 0.0
	model.scale = Vector3.ONE * full_scale * Vector3(1.0 + k, 1.0 - k, 1.0 + k) if active else model.scale; roll.position.x = shake
