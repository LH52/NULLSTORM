class_name SerpentParts
## Meshes of Ouroboros, and the Snake that moves them (The Null borrows it for its echoes). Forward is -Z.
static var _m := {}
static func armor() -> Mesh:
	if _m.has("a"): return _m.a
	var k := BossMesh.new(); var dark := Color(0, .1, .6, .55); var hot := Color(.9, 0, .5, .8)
	var sec := func(w: float, h: float, z: float) -> Array: return [Vector3(0, h * 1.08, z), Vector3(w * .55, h * .92, z), Vector3(w * .95, h * .4, z), Vector3(w, -h * .2, z), Vector3(w * .72, -h * .62, z), Vector3(-w * .72, -h * .62, z), Vector3(-w, -h * .2, z), Vector3(-w * .95, h * .4, z), Vector3(-w * .55, h * .92, z)]
	k.loft([sec.call(2.5, 2.4, -2.9), sec.call(3.1, 3.0, -1.6), sec.call(3.35, 3.3, 0.2), sec.call(4.1, 4.0, 2.0), sec.call(3.5, 3.35, 2.15)], [dark, dark, dark, hot], false, [4])
	# collar plates, overlapping like scales
	for a in [-1.0, -0.38, 0.38, 1.0]:
		k.xf = Transform3D(Basis(Vector3.BACK, -a), Vector3.ZERO); k.loft([[Vector3(-.95, 3.15, -1.8), Vector3(.95, 3.15, -1.8), Vector3(.7, 3.5, -1.8), Vector3(-.7, 3.5, -1.8)], [Vector3(-1.05, 3.35, 1.2), Vector3(1.05, 3.35, 1.2), Vector3(.8, 4.25, 1.2), Vector3(-.8, 4.25, 1.2)], [Vector3(-.2, 3.9, 3.9), Vector3(.2, 3.9, 3.9), Vector3(.15, 4.6, 3.9), Vector3(-.15, 4.6, 3.9)]], [Color(0, .2, .9, .9), Color(0, .6, .7, 1)])
	k.xf = Transform3D()
	_m["a"] = k.commit(); return _m.a
static func flesh() -> Mesh:
	if _m.has("f"): return _m.f
	var k := BossMesh.new(); var vein := Color(.3, .9, .3, .8)
	k.loft([BossMesh.ngon(10, 1.5, 1.5, -2.6), BossMesh.ngon(10, 2.35, 2.3, -1.2, Vector3.ZERO, .5), BossMesh.ngon(10, 2.5, 2.4, .9), BossMesh.ngon(10, 1.5, 1.5, 2.6, Vector3.ZERO, .5)], [Color(.06, 1, .2, .9), vein, Color(.06, 1, .2, .9)])
	for i in 6:                                   # ribs
		var a := TAU * i / 6.0; k.xf = Transform3D(Basis(Vector3.BACK, a), Vector3.ZERO); k.horn([Vector3(0, 2.1, -1.6), Vector3(0, 3.0, -.6), Vector3(0, 2.9, .9), Vector3(0, 2.0, 1.9)], [.25, .34, .34, .15], 4, [Color(0, .5, .8, .6)])
	k.xf = Transform3D(); _m["f"] = k.commit(); return _m.f
static func fin(big: bool) -> Mesh:
	var id := "fin%s" % big
	if _m.has(id): return _m[id]
	var k := BossMesh.new(); var turn := Basis(Vector3.UP, -PI / 2); var s := 1.0 if big else .55; var c := Color(.05, 0, .4, .2); var g := Color(1.1, .15, .5, .2)
	k.xf = Transform3D(turn, Vector3.ZERO); k.blade([Vector2(-1.8, 2.8), Vector2(.6, 3.4 + 2.2 * s), Vector2(4.6, 3.6 + 6.2 * s), Vector2(2.6, 3.4 + 1.6 * s), Vector2(2.4, 2.8)], .34, c, g)
	for x in [-1.0, 1.0]:
		k.xf = Transform3D(Basis(Vector3.BACK, x * 1.75) * turn, Vector3.ZERO); k.blade([Vector2(-1.2, 2.6), Vector2(.6, 3.2 + 2.0 * s), Vector2(4.2, 3.2 + 3.6 * s), Vector2(1.9, 2.6)], .28, c, g)
	_m[id] = k.commit(); return _m[id]
static func _skull(w: float, top: float, bot: float, z: float, y := 0.0) -> Array:
	return [Vector3(0, top + y, z), Vector3(w * .4, top * .94 + y, z), Vector3(w * .78, top * .62 + y, z), Vector3(w, top * .12 + y, z), Vector3(w * .82, -bot + y, z), Vector3(w * .3, -bot * .8 + y, z), Vector3(-w * .3, -bot * .8 + y, z), Vector3(-w * .82, -bot + y, z), Vector3(-w, top * .12 + y, z), Vector3(-w * .78, top * .62 + y, z), Vector3(-w * .4, top * .94 + y, z)]
