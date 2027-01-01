extends Foe
## Walking fortress, mini boss. Laser sweep (jump or slide), stomps with rings, missile rain. The furnace under its belly is soft.
var hull: Node3D
var eye: Node3D
var pods: Array[Node3D] = []
var _laser: MeshInstance3D
var _glow: MeshInstance3D
var _cool := 2.5
var _last := ""
var _from := 0.0
var _hitcd := 0.0
var _n := 0
var _leg := 0
var _spot := Vector3.ZERO
var _end := Vector3.ZERO
func _init() -> void: title = "TITAN"; max_hp = 950.0; radius = 2.7; height = 6.4; speed = 5.5; touch_damage = 0.0; credits = 45; color = Color(1.0, 0.42, 0.0); second = Color(1, .95, .6); knock_resist = 1.0; poise = 9.0; heavy = true; spawn_time = 1.6; hops = false
func build() -> void:
	hull = pivot(model, Vector3(0, 6.6, 0))
	part(hull, Kit.made("titan_hull", func(k: Kit):
		k.rails = 0b00100100; k.loft([[Vector3(0, .1, 3.6), .7, .5], [Vector3(0, .25, 2.4), 2.0, 1.2], [Vector3(0, .4, .3), 2.7, 1.7], [Vector3(0, .2, -1.6), 2.2, 1.35], [Vector3(0, .0, -2.7), 1.3, .9]], 8, .5)
		for i in 5: k.blade([Vector3(0, 1.6 - i * .05, -1.4 + i * 1.0), Vector3(0, 2.9 - absf(i - 2) * .3, -.9 + i * 1.05), Vector3(0, 3.5 - absf(i - 2) * .45, .2 + i * 1.1)], .5, .2, Vector3.RIGHT)
		k.mirror = true; k.loft([[Vector3(1.7, .9, -1.3), .4, .5], [Vector3(2.6, 1.2, -1.5), .75, .9], [Vector3(3.3, .9, -1.6), .5, .6]], 6, .5); k.loft([[Vector3(1.6, .8, 1.9), .4, .5], [Vector3(2.5, 1.1, 2.1), .7, .8], [Vector3(3.1, .8, 2.2), .45, .5]], 6, .5)
		k.blade([Vector3(.9, .6, -2.3), Vector3(1.7, 1.0, -3.3), Vector3(1.3, 1.5, -4.9)], .4, .5); k.blade([Vector3(.8, -.5, -2.3), Vector3(1.3, -.9, -3.2), Vector3(.8, -.9, -4.3)], .3, .5); k.mirror = false
		k.paint(1, 0, 1, 1); k.loft([[Vector3(0, -1.2, 1.4), .2, .1], [Vector3(0, -1.55, .3), 1.1, .25], [Vector3(0, -1.2, -.9), .2, .1]], 8); k.paint(0, 1.5); k.arc(1.35, .16, .2, 0, TAU, 12, Transform3D(Basis(), Vector3(0, -1.35, .3)))))
	halo(hull, Vector3(0, -1.9, .3), 6.0, second); eye = pivot(hull, Vector3(0, 0, -2.9))
	part(eye, Kit.made("titan_eye", func(k: Kit): k.paint(1, 0); k.ball(Vector3.ZERO, .55, 6, 12); k.paint(0, 1.6); k.arc(.8, .14, .16, 0, TAU, 10, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -.1))); for i in 3: k.arc(1.1, .07, .1, i * TAU / 3, i * TAU / 3 + 1.4, 8, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, .1)))))
	_glow = halo(eye, Vector3(0, 0, -.6), 6.0)
	for s in [-1.0, 1.0]:
		var p := pivot(hull, Vector3(1.5 * s, 1.5, .6)); pods.append(p); part(p, Kit.made("titan_pod", func(k: Kit):
			k.loft([[Vector3(0, 0, 1.0), .5, .45], [Vector3(0, .1, 0), .7, .6], [Vector3(0, .1, -1.0), .62, .55]], 6, .5); k.paint(1, 0); for i in 4: k.loft([[Vector3((i % 2 - .5) * .5, .1 + (int(i / 2.0) - .5) * .45, -.95), .14, .14], [Vector3((i % 2 - .5) * .5, .1 + (int(i / 2.0) - .5) * .45, -1.05), .12, .12]], 6)))
		for z in [-1.0, 1.0]:
			var l := Leg.make(self, Vector3(2.6 * s, 7.4, 1.8 * z), Vector3(4.6 * s, 0, 3.6 * z), 3.9, 6.6, .75, 2, Vector3(s * .7, 1, z * .3)); l.group = 0 if s * z > 0 else 1; l.stride = 2.6; l.lift = 1.8; l.time = .42
	_laser = beam(Color(1, .2, .1))
