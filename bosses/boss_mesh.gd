class_name BossMesh extends RefCounted
## Builds flat shaded, hard-edged meshes for shaders/armor.gdshader. Colors: r glow, g color a>b, b brightness, a neon edges (UV 0/1 = edge).
var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var t := PackedVector2Array()
var xf := Transform3D()       ## applied to everything that is added

func _tri(a: Vector3, b: Vector3, d: Vector3, col: Color, out: Vector3, ua: Vector2, ub: Vector2, ud: Vector2) -> void:
	var m := (b - a).cross(d - a)
	if m.length_squared() < 0.0000001: return
	m = m.normalized()
	if m.dot((a + b + d) / 3.0 - out) < 0.0: m = -m
	else:
		var s := b; b = d; d = s; var su := ub; ub = ud; ud = su     # Godot fronts are clockwise
	v.append_array([a, b, d]); n.append_array([m, m, m]); c.append_array([col, col, col]); t.append_array([ua, ub, ud])
## out: a point behind the surface, so that the normal looks away from it
func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, out: Vector3) -> void:
	a = xf * a; b = xf * b; d = xf * d; e = xf * e; out = xf * out
	_tri(a, b, d, col, out, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)); _tri(a, d, e, col, out, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1))
func tri(a: Vector3, b: Vector3, d: Vector3, col: Color, out: Vector3) -> void:
	_tri(xf * a, xf * b, xf * d, col, xf * out, Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1))
## Skin over rings of points (all the same size). cols: one color per gap between rings, or one for all
func loft(rings: Array, cols: Array, caps := true, skip := []) -> void:
	var mid := []
	for r in rings:
		var m := Vector3.ZERO
		for p in r: m += p
		mid.append(m / r.size())
	for i in rings.size() - 1:
		var a: Array = rings[i]; var b: Array = rings[i + 1]; var col: Color = cols[mini(i, cols.size() - 1)]
		for k in a.size():
			if k in skip: continue
			var l := (k + 1) % a.size(); quad(a[k], a[l], b[l], b[k], col, (mid[i] + mid[i + 1]) * 0.5)
	if caps:
		for e in [[0, 1], [rings.size() - 1, rings.size() - 2]]:
			var r: Array = rings[e[0]]
			for k in r.size(): tri(r[k], r[(k + 1) % r.size()], mid[e[0]], cols[mini(e[0], cols.size() - 1)], mid[e[1]])
## n-gon ring in the plane of z
static func ngon(sides: int, rx: float, ry: float, z: float, off := Vector3.ZERO, turn := 0.0) -> Array:
	var o := []
	for i in sides:
		var a := TAU * (i + turn) / sides; o.append(Vector3(cos(a) * rx, sin(a) * ry, z) + off)
	return o
## Tapering tube along points: horns, claws, tentacles
func horn(pts: Array, radii: Array, sides: int, cols: Array, flat := 1.0) -> void:
	var rings := []
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized(); var b := Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT); var r := []
		for k in sides:
			var a := TAU * (k + 0.5) / sides; r.append(pts[i] + b.x * cos(a) * radii[i] * flat + b.y * sin(a) * radii[i])
		rings.append(r)
	loft(rings, cols)
## Flat blade with a thick middle line: outline points in the plane spanned by the transform's x/y
func blade(outline: Array, thick: float, col: Color, tip_col := Color(-1, 0, 0)) -> void:
	var m := Vector3.ZERO
	for p in outline: m += Vector3(p.x, p.y, 0)
	m /= outline.size()
	for s in [1.0, -1.0]:
		var top := m + Vector3(0, 0, thick * s)
		for i in outline.size():
			var a := Vector3(outline[i].x, outline[i].y, 0); var b0: Vector2 = outline[(i + 1) % outline.size()]
			tri(a, Vector3(b0.x, b0.y, 0), top, tip_col if tip_col.r >= 0.0 and i % 2 == 0 else col, m - Vector3(0, 0, thick * s * 3.0))
