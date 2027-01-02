extends Foe
## SLIME: a big hopping jelly with a face and a skull in its belly. Every landing throws a ring of drops over the floor. Falls into two when it dies, and then it is over.
const JELLY := Color("25c9d8"); const LIGHT := Color("a6f6f0")
var level := 0
var body: Node3D
var _squash := 0.0
var _wait := .8
func _init() -> void: title = "SLIME"; max_hp = 105.0; radius = 1.6; height = 1.4; speed = 12.0; touch_damage = 9.0; credits = 3; color = Color(.2, .95, 1); second = Color(.8, 1, 1); poise = .6
func shrink(to: int) -> void: level = to; var s := .68; max_hp = 42.0; radius *= s; height *= s; full_scale *= s; credits = 1; spawn_time = .15; poise = .5
func build() -> void:
	body = pivot(model)
	part(body, Kit.painted("slime", func(k: Kit):
		k.ink(JELLY, true); k.loft([[Vector3(0, .0, 0), 1.35, 1.35], [Vector3(0, .12, 0), 1.72, 1.72], [Vector3(0, .55, 0), 1.7, 1.66], [Vector3(0, 1.2, 0), 1.38, 1.34], [Vector3(0, 1.85, 0), .95, .92], [Vector3(0, 2.3, 0), .5, .5], [Vector3(.05, 2.65, .1), .16, .16], [Vector3(.1, 2.85, .2), 0, 0]], 18, 0, Vector3.BACK)
		k.ink(LIGHT, true, false, .25); for q in [Vector3(-.95, 1.5, -.72), Vector3(-1.2, 1.05, -.75), Vector3(1.3, .5, .9), Vector3(.9, 1.55, .6), Vector3(-1.1, .8, 1.0)]: k.orb(q, Vector3(.17, .22, .12), 6, 8)
		k.ink(Color("0b3a4a"), true); k.orb(Vector3(0, .72, -1.5), Vector3(.62, .3, .22), 7, 12); k.ink(Color("ff5d7e"), true); k.orb(Vector3(0, .58, -1.62), Vector3(.34, .12, .16), 6, 9); k.ink(Color("fff6df")); k.spike(Vector3(.3, .98, -1.58), Vector3(.3, .68, -1.72), .09, 5); k.spike(Vector3(-.3, .98, -1.58), Vector3(-.3, .68, -1.72), .09, 5)
		k.mirror = true; k.ink(Color.WHITE, true, false, .4); k.orb(Vector3(.5, 1.38, -1.12), Vector3(.28, .33, .2), 8, 11); k.ink(Color("10202c"), true); k.orb(Vector3(.45, 1.34, -1.3), Vector3(.11, .15, .06), 6, 8)
		for i in 7: var a := i * .48 + .15; k.ink(JELLY.darkened(.15), true); k.orb(Vector3(cos(a) * 1.55, .1, sin(a) * 1.55 - .1), Vector3(.35, .16, .35), 5, 8)))
func ai(delta: float) -> void:
	var d := to_player(); var l := d.length(); steer(Vector3.ZERO if is_on_floor() else flat(velocity), delta, 60.0); moving = flat(velocity); _hop = minf(_hop, 0.0); look(d, delta, 5.0)
	if not is_on_floor(): return
	_wait -= delta
	if state == "move" and _wait <= .45: wind("squat", DODGE, .45, .9)
	if state != "squat" or st < due: return
	go("move"); _wait = [1.0, .8][level]; var hopd: float = [13.0, 10.0][level]; var go_to := global_position + (flat(d) + flat(pv) * .4).limit_length(hopd).rotated(Game.up, randf_range(-.3, .3)); var rise := d.dot(Game.up)
	var f := cast(go_to + Game.up * (clampf(rise, 0.0, 10.0) + 3.0), go_to - Game.up * 9.0)
	if f and not (f.normal.dot(Game.up) > .6 and leap(f.position, 3.4 - level * .7, 26.0)): f = {}
	if not f:                                          # nothing to land on there: any floor nearby
		for i in 6:
			var q := global_position + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10)) + Game.up * 6.0; var g := cast(q, q - Game.up * 14.0)
			if g and g.normal.dot(Game.up) > .6 and leap(g.position, 3.0): f = g; break
	if f: FX.telegraph_circle(f.position, radius * 1.4, .5, WARN[DODGE])
	if l > 90.0: lost()
func landed(fall: float) -> void:
	_squash = .8; FX.ring(global_position + Game.up * .1, color, radius * 2.5, .3, Game.up)
	if fall > 8.0 and P and not P.dead and active and flat(to_player()).length() < 45.0:
		Audio.play("slam", center(), 1.3 + level * .3, -5.0); var n: int = [10, 5][level]; var a := randf() * TAU
		for i in n: var s := shoot_at(global_position + Game.up * .7 + Vector3(cos(a + i * TAU / n), 0, sin(a + i * TAU / n)), 18.0, 7.0, global_position + Game.up * .7); s.look = "orb"; s.size = 1.3; s.life = 2.2
func on_death(_hit: Hit) -> void:
	if level >= 1: return
	var home := get_parent(); var side := flat(to_player()).cross(Game.up).normalized(); if side.length() < .5: side = Vector3.RIGHT
	for s in [-1.0, 1.0]:
		var e: Foe = EnemyDB.make(id if id != "" else "splitter"); e.shrink(1); e.position = global_position + side * s * radius * .7 + Game.up * .3; home.add_child.call_deferred(e)
		e.velocity = side * s * 9.0 + Game.up * 10.0
func pose(delta: float) -> void:
	var air := not is_on_floor() and active; var want := .5 if state == "squat" else -.3 if air and velocity.dot(Game.up) > 0.0 else 0.0
	_squash = lerpf(_squash, want, 1.0 - exp(-delta * 9.0)); var w := _squash + sin(age * 5.0 + _slot) * .05; body.scale = Vector3(1.0 + w * .4, 1.0 - w * .75, 1.0 + w * .4); body.rotation.z = sin(age * 3.1) * .05
	if stun > 0.0: body.rotation.z = sin(age * 24.0) * .15
