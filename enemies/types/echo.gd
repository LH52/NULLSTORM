extends Foe
## Your mirror image: moves as you move, wears the color of your weapon and returns each shot half a second later. Stop shooting, or outmove yourself.
var body: Node3D
var arms: Array[Node3D] = []
var thighs: Array[Node3D] = []
var gun: Node3D
var _due: Array = []
var _rate := 0.0
var _own := 2.0
var _kick := 0.0
func _init() -> void: title = "ECHO"; max_hp = 95.0; radius = 1.0; flying = true; speed = 26.0; touch_damage = 0.0; credits = 9; color = Color(0.2, 1.0, 1.0); second = Color(1, 1, 1); poise = .35
func build() -> void:
	if is_instance_valid(Game.player) and Game.player.weapon: color = Game.player.weapon.color
	body = pivot(model)
	part(body, Kit.made("echo_body", func(k: Kit):
		k.rails = 0b001001; k.loft([[Vector3(0, .62, 0), .16, .14], [Vector3(0, .5, 0), .46, .24], [Vector3(0, .15, -.02), .36, .24], [Vector3(0, -.2, 0), .19, .16], [Vector3(0, -.38, 0), .27, .2], [Vector3(0, -.52, 0), .12, .12]], 6, .5, Vector3.BACK)
		k.paint(1, 0); k.gem(Vector3(0, .32, -.25), Vector3(.1, .14, .08), 3); k.paint(0, 1)
		k.loft([[Vector3(0, 1.2, .04), .07, .1], [Vector3(0, 1.08, .0), .19, .22], [Vector3(0, .86, -.03), .17, .2], [Vector3(0, .7, -.06), .07, .08]], 6, 0, Vector3.BACK); k.paint(1, 0); k.loft([[Vector3(-.17, .96, -.14), .0, .03], [Vector3(0, .95, -.25), .05, .05], [Vector3(.17, .96, -.14), .0, .03]], 4)
		k.paint(.35, 1.5); for i in 3: k.blade([Vector3((i - 1) * .2, .55, .18), Vector3((i - 1) * .5, .8 - absf(i - 1) * .2, .9), Vector3((i - 1) * .7, .5 - absf(i - 1) * .3, 1.7)], .16, .08, Vector3.UP)))
	halo(body, Vector3(0, .95, -.25), 1.4)
	for s in [-1.0, 1.0]:
		var a := pivot(body, Vector3(.5 * s, .5, 0)); arms.append(a); part(a, Kit.made("echo_arm%d" % s, func(k: Kit): k.loft([[Vector3.ZERO, .12, .12], [Vector3(.06 * s, -.15, 0), .14, .14], [Vector3(.05 * s, -.45, .05), .08, .08], [Vector3(-.0 * s, -.55, -.1), .1, .1], [Vector3(-.1 * s, -.6, -.55), .05, .05]], 5, 0, Vector3.BACK); k.blade([Vector3(.08 * s, .05, 0), Vector3(.3 * s, .2, .1), Vector3(.35 * s, .3, .45)], .12, .3)))
		var t := pivot(body, Vector3(.17 * s, -.45, 0)); thighs.append(t); part(t, Kit.made("echo_leg", func(k: Kit): k.loft([[Vector3.ZERO, .14, .14], [Vector3(0, -.4, -.12), .13, .15], [Vector3(0, -.62, -.1), .08, .09], [Vector3(0, -.8, .02), .1, .12], [Vector3(0, -1.45, .25), .0, .0]], 5, 0, Vector3.BACK)))
	gun = pivot(arms[1], Vector3(-.1, -.6, -.55)); part(gun, Kit.made("echo_gun", func(k: Kit): k.loft([[Vector3(0, 0, .2), .06, .1], [Vector3(0, .03, -.3), .09, .13], [Vector3(0, .03, -.9), .04, .05]], 4, .5); k.paint(1, 0); k.loft([[Vector3(0, .15, .0), .02, .02], [Vector3(0, .1, -.7), .02, .02]], 4)))
	for s in 2: var c := Cord.make(self, Vector3(.15 - s * .3, .9, .15), Vector3(.2 - s * .4, -.1, 1), 1.9, .05, 1.0, 0.0); c.wave = .2
	Events.weapon_fired.connect(_copied)
func _copied(w, _alt: bool) -> void:
	if not active or dead or _due.size() > 5 or _rate > 0.0: return
	_rate = .24; _due.append([age + .5, P.center() if P else center(), w.color])
func ai(delta: float) -> void:
	_rate -= delta; _own -= delta; var d := to_player(); var l := d.length(); var n := d / maxf(l, .1); var f := flat(d).normalized(); var side := f.cross(Game.up)
	# your velocity in the mirror between you two
	var v := pv - 2.0 * f * pv.dot(f); var fix := Vector3.ZERO
	if l < 11.0: fix -= f * (11.0 - l) * 2.5
	elif l > 30.0: fix += f * (l - 30.0) * 1.5
	fix += Game.up * ((d.dot(Game.up) + sin(age * .9 + _slot) * 2.0) * 1.2); if pv.length() < 3.0: fix += side * sin(age * 1.4 + _slot) * 9.0
	var goal := center() + (v + fix).limit_length(speed * 1.5) * .5; fly(goal, (v + fix).length(), delta, 90.0); look(n, delta, 14.0)
	if P and P.weapon and P.weapon.color != color: color = P.weapon.color; mood({"tint": color}); for c in cords: c.node.set_instance_shader_parameter("tint", color)
	heat(.8 if _due else 0.0)
	while _due and _due[0][0] <= age:
		var q: Array = _due.pop_front()
		if sees(): _fire(q[1], q[2], 1); _own = 2.2
	if _own <= 0.0 and sees() and l < 60.0 and P and not P.dead and (seen() or _own < -1.0): _own = 2.2; _fire(lead(30.0, .5), color, 3)
func _fire(at: Vector3, c: Color, n: int) -> void:
	var from := gun.to_global(Vector3(0, 0, -.9)); _kick = 1.0
	for s in fan((at - from).normalized(), n, .09, 30.0, 8.0, from): s.look = "bolt"; s.color = c; s.size = 1.3
	FX.muzzle(from, c, (at - from).normalized()); Audio.play("enemy_shoot", from, 1.5)
func pose(delta: float) -> void:
	_kick = maxf(0.0, _kick - delta * 7.0); var k := 1.0 - exp(-delta * 10.0); var b := model.global_basis; var fw := velocity.dot(-b.z.normalized()); var sd := velocity.dot(b.x.normalized()); var up := velocity.dot(Game.up)
	body.rotation = body.rotation.lerp(Vector3(clampf(-fw * .025, -.6, .5), 0, clampf(-sd * .03, -.6, .6)), k); body.position.y = sin(age * 2.0) * .1
	arms[0].rotation = arms[0].rotation.lerp(Vector3(-.3 + up * .02, 0, -.5 - absf(sd) * .03), k); arms[1].rotation = Vector3(.55 + _kick * .5, 0, .1)
	for i in 2: thighs[i].rotation = thighs[i].rotation.lerp(Vector3(.3 - .7 * i + sin(age * 3.0 + i * 2.0) * .15 - clampf(fw * .02, -.4, .4), 0, 0), k)