## Long double pyramid
func crystal(x: Transform3D, sides: int, r: float, up: float, down: float, col: Color, tip: Color) -> void:
	var k := xf; xf = xf * x
	for i in sides:
		var a := TAU * i / sides; var b := TAU * (i + 1) / sides; var p := Vector3(cos(a) * r, 0, sin(a) * r); var q := Vector3(cos(b) * r, 0, sin(b) * r)
		tri(p, q, Vector3(0, up, 0), tip, Vector3.ZERO); tri(p, q, Vector3(0, -down, 0), col, Vector3.ZERO)
	xf = k
func box(x: Transform3D, s: Vector3, col: Color, bevel := 0.0) -> void:
	var k := xf; xf = xf * x; var h := s * 0.5; var w := h * (1.0 - bevel); var z := h.z
	var f := func(a: Vector3, zz: float) -> Array: return [Vector3(a.x, a.y, zz), Vector3(-a.x, a.y, zz), Vector3(-a.x, -a.y, zz), Vector3(a.x, -a.y, zz)]
	loft([f.call(w, -z), f.call(h, -z * (1.0 - bevel * 2.0)), f.call(h, z * (1.0 - bevel * 2.0)), f.call(w, z)] if bevel > 0.0 else [f.call(h, -z), f.call(h, z)], [col]); xf = k
## Faceted boulder. squash makes slabs; cut slices flat faces like broken stone
func rock(seed_: int, r: float, detail := 2, rough := 0.35, squash := Vector3.ONE, cuts := 5, col := Color(0, 0, .5, 0.25)) -> void:
	var g := RandomNumberGenerator.new(); g.seed = seed_; var no := FastNoiseLite.new(); no.seed = seed_; no.frequency = 0.9
	var planes := []
	for i in cuts: planes.append([Vector3(g.randfn(), g.randfn(), g.randfn()).normalized(), g.randf_range(0.5, 0.85)])
	var f := func(p: Vector3) -> Vector3:
		p = p.normalized(); var d := 1.0 + no.get_noise_3dv(p * 1.3) * rough * 2.0; var q := p * d
		for pl in planes:
			var o: float = q.dot(pl[0]) - pl[1]
			if o > 0.0: q -= pl[0] * o * 0.92
		return q * r * squash
	for tr in ico(detail): tri(f.call(tr[0]), f.call(tr[1]), f.call(tr[2]), col, Vector3.ZERO)
static func ico(detail: int) -> Array:
	var p := (1.0 + sqrt(5.0)) / 2.0; var q := [Vector3(-1, p, 0), Vector3(1, p, 0), Vector3(-1, -p, 0), Vector3(1, -p, 0), Vector3(0, -1, p), Vector3(0, 1, p), Vector3(0, -1, -p), Vector3(0, 1, -p), Vector3(p, 0, -1), Vector3(p, 0, 1), Vector3(-p, 0, -1), Vector3(-p, 0, 1)]
	var out := []
	for f in [[0,11,5],[0,5,1],[0,1,7],[0,7,10],[0,10,11],[1,5,9],[5,11,4],[11,10,2],[10,7,6],[7,1,8],[3,9,4],[3,4,2],[3,2,6],[3,6,8],[3,8,9],[4,9,5],[2,4,11],[6,2,10],[8,6,7],[9,8,1]]: out.append([q[f[0]].normalized(), q[f[1]].normalized(), q[f[2]].normalized()])
	for d in detail:
		var nx := []
		for f in out:
			var a: Vector3 = (f[0] + f[1]).normalized(); var b: Vector3 = (f[1] + f[2]).normalized(); var e: Vector3 = (f[2] + f[0]).normalized()
			nx.append_array([[f[0], a, e], [f[1], b, a], [f[2], e, b], [a, b, e]])
		out = nx
	return out
func commit() -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = t
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