static func head() -> Mesh:
	if _m.has("h"): return _m.h
	var k := BossMesh.new(); var d := Color(0, .1, .7, .75)
	k.loft([_skull(2.6, 2.5, 1.6, 3.6), _skull(4.3, 3.5, 1.1, 1.4, .1), _skull(4.5, 3.3, .9, -.8, .1), _skull(3.3, 2.1, .8, -3.2), _skull(2.5, 1.6, .7, -5.6, -.1), _skull(1.9, 1.35, .7, -7.4, -.25), _skull(.9, .5, .5, -8.8, -.5)], [d, d, d, d, d, Color(0, .8, .6, .9)])
	for x in [-1.0, 1.0]:
		var m := Basis.from_scale(Vector3(x, 1, 1)); k.xf = Transform3D(m, Vector3.ZERO)
		k.loft([[Vector3(1.5, 3.1, 1.6), Vector3(4.6, 1.9, 1.6), Vector3(4.2, 2.6, 1.9), Vector3(2.2, 3.9, 1.9)], [Vector3(1.0, 2.6, -2.6), Vector3(3.75, 1.35, -2.8), Vector3(3.5, 2.0, -2.5), Vector3(1.5, 3.2, -2.3)], [Vector3(.5, 1.5, -6.2), Vector3(1.9, .9, -6.0), Vector3(1.8, 1.2, -5.8), Vector3(.8, 1.9, -5.9)]], [Color(0, .3, 1, 1), Color(0, .7, .8, 1)])      # brow
		k.crystal(Transform3D(Basis(Vector3(0, 0, 1), -.25) * Basis(Vector3(1, 0, 0), -1.45), Vector3(3.45, 1.05, -2.3)), 4, .62, 1.7, 1.2, Color(3, 1, 1, 0), Color(3, 1, 1, 0))         # eye slit
		k.crystal(Transform3D(Basis(Vector3(1, 0, 0), -1.35), Vector3(2.62, .55, -4.7)), 4, .3, .9, .7, Color(2.4, 1, 1, 0), Color(2.4, 1, 1, 0))
		k.horn([Vector3(2.6, 2.8, 1.5), Vector3(4.3, 4.9, 4.2), Vector3(5.0, 6.0, 8.5), Vector3(4.0, 8.4, 13.5)], [1.15, .95, .6, .03], 5, [Color(0, 0, .4, .5), Color(.12, .4, .5, .8), Color(1.2, .8, .5, 1)], .8)
		k.horn([Vector3(4.0, .9, 1.2), Vector3(6.3, .8, 3.6), Vector3(7.0, .2, 7.0), Vector3(6.3, .4, 10.5)], [.9, .7, .42, .02], 4, [Color(0, 0, .4, .5), Color(.1, .6, .5, .8), Color(1.2, 1, .5, 1)])
		k.horn([Vector3(3.6, -.5, .8), Vector3(5.2, -1.6, 2.6), Vector3(5.3, -2.9, 5.2)], [.6, .42, .02], 4, [Color(0, 0, .4, .6), Color(1, 1, .5, 1)])
		for i in 7: k.crystal(Transform3D(Basis(Vector3(1, 0, 0), .2), Vector3(lerpf(3.1, .9, i / 6.0), -.75, -2.6 - i * .95)), 4, .3, .2, 1.5 - .1 * i + (1.0 if i == 4 else 0.0), Color(.5, .25, 1, 0), Color(.2, 0, .8, 0))
	k.xf = Transform3D(Basis(Vector3.UP, -PI / 2), Vector3.ZERO); k.blade([Vector2(-4.5, 2.1), Vector2(-1.0, 4.4), Vector2(4.4, 7.6), Vector2(3.4, 2.5)], .4, Color(.05, .3, .5, .2), Color(1.1, .2, .5, .2)); k.xf = Transform3D()
	_m["h"] = k.commit(); return _m.h