func ai(delta: float) -> void:
	_cool -= delta; _hitcd -= delta; var d := to_player(); var l := d.length(); var f := flat(d).normalized()
	match state:
		"move":
			walk(f * speed * (1.0 if flat(d).length() > 14.0 else -.5), delta, 12.0); look(d, delta, 1.6)
			if _cool <= 0.0 and _sees and can_attack(2.0):
				var o := ["laser", "stomp", "rain"]; o.erase(_last); _last = "stomp" if flat(d).length() < 15.0 and _last != "stomp" else o.pick_random(); go(_last); _n = 0; Audio.play("laser_sight" if _last == "laser" else "enemy_charge", center(), .5)
		"laser":                                   # a line over the floor from one side to the other, 1.1 s warning
			walk(Vector3.ZERO, delta, 30.0); look(d, delta, .6); heat(minf(1.0, st / 1.1)); var side := f.cross(Game.up); if st < .1: _from = -_side
			if st < 1.1: _spot = pc - Game.up * .9 + side * _from * 16.0
			else: var w := (st - 1.1) / 1.5; _spot = _spot.lerp(pc - Game.up * .9 + side * _from * lerpf(16.0, -16.0, w), minf(1.0, delta * 9.0))
			var a := eye.global_position; var dir := (_spot - a).normalized(); var r := cast(a, a + dir * 120.0); _end = r.position if r else a + dir * 120.0
			if st > 1.1:
				if st - delta <= 1.1: Audio.play("enemy_shoot", a, .3, 5.0)
				FX.shake(.15, _end); if tick % 3 == 0: FX.impact(_end, Game.up, color)
				if _hitcd <= 0.0 and P and Geometry3D.get_closest_point_to_segment(pc - Game.up * .4, a, _end).distance_to(pc - Game.up * .4) < 1.0 and harm(20.0): _hitcd = .8
			if st > 2.6: _laser.visible = false; _done()
		"stomp":                                   # lifts a front leg, slams it: two rings
			walk(Vector3.ZERO, delta, 30.0); look(d, delta, 1.2); var g: Leg = legs[0 if _n % 2 == 0 else 2]; heat(minf(1.0, st / .7)); g.pinned = true
			if st < .7: g.foot = g.foot.lerp(model.to_global(g.rest + Vector3(0, 4.0, -1.5)), 1.0 - exp(-delta * 7.0)); g._t = 1.0
			elif st < .82: g.foot = g.foot.lerp(model.to_global(g.rest + Vector3(0, 0, -1.5)), .5)
			else:
				var p := g.foot; var r := cast(p + Game.up * 3.0, p - Game.up * 6.0); if r: p = r.position
				g.pinned = false; Hazard.shock(p, self, 30.0, 21.0, 16.0); FX.shake(1.0, p); FX.explosion(p, color, 4.0); Audio.play("slam", p, .7, 3.0)
				if P and pc.distance_to(p) < 5.0: harm(22.0)
				_n += 1; if _n < 3: st = .25
				else: _done()
		"rain":
			walk(f * 2.0, delta, 10.0); look(d, delta, 1.5); heat(.7)
			if st > .6 and _n < 14 and st > .6 + _n * .13:
				_n += 1; var p := pods[_n % 2].to_global(Vector3(0, .2, -1)); var t := 1.7; var to := pc + pv * randf_range(0, 1.1) + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)); var r := cast(to + Game.up * 2.0, to - Game.up * 30.0); if r: to = r.position
				var s := Shot.new(); s.pos = p; s.drop = 30.0; s.vel = (to - p) / t + Game.up * 15.0 * t; s.damage = 13.0; s.look = "rocket"; s.size = 2.4; s.blast = 3.4; s.life = t + .5; s.owner_node = self; red(s); s.look = "rocket"; Shots.fire(s); FX.telegraph_circle(to, 3.4, t); FX.muzzle(p, color, s.vel.normalized()); Audio.play("enemy_shoot", p, .7)
			if st > 3.0: _done()
func _done() -> void: _cool = randf_range(1.2, 2.2); go("move")
func _process(delta: float) -> void:
	super(delta)
	if state == "laser": aim_beam(_laser, eye.global_position, _end, .06 + st * .06 if st < 1.1 else .55 + sin(age * 60.0) * .08, .5 if st < 1.1 else 2.5)
	elif _laser.visible: _laser.visible = false
func flipped() -> void: for g in legs: g.pinned = false; if state != "move": go("move")
func take_hit(hit: Hit) -> float:
	if hit.dir.dot(Game.up) > .45: hit.damage *= 2.0; hit.weak = true          # from below
	return super(hit)
func pose(delta: float) -> void:
	var c := 0.0; for g in legs: c += g.foot.dot(Game.up) * .25
	var k := 1.0 - exp(-delta * 4.0); var base := c - global_position.dot(Game.up); hull.position.y = lerpf(hull.position.y, 6.6 + clampf(base, -1.5, 1.5) + sin(age * 1.3) * .15 - (.9 if state == "laser" else 0.0), k); hull.rotation.z = sin(age * 1.1) * .03; hull.rotation.x = lerpf(hull.rotation.x, -.12 if state == "laser" else .1 if state == "rain" else 0.0, k)
	eye.scale = Vector3.ONE * (1.0 + lights * .35); eye.rotation.z += delta * (1.0 + lights * 10.0)
	for p in pods: p.rotation.x = lerpf(p.rotation.x, .9 if state == "rain" else 0.0, k)
