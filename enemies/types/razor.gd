extends Foe
## A living blade. Marks a line, cuts along it, three times. Parry a cut and it breaks.
var wingl: Node3D
var wingr: Node3D
var body: Node3D
var _tell: MeshInstance3D
var _cool := 1.2
var _n := 0
var _dir := Vector3.FORWARD
var _len := 30.0
var _roll := 0.0
func _init() -> void: title = "RAZOR"; max_hp = 70.0; radius = 1.05; flying = true; speed = 20.0; touch_damage = 0.0; credits = 7; color = Color(1.0, 1.0, 1.0); second = Color(.5, .2, 1); poise = .4
func build() -> void:
	body = pivot(model); part(body, Kit.made("razor_body", func(k: Kit):
		k.rails = 0b001001; k.loft([[Vector3(0, 0, -2.1), 0, 0], [Vector3(0, .05, -.8), .22, .17], [Vector3(0, .1, 0), .4, .26], [Vector3(0, .05, .8), .22, .16], [Vector3(0, 0, 1.3), .08, .07]], 6, .5)
		k.paint(1, 0, 1, 1); k.gem(Vector3(0, .2, -.45), Vector3(.1, .35, .1), 4, Vector3.BACK); k.paint(0, 1.5); k.blade([Vector3(0, .2, .1), Vector3(0, .7, .8), Vector3(0, .8, 1.7)], .25, .15, Vector3.RIGHT)))
	halo(body, Vector3(0, .2, -.7), 1.8, second)
	for s in [-1.0, 1.0]:
		var w := pivot(body, Vector3(.25 * s, .08, 0)); part(w, Kit.made("razor_wing%d" % s, func(k: Kit):
			k.paint(0, 1.6); k.blade([Vector3(0, 0, .1), Vector3(1.1 * s, .05, -.3), Vector3(2.3 * s, .0, .2), Vector3(3.0 * s, -.1, 1.4)], .5, .07, Vector3.UP, .8); k.blade([Vector3(.1 * s, 0, .5), Vector3(.8 * s, .0, .8), Vector3(1.3 * s, -.05, 1.9)], .28, .1)
			k.paint(1, 0, 1, 1); k.blade([Vector3(.2 * s, .05, .05), Vector3(1.1 * s, .09, -.3), Vector3(2.2 * s, .03, .15), Vector3(2.8 * s, -.06, 1.1)], .06, .7)))
		if s < 0: wingl = w
		else: wingr = w
	for i in 2: var c := Cord.make(self, Vector3(.1 - .2 * i, 0, 1.2), Vector3(.1 - .2 * i, 0, 1), 3.0, .05, 1.0, 0.0); c.stiff = 16.0; c.wave = .2
	_tell = beam(Color(1, .3, .5), .4)
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			fly(orbit(20.0, 5.0 + sin(age + _slot) * 3.0, .9), speed, delta, 45.0); look(velocity if velocity.length() > 4.0 else d, delta, 8.0)
			if _cool <= 0.0 and l < 45.0 and can_attack(1.5): _n = 0; go("mark"); Audio.play("enemy_charge", center(), 1.9)
		"mark":
			var t := .55 if _n == 0 else .36; fly(center(), 1.0, delta, 120.0); heat(minf(1.0, st / t))
			if st < t * .75: _dir = (pc + pv * .22 - center()).normalized(); _len = minf(l + 14.0, 60.0)
			look(_dir, delta, 20.0); aim_beam(_tell, center(), center() + _dir * _len, .04 + .1 * st / t, .6 + st * 2.0)
			if st > t: _tell.visible = false; go("cut"); parry_open = true; heat(1.0); _n += 1; Audio.play("enemy_leap", center(), 1.7)
		"cut":
			velocity = _dir * 78.0; look(_dir, delta, 30.0); if tick % 2 == 0: Debris.ghost(self, .22)
			if strike(15.0, 2.3): parry_open = false
			if st > _len / 78.0 or is_on_wall() or is_on_floor():
				velocity *= .1; go("move")
				if _n < 3 and P and not P.dead: go("mark"); _tokens[self] = [1.5, false]
				else: _cool = randf_range(2.2, 3.2); stun = .9          # tired: its weak moment
func parried(p) -> void: max_hp *= 1.0; super(p); if not dead: Combat.damage(self, Hit.make(max_hp, "parry", center(), (center() - p.center()).normalized()))
func on_stagger() -> void: _tell.visible = false; _cool = 1.0
func pose(delta: float) -> void:
	_roll = lerpf(_roll, 1.0 if state == "cut" else 0.0, 1.0 - exp(-delta * 10.0)); var flap := sin(age * 7.0) * .3 * (1.0 - _roll) * (1.0 if stun <= 0.0 else .3) - (.5 if stun > 0.0 else 0.0); wingl.rotation = Vector3(0, .7 * _roll, -flap); wingr.rotation = Vector3(0, -.7 * _roll, flap)
	if state == "cut": body.rotation.z += delta * 32.0
	else: body.rotation.z = lerp_angle(body.rotation.z, clampf(-velocity.dot(model.global_basis.x.normalized()) * .05, -1.0, 1.0), 1.0 - exp(-delta * 8.0))