static func jaw() -> Mesh:          ## hinge at the origin
	if _m.has("j"): return _m.j
	var k := BossMesh.new(); var d := Color(0, .4, .6, .8)
	var s := func(w: float, h: float, z: float, y: float) -> Array: return [Vector3(-w, y, z), Vector3(-w * .5, y - .25, z), Vector3(w * .5, y - .25, z), Vector3(w, y, z), Vector3(w * .7, y - h, z), Vector3(-w * .7, y - h, z)]
	k.loft([s.call(3.6, 1.6, 1.0, 0.0), s.call(3.3, 1.5, -2.0, -.1), s.call(2.1, 1.1, -5.4, -.15), s.call(1.5, 1.2, -7.2, -.1), s.call(.7, .5, -8.2, .1)], [d])
	for x in [-1.0, 1.0]:
		for i in 6: k.crystal(Transform3D(Basis(), Vector3(x * lerpf(2.7, .9, i / 5.0), 0, -2.4 - i * 1.0)), 4, .26, 1.3 + (.8 if i == 4 else 0.0), .2, Color(.5, .25, 1, 0), Color(.2, 0, .8, 0))
		k.horn([Vector3(x * 1.4, -1.0, -6.2), Vector3(x * 2.0, -2.8, -5.6), Vector3(x * 1.5, -4.4, -3.8)], [.45, .32, .02], 4, [Color(0, .5, .5, .8), Color(1.1, 1, .5, 1)])
	_m["j"] = k.commit(); return _m.j

## One snake: a head that flies, a trail, and segments that follow the trail or form a ring
class Snake extends RefCounted:
	const STEP := 0.6
	var boss: Boss
	var segs: Array[BossPart] = []
	var head: BossPart
	var jaw: Node3D
	var throat: BossPart
	var pos := Vector3.ZERO
	var dir := Vector3.UP
	var speed := 30.0             ## wanted speed; the real one follows, heavy things need time
	var _v := -1.0
	var turn := 1.9
	var spacing := 4.5
	var big := 1.0
	var open := 0.0               ## wanted mouth opening 0..1
	var _open := 0.0
	var trail := PackedVector3Array()
	var goal := Callable()        ## func(delta) -> Vector3: where the head wants to go
	var ring := {}                ## {at, axis, r, spin, a}: segments stand in a ring instead
	var snap := 60.0              ## how hard segments stick to their place; drops at a change of form
	var t := 0.0
	var ghost := false
	var _was_up := {}
	func start(at: Vector3, d: Vector3) -> void:
		pos = at; dir = d; trail.clear(); var n := int((segs.size() + 4) * spacing * 1.7 / STEP)
		for i in n: trail.append(at - d * STEP * (n - 1 - i))
	func sample(s: float) -> Vector3:
		var l := pos.distance_to(trail[-1])
		if s <= l: return pos.lerp(trail[-1], s / maxf(l, .001))
		var f := (s - l) / STEP; var i := int(f); var n := trail.size()
		if i >= n - 1: return trail[0]
		return trail[n - 1 - i].lerp(trail[n - 2 - i], f - i)
	func to_ring(at: Vector3, axis: Vector3, r: float, spin: float) -> void: ring = {"at": at, "axis": axis, "r": r, "spin": spin, "a": atan2(pos.z - at.z, pos.x - at.x) * -1.0}; snap = 2.0
	func to_trail() -> void:
		if ring.is_empty(): return
		ring = {}; snap = 3.0; trail.clear(); var pts := [head.global_position]
		for s in segs: pts.append(s.global_position)
		pts.reverse(); dir = -head.global_basis.z; pos = pts[-1]
		for i in pts.size() - 1:
			var l: float = pts[i].distance_to(pts[i + 1])
			for k in int(l / STEP): trail.append(pts[i].lerp(pts[i + 1], k * STEP / l))
		while trail.size() < int((segs.size() + 4) * spacing * 1.7 / STEP): trail.insert(0, trail[0] + Vector3.DOWN * STEP)
	func step(delta: float) -> void:
		t += delta; snap = minf(60.0, snap + snap * delta * 1.6); var k := 1.0 if snap > 50.0 else 1.0 - exp(-delta * snap)
		if ring.is_empty():
			if goal.is_valid():
				var w: Vector3 = goal.call(delta) - pos; var ang := dir.angle_to(w)
				if ang > .001 and w.length() > .5: dir = (dir.slerp(w.normalized(), minf(1.0, turn * delta / ang)) if ang < 3.1 else dir.rotated(Vector3.UP, turn * delta)).normalized()
			_v = speed if ghost or _v < 0.0 else move_toward(_v, speed, delta * (170.0 if speed > _v else 75.0)); pos += dir * _v * delta
			while trail[-1].distance_to(pos) > STEP: trail.append(trail[-1].move_toward(pos, STEP))
			if trail.size() > 1400: trail = trail.slice(trail.size() - 900)
			_put(head, pos, dir, Vector3.UP, k)
			for i in segs.size():
				var s := (i + 1.35) * spacing * big; var p := sample(s); var q := sample(s - 1.5)
				_put(segs[i], p, q - p, Vector3.UP.rotated(dir, 0.0), k)
		else:
			ring.a += ring.spin * delta; var b := BossFX.along(Vector3.ZERO, ring.axis); var n := segs.size() + 1
			for i in n:
				var a: float = ring.a - signf(ring.spin) * TAU * i / n; var r := b.x * cos(a) + b.z * sin(a); _put(head if i == 0 else segs[i - 1], ring.at + r * ring.r, (b.z * cos(a) - b.x * sin(a)) * signf(ring.spin), r, k)
			pos = head.global_position; dir = -head.global_basis.z
		_open = lerpf(_open, open, 1.0 - exp(-delta * 7.0))
		if jaw: jaw.rotation.x = -_open * .75 - .04 * sin(t * 2.0)
		if throat: throat.global_transform = Transform3D(head.global_basis.orthonormalized(), head.global_position + head.global_basis.orthonormalized() * Vector3(0, -.3, -3.2) * big)
		if not ghost: _floor_fx()
	func _put(p: BossPart, at: Vector3, d: Vector3, u: Vector3, k: float) -> void:
		if d.length_squared() < .0001: d = -p.global_basis.z
		d = d.normalized()
		if absf(d.dot(u)) > .96: u = p.global_basis.y if absf(d.dot(p.global_basis.y)) < .96 else Vector3.RIGHT
		var b := Basis.looking_at(d, u); var o := p.global_basis.orthonormalized()
		p.global_transform = Transform3D(Basis(o.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), minf(1.0, k * .25 + .05))), p.global_position.lerp(at, k))
	func _floor_fx() -> void:           # breaking through the floor
		for i in range(-1, segs.size(), 7):
			var p: BossPart = head if i < 0 else segs[i]; var y := p.global_position.y; var up := y > 0.0
			if _was_up.has(i) and _was_up[i] != up and Vector2(p.global_position.x, p.global_position.z).length() < 72.0:
				var f := Vector3(p.global_position.x, .3, p.global_position.z); FX.explosion(f, boss.color, 7.0 if i < 0 else 3.5); FX.shake(.5 if i < 0 else .12, f)
				if i < 0: FX.ring(f, boss.color, 16.0); Audio.play("boss_slam", f)
			_was_up[i] = up

