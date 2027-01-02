class_name Leg extends RefCounted
## A two-bone leg with planted feet: the foot stays in the world until it is too far from its rest place, then it steps.
var hip := Vector3.ZERO        ## in the model
var rest := Vector3.ZERO       ## foot place in the model when standing
var l1 := 1.0
var l2 := 1.0
var pole := Vector3.UP         ## where the knee points, in the model
var upper: Node3D
var lower: Node3D
var foot := Vector3.ZERO       ## in the world
var group := 0                 ## legs of the same group step together
var stride := 0.9
var lift := 0.5
var time := 0.14
var _from := Vector3.ZERO
var _t := 1.0
var _set := false
var big := 1.0                 ## size of the meshes
var pinned := false            ## the owner places the foot itself
func moving() -> bool: return _t < 1.0

static func make(foe: Foe, hip_: Vector3, rest_: Vector3, a: float, b: float, r: float, style := 1, pole_ := Vector3.UP) -> Leg:
	var g := Leg.new(); g.hip = hip_; g.rest = rest_; g.l1 = a; g.l2 = b; g.pole = pole_
	g.upper = foe.part(foe.model, Kit.bone("u", a, r, 0), hip_); g.lower = foe.part(foe.model, Kit.bone("l", b, r * 0.85, style), hip_)
	foe.legs.append(g); return g
## With its own meshes (Rig, beasts)
static func own(foe: Foe, hip_: Vector3, rest_: Vector3, a: float, b: float, up: Mesh, low: Mesh, pole_ := Vector3.FORWARD) -> Leg:
	var g := Leg.new(); g.hip = hip_; g.rest = rest_; g.l1 = a; g.l2 = b; g.pole = pole_; g.upper = foe.part(foe.model, up, hip_); g.lower = foe.part(foe.model, low, hip_); foe.legs.append(g); return g
## inv: inverse of the model's transform. move: velocity. Returns true when the foot touches down
func step(foe: Foe, gt: Transform3D, inv: Transform3D, move: Vector3, delta: float, grounded: bool, can_start: bool) -> bool:
	var down := false
	if not pinned:
		var want := gt * rest
		if not _set: foot = want; _set = true
		if not grounded:
			foot = foot.lerp(gt * (rest * Vector3(0.8, 1, 0.8) + Vector3(0, 0.45 * (l1 + l2) * 0.5, 0.5)), 1.0 - exp(-delta * 14.0)); _t = 1.0
		elif _t < 1.0:
			_t = minf(1.0, _t + delta / time); var goal := want + move * time * 0.9
			foot = _from.lerp(goal, _t * _t * (3.0 - 2.0 * _t)) + foe.ground_up * sin(_t * PI) * lift; down = _t >= 1.0
		else:
			var far := (want + move * time * 0.5 - foot).length()
			if far > stride * 3.0: foot = want
			elif far > stride and can_start: _from = foot; _t = 0.0
	var t := inv * foot; var d := t - hip; var l := clampf(d.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.01); d = d.normalized()
	var ca := (l1 * l1 + l * l - l2 * l2) / (2.0 * l1 * l); var side := (pole - d * pole.dot(d)).normalized(); var knee := hip + d * (l1 * ca) + side * (l1 * sqrt(maxf(0.0, 1.0 - ca * ca)))
	var end := hip + d * l; var k1 := knee - hip; var k2 := end - knee
	upper.transform = Transform3D(Basis.looking_at(k1, pole if absf(k1.normalized().dot(pole.normalized())) < 0.99 else d).scaled(Vector3.ONE * big), hip)
	lower.transform = Transform3D(Basis.looking_at(k2, pole if absf(k2.normalized().dot(pole.normalized())) < 0.99 else d).scaled(Vector3.ONE * big), knee)
	return down
