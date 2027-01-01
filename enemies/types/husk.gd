extends Foe
## Ground runner. Crouches with glowing scythes, then lunges. The lunge can be parried.
var arms: Array[Node3D] = []
var head: Node3D
var torso: Node3D
var _cool := 0.6
var _lean := 0.0
func _init() -> void: title = "HUSK"; max_hp = 34.0; radius = 0.85; height = 1.25; speed = 15.0; touch_damage = 0.0; credits = 2; color = Color(1.0, 0.13, 0.42); second = Color(1.0, 0.75, 0.3)
func build() -> void:
	torso = pivot(model, Vector3(0, 1.35, 0.1))
	part(torso, Kit.made("husk_body", func(k: Kit):
		k.rails = 0b001001; k.loft([[Vector3(0, .0, .75), .06, .05], [Vector3(0, .1, .45), .26, .2], [Vector3(0, .3, .0), .40, .30], [Vector3(0, .42, -.38), .50, .34], [Vector3(0, .36, -.62), .28, .24]], 6, 0.5)
		k.paint(1.0, 0.0); k.loft([[Vector3(0, -.02, .1), .0, .0], [Vector3(0, .08, -.1), .2, .12], [Vector3(0, .14, -.4), .24, .1], [Vector3(0, .2, -.66), 0, 0]], 6)
		k.paint(0.0, 1.0); k.mirror = true                   # rib plates and shoulders
		for i in 3: k.blade([Vector3(.30, .45 - i * .02, -.3 + i * .25), Vector3(.52, .2, -.34 + i * .24), Vector3(.34, -.12, -.42 + i * .22)], .1, .5, Vector3.BACK, .9)
		k.loft([[Vector3(.3, .55, -.5), .0, .0], [Vector3(.5, .62, -.42), .2, .16], [Vector3(.72, .55, -.25), .16, .1], [Vector3(.95, .62, .15), 0, 0]], 5)
		k.mirror = false; k.paint(.55, 1.0)                  # mane of light
		for i in 6: k.blade([Vector3(0, .62 - i * .07, -.5 + i * .2), Vector3(0, .98 - i * .07, -.3 + i * .24), Vector3(0, 1.12 - i * .1, .12 + i * .28)], .11, .25, Vector3.RIGHT, .9)))
	head = pivot(torso, Vector3(0, .34, -.62))
	part(head, Kit.made("husk_head", func(k: Kit):
		k.loft([[Vector3(0, .06, .15), .16, .14], [Vector3(0, .1, -.1), .25, .17], [Vector3(0, .0, -.42), .17, .1], [Vector3(0, -.1, -.72), .03, .02]], 6, 0.5)
		k.mirror = true; k.blade([Vector3(.14, .14, -.05), Vector3(.34, .34, .15), Vector3(.3, .62, .55)], .08, .4); k.blade([Vector3(.14, -.08, -.1), Vector3(.2, -.22, -.4), Vector3(.05, -.2, -.75)], .05, .5)
		k.paint(1.0, 0.0, 1.0, .0); k.quad(Vector3(.02, .035, -.56), Vector3(.235, .13, -.2), Vector3(.25, .07, -.17), Vector3(.03, -.01, -.56), Vector3(0, 0, 0), false, false, false, false)))
	halo(head, Vector3(0, .04, -.5), 1.5)
	for s in [-1.0, 1.0]:
		var a := pivot(torso, Vector3(.55 * s, .46, -.4)); arms.append(a)
		part(a, Kit.made("husk_arm%d" % s, func(k: Kit):
			k.rails = 2; k.loft([[Vector3.ZERO, .09, .09], [Vector3(.1 * s, .12, -.2), .13, .13], [Vector3(.16 * s, .2, -.5), .07, .07]], 5)
			k.paint(1, 0); k.ball(Vector3(.16 * s, .2, -.52), .09, 4, 6)
			k.paint(0, 1.6); k.blade([Vector3(.16 * s, .24, -.45), Vector3(.18 * s, .1, -.95), Vector3(.1 * s, -.38, -1.35), Vector3(-.05 * s, -1.0, -1.42)], .2, .16, Vector3.RIGHT, .7)
			k.paint(1.0, 0.0, 1.0, .5); k.blade([Vector3(.16 * s, .15, -.55), Vector3(.18 * s, -.02, -.95), Vector3(.1 * s, -.45, -1.25), Vector3(-.05 * s, -.98, -1.40)], .07, .5, Vector3.RIGHT, .5)))
		var l := Leg.make(self, Vector3(.26 * s, 1.35, .2), Vector3(.42 * s, 0, -.05), .85, 1.05, .19, 1, Vector3(.35 * s, .35, 1)); l.group = 0 if s < 0.0 else 1; l.stride = .8; l.lift = .55; l.time = .1
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			# packs circle a little so that they come from several sides
			var side := flat(d).cross(Game.up).normalized() * _side * (0.55 if l > 9.0 else 0.15)
			walk((flat(d).normalized() + side).normalized() * speed * (1.0 if l > 3.0 else 0.2), delta); look(velocity if l > 12.0 else d, delta)
			if _cool <= 0.0 and l < 12.5 and is_on_floor() and can_attack(): go("crouch"); Audio.play("enemy_charge", center(), 1.3)
		"crouch":
			steer(Vector3.ZERO, delta, 60.0); moving = Vector3.ZERO; look(d, delta, 14.0); heat(minf(1.0, st / 0.42))
			if st > 0.42:
				go("lunge"); heat(1.0); parry_open = true; var t := clampf(l / 27.0, 0.18, 0.45)
				velocity = (pc + pv * t * 0.8 - center()).limit_length(15.0) / t + Game.up * Game.GRAVITY * t * 0.5; Audio.play("enemy_leap", center())
		"lunge":
			moving = velocity; look(velocity, delta, 20.0)
			if strike(12.0, 2.3): parry_open = false; P.impulse(flat(velocity).normalized() * 6.0); st = 0.5
			if st > 0.5 or (st > 0.15 and is_on_floor()): go("rest"); heat(0.0)
		"rest":
			walk(-flat(d).normalized() * 3.0, delta); look(d, delta, 4.0)
			if st > 0.55: _cool = randf_range(0.8, 1.7); go("move")
func pose(delta: float) -> void:
	var k := 1.0 - exp(-delta * 16.0); var run := clampf(flat(velocity).length() / 13.0, 0.0, 1.0); var open := 0.0; var low := 0.0
	match state:
		"crouch": open = -1.15; low = -.35
		"lunge": open = .9 if st > .12 else -1.2; low = .1
	if stun > 0.0: open = .8; low = -.3
	_lean = lerpf(_lean, -.25 * run + (-.3 if state == "lunge" else .12 if state == "crouch" else 0.0), k); torso.rotation.x = _lean
	torso.position.y = lerpf(torso.position.y, 1.35 + low + sin(age * 19.0) * .06 * run, k); head.rotation.x = -_lean * .8 + sin(age * 2.0) * .06
	head.rotation.y = sin(age * 1.7 + _slot) * .25 * (1.0 - run)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; var a := arms[i]
		a.rotation = a.rotation.lerp(Vector3(-open + sin(age * 10.0 + i * PI) * .35 * run + sin(age * 2.0 + i) * .06, -s * (.25 if open < 0.0 else -.1), s * (.5 if open < 0.0 else 0.0)), 1.0 - exp(-delta * 24.0))
