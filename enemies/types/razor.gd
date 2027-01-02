extends Foe
## MANTIS: a big green flying mantis with two scythes. Draws a line to you, lifts the scythes, cuts along the line, three times. Punch one cut back and it is done. Tired afterwards.
const SHELL := Color("4f8a2c"); const DARK := Color("2a4434"); const STEEL := Color("e6ecf5")
var body: Node3D
var head: Node3D
var arms: Array[Node3D] = []
var wings: Array[Node3D] = []
var _tell: MeshInstance3D
var _cool := 1.2
var _n := 0
var _dir := Vector3.FORWARD
var _len := 30.0
var _lift := 0.0
func _init() -> void: title = "MANTIS"; max_hp = 80.0; radius = 1.3; flying = true; speed = 15.0; touch_damage = 0.0; credits = 7; color = Color(.6, 1, .25); second = Color(1, .2, .3); poise = .4
func build() -> void:
	body = pivot(model)
	part(body, Kit.painted("mantis_body", func(k: Kit):
		k.ink(SHELL, true); k.loft([[Vector3(0, .95, -.5), 0, 0], [Vector3(0, .85, -.45), .15, .15], [Vector3(0, .3, -.25), .25, .24], [Vector3(0, -.1, .05), .3, .28], [Vector3(0, -.3, .35), .18, .18]], 11, 0, Vector3.BACK); k.ink(SHELL.darkened(.15), true); k.loft([[Vector3(0, -.25, .25), .1, .1], [Vector3(0, -.35, .6), .42, .36], [Vector3(0, -.5, 1.2), .46, .4], [Vector3(0, -.75, 1.9), .25, .22], [Vector3(0, -.9, 2.25), 0, 0]], 12)
		k.neon(); for i in 4: k.box(Vector3(0, -.08 - i * .1, .66 + i * .33), Vector3(.5 - i * .07, .05, .09), .2)
		k.ink(SHELL.darkened(.2), false, true); k.loft([[Vector3(0, .98, -.42), .12, .1], [Vector3(0, .7, -.5), .3, .2], [Vector3(0, .3, -.38), .24, .16]], 6, .5, Vector3.BACK); k.core(Vector3(0, .58, -.68), .08)
		k.mirror = true; k.ink(DARK, true); for i in 2: var z := .05 + i * .35; k.tube_(Vector3(.2, -.2, z), Vector3(.85, .1 - i * .1, z + .3), .07, .05); k.tube_(Vector3(.85, .1 - i * .1, z + .3), Vector3(1.05, -1.1, z + .7), .05, .03)))
	head = pivot(body, Vector3(0, 1.0, -.55)); part(head, Kit.painted("mantis_head", func(k: Kit):
		k.ink(SHELL, false, true); k.loft([[Vector3(0, .34, .1), .06, .06], [Vector3(0, .22, 0), .34, .18], [Vector3(0, .04, -.05), .24, .17], [Vector3(0, -.2, -.12), .09, .1], [Vector3(0, -.32, -.14), 0, 0]], 8, .5, Vector3.BACK); k.ink(Color(1, .12, .2), false, false, 1.0); k.mirror = true; k.loft([[Vector3(.22, .02, -.18), .02, .02], [Vector3(.32, .14, -.14), .07, .05], [Vector3(.44, .32, .0), .02, .02]], 4, 0, Vector3.BACK)
		k.ink(DARK, false, true); k.blade([Vector3(.1, .28, -.02), Vector3(.28, .7, .0), Vector3(.5, 1.15, .4)], .05, .5, Vector3.BACK); k.blade([Vector3(.07, -.22, -.18), Vector3(.16, -.42, -.26), Vector3(.02, -.6, -.34)], .05, .5, Vector3.BACK, 1.0); k.neon(); k.box(Vector3(0.05, .12, -.235), Vector3(.02, .22, .03), .2, Basis(Vector3.BACK, .25))))
	for s in [-1.0, 1.0]:
		var a := pivot(body, Vector3(.3 * s, .6, -.45)); arms.append(a); part(a, Kit.painted("mantis_arm%d" % s, func(k: Kit):
			k.ink(SHELL, true); k.tube_(Vector3.ZERO, Vector3(.35 * s, .5, -.45), .13, .1, .15); k.ink(DARK, true); k.tube_(Vector3(.35 * s, .5, -.45), Vector3(.3 * s, .55, -1.05), .11, .1); k.ink(STEEL.darkened(.2), false, true); k.blade([Vector3(.3 * s, .7, -.95), Vector3(.32 * s, .4, -1.75), Vector3(.25 * s, -.3, -2.0), Vector3(.16 * s, -1.0, -1.75)], .04, 3.4, Vector3.UP, .8); k.neon(); k.blade([Vector3(.3 * s, .78, -1.0), Vector3(.32 * s, .48, -1.88), Vector3(.25 * s, -.3, -2.14), Vector3(.16 * s, -1.1, -1.85)], .02, 2.6, Vector3.UP, .8); k.ink(Color("c42f45")); for i in 4: k.spike(Vector3(.33 * s, .45 - i * .02, -.55 - i * .13), Vector3(.33 * s, .25, -.58 - i * .13), .04, 4)))
		for j in 2:
			var w := pivot(body, Vector3(.15 * s, .25, .05 + j * .12)); wings.append(w); part(w, Kit.painted("mantis_wing%d%d" % [j, s], func(k: Kit): var l: float = [2.5, 1.9][j]; k.neon(.45 if j else .3); k.blade([Vector3.ZERO, Vector3(l * .45 * s, .3, .5), Vector3(l * s, .2, 1.0 + j * .3)], .55, .03, Vector3(0, 1, -.2), .3); k.ink(DARK); k.blade([Vector3.ZERO, Vector3(l * .45 * s, .33, .3), Vector3(l * .95 * s, .22, .9 + j * .3)], .05, .6)))
	_tell = beam(Color(1, .8, .1), .4)
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			fly(orbit(19.0, 4.0 + sin(age + _slot) * 2.0, .7), speed, delta, 35.0); look(d, delta, 8.0)
			if _cool <= 0.0 and l < 45.0 and can_attack(1.5): _n = 0; wind("mark", PARRY, .7, 1.5)
		"mark":
			fly(center(), 1.0, delta, 120.0)
			if st < due * .75: _dir = (pc + pv * .2 - center()).normalized(); _len = minf(l + 12.0, 60.0)
			look(_dir, delta, 20.0); aim_beam(_tell, center(), center() + _dir * _len, .04 + .1 * st / due, .6 + st * 2.0)
			if st > due: _tell.visible = false; go("cut"); parry_open = true; heat(1.0); _n += 1; Audio.play("blade", center(), .9)
		"cut":
			velocity = _dir * 66.0 * Game.pace.enemy; look(_dir, delta, 30.0); if tick % 2 == 0: Debris.ghost(self, .22)
			if strike(15.0, 2.5): parry_open = false
			if st > _len / 66.0 / Game.pace.enemy or is_on_wall() or is_on_floor():
				velocity *= .1; go("move")
				if _n < 3 and P and not P.dead: wind("mark", PARRY, .48, 1.5 + _n * .2); _tokens[self] = [1.5, false]
				else: _cool = randf_range(2.2, 3.2); stun = 1.1          # tired: its weak moment
