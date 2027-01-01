extends Foe
## A hopping crystal: breaks in two, then in four. Each landing throws shards along the floor.
var level := 0
var body: Node3D
var _squash := 0.0
var _wait := .5
func _init() -> void: title = "FRACTURE"; max_hp = 80.0; radius = 1.45; height = 1.45; speed = 12.0; touch_damage = 9.0; credits = 3; color = Color(0.75, 0.2, 1.0); second = Color(.4, .9, 1); poise = .6
func shrink(to: int) -> void: level = to; var s: float = [1.0, .62, .38][to]; max_hp = [80.0, 30.0, 11.0][to]; radius *= s; height *= s; full_scale *= s; credits = 1; spawn_time = .15; poise = .5
func build() -> void:
	body = pivot(model, Vector3(0, 1.45, 0))
	part(body, Kit.made("splitter_core", func(k: Kit): k.paint(1, 0, 1, .4); k.gem(Vector3.ZERO, Vector3(.62, .8, .62), 5)))
	halo(body, Vector3.ZERO, 3.2)
	var dirs := [Vector3(0, 1, .1), Vector3(.9, .5, -.2), Vector3(-.85, .55, .25), Vector3(.1, .35, -1), Vector3(-.15, .4, 1), Vector3(.75, -.5, .6), Vector3(-.7, -.55, -.6), Vector3(.6, -.5, -.75), Vector3(-.6, -.6, .7)]
	for i in dirs.size():
		var d: Vector3 = dirs[i].normalized(); var b := Basis.looking_at(d, Vector3.UP if absf(d.y) < .9 else Vector3.RIGHT); var m := part(body, Kit.made("splitter_shard%d" % (i % 3), func(k: Kit):
			var f: float = [1.0, .82, 1.15][i % 3]; k.rails = 0b10101; k.loft([[Vector3(0, 0, -.28), .2, .2], [Vector3(0, 0, -.62), .46 * f, .4], [Vector3(.04, .03, -1.15 * f), .34 * f, .3], [Vector3(.1 * f, .08, -1.7 * f), .0, .0]], 5)
			k.paint(.8, 0, 1, 1); k.loft([[Vector3(0, 0, -.1), .1, .1], [Vector3(0, 0, -.3), .2, .2]], 5))); m.basis = b
func ai(delta: float) -> void:
	var d := to_player(); var l := d.length(); steer(Vector3.ZERO if is_on_floor() else flat(velocity), delta, 60.0); moving = flat(velocity); _hop = minf(_hop, 0.0)
	if not is_on_floor(): return
	_wait -= delta
	if _wait < .25: _squash = lerpf(_squash, .35, 1.0 - exp(-delta * 16.0)); heat(.7 if level < 2 else .2)
	if _wait > 0.0: return
	_wait = [.55, .35, .18][level]; var hopd: float = [13.0, 11.0, 9.0][level]; var go_to := global_position + (flat(d) + flat(pv) * .4).limit_length(hopd).rotated(Game.up, randf_range(-.35, .35)); var rise := d.dot(Game.up)
	var f := cast(go_to + Game.up * (clampf(rise, 0.0, 10.0) + 3.0), go_to - Game.up * 9.0); heat(0.0)
	if f and not (f.normal.dot(Game.up) > .6 and leap(f.position, 3.2 - level * .7, 26.0)): f = {}
	if not f:                                          # nothing to land on there: any floor nearby
		for i in 6:
			var q := global_position + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10)) + Game.up * 6.0; var g := cast(q, q - Game.up * 14.0)
			if g and g.normal.dot(Game.up) > .6 and leap(g.position, 3.0): break
	if l > 90.0: lost()
func landed(fall: float) -> void:
	_squash = -.5; FX.ring(global_position + Game.up * .1, color, radius * 2.5, .3, Game.up)
	if fall > 8.0 and level < 2 and P and not P.dead and active and flat(to_player()).length() < 45.0:
		Audio.play("slam", center(), 1.3 + level * .3, -5.0); var n: int = [10, 5][level]; var a := randf() * TAU
		for i in n: var s := shoot_at(global_position + Game.up * .7 + Vector3(cos(a + i * TAU / n), 0, sin(a + i * TAU / n)), 20.0, 7.0, global_position + Game.up * .7); s.look = "shard"; s.size = 1.2; s.life = 2.2
func on_death(_hit: Hit) -> void:
	if level >= 2: return
	var home := get_parent(); var side := flat(to_player()).cross(Game.up).normalized(); if side.length() < .5: side = Vector3.RIGHT
	for s in [-1.0, 1.0]:
		var e: Foe = EnemyDB.make(id if id != "" else "splitter"); e.shrink(level + 1); e.position = global_position + side * s * radius * .7 + Game.up * .3; home.add_child.call_deferred(e)
		e.velocity = side * s * 9.0 + Game.up * 10.0
func pose(delta: float) -> void:
	_squash = lerpf(_squash, 0.0 if _wait > .25 or state != "move" else _squash, 1.0 - exp(-delta * 7.0)); body.scale = Vector3(1.0 + _squash * .5, 1.0 - _squash * .7 if _squash > 0 else 1.0 + _squash * .35, 1.0 + _squash * .5); body.position.y = 1.45 * (1.0 - maxf(0.0, _squash) * .4)
	var v := velocity; var air := not is_on_floor() and active
	if v.length() > 1.0 and air: body.global_rotate(Game.up.cross(v.normalized()).normalized() if absf(v.normalized().dot(Game.up)) < .99 else Vector3.RIGHT, delta * 7.0)
