extends Foe
## MECH: a yellow war machine on four legs with a glass cockpit, mini boss. Cannon ray over the floor (jump or slide), stomps with rings, missiles from both boxes. The engine under its belly is soft.
const HULL := Color("c98416"); const DARK := Color("363b48"); const STEEL := Color("8d95a5"); const GLASS := Color(.35, .9, 1)
var hull: Node3D
var eye: Node3D
var pods: Array[Node3D] = []
var _laser: MeshInstance3D
var _cool := 2.5
var _last := ""
var _from := 0.0
var _hitcd := 0.0
var _n := 0
var _leg := 0
var _spot := Vector3.ZERO
var _end := Vector3.ZERO
func _init() -> void: title = "MECH"; max_hp = 950.0; radius = 2.7; height = 6.4; speed = 5.5; touch_damage = 0.0; credits = 45; color = Color(1.0, 0.42, 0.0); second = Color(1, .95, .6); knock_resist = 1.0; poise = 9.0; heavy = true; spawn_time = 1.6; hops = false
func build() -> void:
	hull = pivot(model, Vector3(0, 6.6, 0))
	part(hull, Kit.painted("mech_hull", func(k: Kit):
		k.ink(HULL, false, true); k.box(Vector3(0, .5, .4), Vector3(4.6, 2.2, 5.0), .22); k.box(Vector3(0, 1.75, 1.2), Vector3(3.2, .9, 2.6), .25); k.ink(DARK, false, true); k.box(Vector3(0, -.75, .4), Vector3(3.6, .7, 4.0), .2); k.ink(Color(1, .5, .1), false, false, 1.0); k.drum(Vector3(0, -1.3, .4), 1.0, .5, 14, Basis(Vector3.RIGHT, PI / 2)); k.ink(DARK, false, true); k.arc(1.2, .2, .3, 0, TAU, 14, Transform3D(Basis(), Vector3(0, -1.3, .4)))
		k.neon(.9); k.loft([[Vector3(0, .9, -1.9), 1.1, .8], [Vector3(0, .85, -2.7), .95, .62], [Vector3(0, .75, -3.2), .5, .3]], 8, .5); k.ink(DARK, false, true); for x in [-.55, 0, .55]: k.box(Vector3(x, 1.45, -2.45), Vector3(.1, .14, 1.3), .2, Basis(Vector3.RIGHT, -.28)); k.arc(1.15, .12, .14, 0, TAU, 8, Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(1, 1, .75)), Vector3(0, .9, -2.1)))
		k.neon(); for i in 4: k.box(Vector3(0, -.2 + i * .42, 2.95), Vector3(2.6 - i * .3, .14, .1), .2)
		k.ink(HULL, false, true); k.fins(Vector3(0, 2.1, .2), Vector3(0, 2.1, 2.2), Vector3(0, 1.5, .8), 3, .4); k.loft([[Vector3(0, 1.6, -1.6), 1.9, .3], [Vector3(0, 1.5, -2.7), 1.5, .22], [Vector3(0, 1.15, -3.7), .5, .1]], 6, .5)
		k.mirror = true; k.ink(STEEL, false, true); k.drum(Vector3(.9, 2.3, 2.4), .24, 1.5, 9, Basis(Vector3.RIGHT, PI / 2)); k.drum(Vector3(2.4, .9, 1.9), .8, .7, 12, Basis(Vector3.UP, PI / 2)); k.drum(Vector3(2.4, .9, -1.2), .8, .7, 12, Basis(Vector3.UP, PI / 2)); k.neon(); k.box(Vector3(1.72, .95, -2.16), Vector3(.9, .2, .14), .3, Basis(Vector3.BACK, .4)); k.ink(HULL.darkened(.2), false, true); k.blade([Vector3(1.9, 1.4, -1.4), Vector3(2.7, 2.3, -.8), Vector3(2.9, 3.5, .6)], .5, .35, Vector3.BACK, 1.0); k.blade([Vector3(1.6, -.6, -2.0), Vector3(1.5, -1.3, -2.9), Vector3(.9, -1.5, -3.9)], .35, .4, Vector3.UP, 1.0)))
	eye = pivot(hull, Vector3(0, -.45, -2.6)); part(eye, Kit.painted("mech_cannon", func(k: Kit): k.ink(DARK, false, true); k.drum(Vector3(0, 0, .2), .7, .9, 12); k.ink(STEEL, false, true); k.drum(Vector3(0, 0, -.9), .42, 1.8, 12); k.ink(HULL, false, true); k.drum(Vector3(0, 0, -1.9), .58, .5, 12); k.ink(Color(1, .25, .1), false, false, 1.0); k.drum(Vector3(0, 0, -2.16), .36, .06, 12)))
	for s in [-1.0, 1.0]:
		var p := pivot(hull, Vector3(2.9 * s, 2.1, .8)); pods.append(p); part(p, Kit.painted("mech_pod", func(k: Kit): k.ink(HULL, false, true); k.box(Vector3.ZERO, Vector3(1.3, 1.3, 2.0), .18); k.ink(DARK); k.box(Vector3(0, 0, -.96), Vector3(1.1, 1.1, .16), .1); k.ink(Color(1, .3, .12), false, false, 1.0); for i in 9: k.spike(Vector3((i % 3 - 1) * .34, (int(i / 3.0) - 1) * .34, -1.0), Vector3((i % 3 - 1) * .34, (int(i / 3.0) - 1) * .34, -1.35), .13, 8)))
		for z in [-1.0, 1.0]:
			var up := Kit.painted("mech_thigh", func(k: Kit): k.ink(HULL, false, true); k.box(Vector3(0, .1, -1.9), Vector3(1.0, 1.15, 3.2), .25); k.ink(STEEL, false, true); k.drum(Vector3.ZERO, .7, 1.2, 12, Basis(Vector3.UP, PI / 2)); k.drum(Vector3(0, 0, -3.9), .6, 1.25, 12, Basis(Vector3.UP, PI / 2)); k.drum(Vector3(0, -.62, -1.9), .2, 2.8, 8))
			var low := Kit.painted("mech_shin", func(k: Kit): k.ink(DARK, false, true); k.loft([[Vector3(0, 0, .2), .4, .45], [Vector3(0, .1, -1.0), .55, .62], [Vector3(0, 0, -5.4), .32, .32]], 8, .5); k.ink(HULL, false, true); k.loft([[Vector3(0, .15, -.6), .6, .7], [Vector3(0, .2, -1.6), .78, .85], [Vector3(0, .1, -3.6), .55, .6]], 8, .5); k.ink(STEEL, false, true); k.loft([[Vector3(0, 0, -5.5), .5, .5], [Vector3(0, 0, -6.3), 1.15, 1.15], [Vector3(0, 0, -6.6), 1.2, 1.2]], 10))
			var l := Leg.own(self, Vector3(2.6 * s, 7.4, 1.8 * z), Vector3(4.6 * s, 0, 3.6 * z), 3.9, 6.6, up, low, Vector3(s * .7, 1, z * .3)); l.group = 0 if s * z > 0 else 1; l.stride = 2.6; l.lift = 1.8; l.time = .42
	_laser = beam(Color(1, .2, .1))