## Builds a snake of n segments. Materials: [armor, flesh, throat]
static func make(boss: Boss, n: int, big: float, mats: Array, solid := true) -> Snake:
	var s := Snake.new(); s.boss = boss; s.big = big
	var hs := SphereShape3D.new(); hs.radius = 4.2 * big; s.head = BossPart.make(boss, hs, false, Transform3D(Basis(), Vector3(0, .5, -1.5) * big)); s.head.size = 5.0 * big; s.head.mult = .8; boss.model.add_child(s.head)
	s.head.mesh = BossFX.inst(head(), mats[0], s.head); s.head.mesh.scale = Vector3.ONE * big * 1.3
	s.jaw = Node3D.new(); s.head.mesh.add_child(s.jaw); s.jaw.position = Vector3(0, -1.1, .2); BossFX.inst(jaw(), mats[0], s.jaw)
	var ts := SphereShape3D.new(); ts.radius = 2.4 * big; s.throat = BossPart.make(boss, ts, false); s.throat.size = 2.2 * big; s.throat.weak(2.2); boss.model.add_child(s.throat); s.throat.mesh = BossFX.inst(BossFX.ball(1.7, 20), mats[2], s.throat); s.throat.mesh.scale = Vector3(1, .8, 1.5) * big
	for i in n: s.segs.append(segment(boss, i, n, big, mats, solid))
	return s
static func segment(boss: Boss, i: int, n: int, big: float, mats: Array, solid := true) -> BossPart:
	var f := float(i) / n; var k := big * (lerpf(.86, 1.05, minf(1.0, f * 5.0)) if f < .2 else lerpf(1.05, .22, pow((f - .2) / .8, 1.5)))
	var c := CapsuleShape3D.new(); c.radius = 3.1 * k; c.height = maxf(6.6 * k, 6.3 * k); var p := BossPart.make(boss, c, solid, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)); p.size = 3.2 * k; p.index = i; p.set_meta("k", k); boss.model.add_child(p)
	var root := Node3D.new(); root.scale = Vector3(k, k, maxf(k, big * .5)); p.add_child(root); p.mesh = BossFX.inst(armor(), mats[0], root); p.set_i("phase", fmod(i * .17, 1.0))
	var fl := BossFX.inst(flesh(), mats[1], root); fl.set_instance_shader_parameter("phase", fmod(i * .17, 1.0)); p.set_meta("flesh", fl)
	if i % 2 == 0: var d := BossFX.inst(fin(i % 4 == 0), mats[0], root); p.set_meta("fin", d)
	return p