func parried(p) -> void: super(p); if not dead: Combat.damage(self, Hit.make(max_hp, "parry", center(), (center() - p.center()).normalized()))
func on_stagger() -> void: _tell.visible = false; _cool = 1.0
func pose(delta: float) -> void:
	var k := 1.0 - exp(-delta * (26.0 if state == "cut" else 11.0)); _lift = lerpf(_lift, 1.0 if state == "mark" else -.9 if state == "cut" else -.5 if stun > 0.0 else 0.0, k)
	for i in 2: var s := -1.0 if i == 0 else 1.0; arms[i].rotation = Vector3(_lift * 1.1 + sin(age * 2.0 + i) * .06, _lift * -.35 * s, _lift * .25 * -s)
	for i in 4: var s := -1.0 if i < 2 else 1.0; wings[i].rotation = Vector3(0, 0, s * (.25 + sin(age * (34.0 if stun <= 0.0 else 9.0) + i * .6) * .55))
	body.rotation = body.rotation.lerp(Vector3(-1.1 if state == "cut" else .15 if state == "mark" else .45 if stun > 0.0 else clampf(velocity.dot(model.global_basis.z.normalized()) * .03, -.3, .3), 0, clampf(-velocity.dot(model.global_basis.x.normalized()) * .03, -.5, .5)), k); head.rotation.x = -body.rotation.x * .8 + (.4 * sin(age * 9.0) if stun > 0.0 else 0.0); head.rotation.z = sin(age * 1.3) * .25