func ai(delta: float) -> void:
	_cool -= delta; _hitcd -= delta; var d := to_player(); var l := d.length(); var f := flat(d).normalized()
	match state:
		"move":
			walk(f * speed * (1.0 if flat(d).length() > 14.0 else -.5), delta, 12.0); look(d, delta, 1.6)
			if _cool <= 0.0 and _sees and can_attack(2.0):
				var o := ["laser", "stomp", "rain"]; o.erase(_last); _last = "stomp" if flat(d).length() < 15.0 and _last != "stomp" else o.pick_random(); wind(_last, {"laser": DODGE, "stomp": DODGE, "rain": SHOT}[_last], {"laser": 1.1, "stomp": .7, "rain": .6}[_last], .5); _n = 0
		"laser":                                   # a line over the floor from one side to the other, 1.1 s warning
			walk(Vector3.ZERO, delta, 30.0); look(d, delta, .6); var side := f.cross(Game.up); if st < .1: _from = -_side
			if st < due: _spot = pc - Game.up * .9 + side * _from * 16.0
			else: var w := (st - due) / 1.5; _spot = _spot.lerp(pc - Game.up * .9 + side * _from * lerpf(16.0, -16.0, w), minf(1.0, delta * 9.0))
			var a := _mouth(); var dir := (_spot - a).normalized(); var r := cast(a, a + dir * 120.0); _end = r.position if r else a + dir * 120.0
			if st > due:
				if st - delta <= due: Audio.play("enemy_shoot", a, .3, 5.0)
				FX.shake(.15, _end); if tick % 3 == 0: FX.impact(_end, Game.up, color)
				if _hitcd <= 0.0 and P and Geometry3D.get_closest_point_to_segment(pc - Game.up * .4, a, _end).distance_to(pc - Game.up * .4) < 1.0 and harm(20.0): _hitcd = .8
			if st > due + 1.5: _laser.visible = false; _done()
		"stomp":                                   # lifts a front leg, slams it: two rings
			walk(Vector3.ZERO, delta, 30.0); look(d, delta, 1.2); var g: Leg = legs[0 if _n % 2 == 0 else 2]; g.pinned = true
			if st < due: g.foot = g.foot.lerp(model.to_global(g.rest + Vector3(0, 4.0, -1.5)), 1.0 - exp(-delta * 7.0)); g._t = 1.0
			elif st < due + .12: g.foot = g.foot.lerp(model.to_global(g.rest + Vector3(0, 0, -1.5)), .5)
			else:
				var p := g.foot; var r := cast(p + Game.up * 3.0, p - Game.up * 6.0); if r: p = r.position
				g.pinned = false; Hazard.shock(p, self, 30.0, 21.0, 16.0); FX.shake(1.0, p); FX.explosion(p, color, 4.0); Audio.play("slam", p, .7, 3.0)
				if P and pc.distance_to(p) < 5.0: harm(22.0)
				_n += 1; if _n < 3: st = .25
				else: _done()
		"rain":
			walk(f * 2.0, delta, 10.0); look(d, delta, 1.5)
			if st > due and _n < 14 and st > due + _n * .13:
				_n += 1; var p := pods[_n % 2].to_global(Vector3(0, .2, -1)); var t: float = 1.5 * Game.pace.tell; var to := pc + pv * randf_range(0, 1.1) + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)); var r := cast(to + Game.up * 2.0, to - Game.up * 30.0); if r: to = r.position
				var s := Shot.new(); s.pos = p; s.drop = 30.0; s.vel = (to - p) / t + Game.up * 15.0 * t; s.damage = 13.0; s.look = "rocket"; s.size = 2.4; s.blast = 3.4; s.life = t + .5; s.owner_node = self; red(s); s.look = "rocket"; Shots.fire(s); FX.telegraph_circle(to, 3.4, t); FX.muzzle(p, color, s.vel.normalized()); Audio.play("enemy_shoot", p, .7)
			if st > due + 2.4: _done()
func _mouth() -> Vector3: return eye.to_global(Vector3(0, 0, -2.2))
func _done() -> void: _cool = randf_range(1.2, 2.2); go("move")
func _process(delta: float) -> void:
	super(delta)
	if state == "laser": aim_beam(_laser, _mouth(), _end, .06 + st * .06 if st < due else .55 + sin(age * 60.0) * .08, .5 if st < due else 2.5)
	elif _laser.visible: _laser.visible = false
func flipped() -> void: for g in legs: g.pinned = false; if state != "move": go("move")
func take_hit(hit: Hit) -> float:
	if hit.dir.dot(Game.up) > .45: hit.damage *= 2.0; hit.weak = true          # from below
	return super(hit)
func pose(delta: float) -> void:
	var c := 0.0; for g in legs: c += g.foot.dot(Game.up) * .25
	var k := 1.0 - exp(-delta * 4.0); var base := c - global_position.dot(Game.up); hull.position.y = lerpf(hull.position.y, 6.6 + clampf(base, -1.5, 1.5) + sin(age * 1.3) * .15 - (.9 if state == "laser" else 0.0), k); hull.rotation.z = sin(age * 1.1) * .03; hull.rotation.x = lerpf(hull.rotation.x, -.12 if state == "laser" else .1 if state == "rain" else 0.0, k)
	eye.rotation.z += delta * lights * 10.0
	for p in pods: p.rotation.x = lerpf(p.rotation.x, .9 if state == "rain" else 0.0, k)
