class_name WpnKit extends RefCounted
## Builds detailed meshes in code: turned parts (lathe), beveled plates (plate), cables (tube), ring pieces (arc), blades (loft).
## Forward is -Z. Vertex color red = 1 on bevels: the hull shader draws them as bright edges.
var v := PackedVector3Array()
var n := PackedVector3Array()
var uv := PackedVector2Array()
var c := PackedColorArray()

func tri(a: Vector3, b: Vector3, d: Vector3, edge := 0.0, ua := Vector2.ZERO, ub := Vector2.ZERO, ud := Vector2.ZERO) -> void:
	var nn := (d - a).cross(b - a)
	if nn.length_squared() < 1e-16: return
	nn = nn.normalized()
	v.append(a); v.append(b); v.append(d); uv.append(ua); uv.append(ub); uv.append(ud)
	for i in 3: n.append(nn); c.append(Color(edge, 0, 0))
func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, edge := 0.0, ua := Vector2.ZERO, ub := Vector2(1, 0), ud := Vector2(1, 1), ue := Vector2(0, 1)) -> void:
	tri(a, b, d, edge, ua, ub, ud); tri(a, d, e, edge, ua, ud, ue)
func quad_n(p: Array, nn: Array, uvs: Array, edge: float) -> void:      ## smooth normals
	var g: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]) + (p[3] - p[0]).cross(p[2] - p[0]); var order := [0, 1, 2, 0, 2, 3] if g.dot(nn[0] + nn[2]) >= 0.0 else [0, 2, 1, 0, 3, 2]
	for i in order: v.append(p[i]); n.append(nn[i]); uv.append(uvs[i]); c.append(Color(edge, 0, 0))
func mesh() -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

## Turned around Z. p: [forward, radius, forward, radius, ...]. smooth = round, otherwise facets (segs 4, 6, 8 look like cut metal). a0..a1 in turns
static func lathe(p: Array, segs := 24, smooth := true, a0 := 0.0, a1 := 1.0) -> ArrayMesh:
	var k := WpnKit.new(); var q := PackedVector2Array(); var l := 0.0
	for i in range(0, p.size(), 2): q.append(Vector2(p[i], p[i + 1]))
	for i in q.size() - 1: l += q[i].distance_to(q[i + 1])
	var at := 0.0
	for i in q.size() - 1:
		var s := q[i]; var e := q[i + 1]; var bl := s.distance_to(e); var edge := 1.0 if bl < 0.0125 and bl > 0.0 else 0.0
		var sl := (e - s).normalized(); var nr := sl.x; var nz := -sl.y      # outward normal of the band: radial, forward
		for j in segs:
			var t0 := lerpf(a0, a1, float(j) / segs) * TAU; var t1 := lerpf(a0, a1, float(j + 1) / segs) * TAU
			var d0 := Vector3(cos(t0), sin(t0), 0); var d1 := Vector3(cos(t1), sin(t1), 0)
			var A := d0 * s.y + Vector3(0, 0, -s.x); var B := d1 * s.y + Vector3(0, 0, -s.x); var C := d1 * e.y + Vector3(0, 0, -e.x); var D := d0 * e.y + Vector3(0, 0, -e.x)
			var u0 := float(j) / segs; var u1 := float(j + 1) / segs; var v0 := at / l; var v1 := (at + bl) / l
			var uvs := [Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)]
			if smooth: k.quad_n([A, B, C, D], [d0 * nr + Vector3(0, 0, -nz), d1 * nr + Vector3(0, 0, -nz), d1 * nr + Vector3(0, 0, -nz), d0 * nr + Vector3(0, 0, -nz)], uvs, edge)
			else:
				var dm := (d0 + d1).normalized(); var nm := (dm * nr + Vector3(0, 0, -nz)).normalized(); k.quad_n([A, B, C, D], [nm, nm, nm, nm], uvs, edge)
		at += bl
	return k.mesh()

## A piece of a ring around Z with beveled edges. Angles in turns
static func arc(r0: float, r1: float, depth: float, a0 := 0.0, a1 := 1.0, segs := 24, b := 0.006) -> ArrayMesh:
	var d := depth / 2; var p := [Vector2(-d, r0 + b), Vector2(-d, r1 - b), Vector2(-d + b, r1), Vector2(d - b, r1), Vector2(d, r1 - b), Vector2(d, r0 + b), Vector2(d - b, r0), Vector2(-d + b, r0)]
	var full := absf(a1 - a0) >= 0.999; var k := WpnKit.new()
	for i in 8:
		var s: Vector2 = p[i]; var e: Vector2 = p[(i + 1) % 8]; var edge := 1.0 if i % 2 == 1 else 0.0; var sl := (e - s).normalized()
		for j in segs:
			var t0 := lerpf(a0, a1, float(j) / segs) * TAU; var t1 := lerpf(a0, a1, float(j + 1) / segs) * TAU
			var d0 := Vector3(cos(t0), sin(t0), 0); var d1 := Vector3(cos(t1), sin(t1), 0); var zn := Vector3(0, 0, sl.y)
			k.quad_n([d0 * s.y + Vector3(0, 0, -s.x), d1 * s.y + Vector3(0, 0, -s.x), d1 * e.y + Vector3(0, 0, -e.x), d0 * e.y + Vector3(0, 0, -e.x)],
				[d0 * sl.x + zn, d1 * sl.x + zn, d1 * sl.x + zn, d0 * sl.x + zn], [Vector2(float(j) / segs, i / 8.0), Vector2(float(j + 1) / segs, i / 8.0), Vector2(float(j + 1) / segs, (i + 1) / 8.0), Vector2(float(j) / segs, (i + 1) / 8.0)], edge)
	if not full:
		for w in 2:
			var t := (a0 if w == 0 else a1) * TAU; var dd := Vector3(cos(t), sin(t), 0); var o := []
			for q: Vector2 in p: o.append(dd * q.y + Vector3(0, 0, -q.x))
			for i in range(1, 7):
				if w == 0: k.tri(o[0], o[i], o[i + 1], 1.0)
				else: k.tri(o[0], o[i + 1], o[i], 1.0)
	return k.mesh()

## A flat outline (forward, up) pulled out along X, with beveled rims. Any simple polygon, either direction
static func plate(pts: Array, width: float, bevel := 0.008) -> ArrayMesh:
	var q := PackedVector2Array()
	for i in range(0, pts.size(), 2): q.append(Vector2(pts[i], pts[i + 1]))
	if Geometry2D.is_polygon_clockwise(q): q.reverse()
	var m := q.size(); var ins := PackedVector2Array(); var h := width / 2
	for i in m:
		var d0 := (q[i] - q[(i + m - 1) % m]).normalized(); var d1 := (q[(i + 1) % m] - q[i]).normalized()
		var n0 := Vector2(-d0.y, d0.x); var n1 := Vector2(-d1.y, d1.x); var mi := (n0 + n1).normalized(); ins.append(q[i] + mi * bevel / maxf(0.35, mi.dot(n0)))
	if not Geometry2D.is_polygon_clockwise(q): pass
	var k := WpnKit.new(); var idx := Geometry2D.triangulate_polygon(ins)
	if idx.is_empty(): ins = q; idx = Geometry2D.triangulate_polygon(ins)
	var P := func(p: Vector2, x: float) -> Vector3: return Vector3(x, p.y, -p.x)
	for s in [1.0, -1.0]:
		for i in range(0, idx.size(), 3):
			var a: Vector3 = P.call(ins[idx[i]], h * s); var b: Vector3 = P.call(ins[idx[i + 1]], h * s); var d: Vector3 = P.call(ins[idx[i + 2]], h * s)
			k._facing(a, b, d, Vector3(s, 0, 0), 0.0)
		for i in m:
			var j := (i + 1) % m; var e := q[j] - q[i]; var out := Vector3(0, -e.x, -e.y)          # outward for a counterclockwise outline
			var a: Vector3 = P.call(ins[i], h * s); var b: Vector3 = P.call(ins[j], h * s); var d: Vector3 = P.call(q[j], (h - bevel) * s); var f: Vector3 = P.call(q[i], (h - bevel) * s)
			k._facing(a, b, d, out.normalized() + Vector3(s, 0, 0), 1.0); k._facing(a, d, f, out.normalized() + Vector3(s, 0, 0), 1.0)
	for i in m:
		var j := (i + 1) % m; var e := q[j] - q[i]; var out := Vector3(0, -e.x, -e.y)
		var a: Vector3 = P.call(q[i], h - bevel); var b: Vector3 = P.call(q[j], h - bevel); var d: Vector3 = P.call(q[j], bevel - h); var f: Vector3 = P.call(q[i], bevel - h)
		k._facing(a, b, d, out, 0.0); k._facing(a, d, f, out, 0.0)
	return k.mesh()
func _facing(a: Vector3, b: Vector3, d: Vector3, out: Vector3, edge: float) -> void:
	if (d - a).cross(b - a).dot(out) >= 0.0: tri(a, b, d, edge)
	else: tri(a, d, b, edge)

## A cable or pipe through points (smooth curve). r1: radius at the end
static func tube(pts: Array, r: float, segs := 8, r1 := -1.0, steps := 6) -> ArrayMesh:
	var k := WpnKit.new(); var path := PackedVector3Array()
	for i in pts.size() - 1:
		for s in steps: path.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], float(s) / steps))
	path.append(pts[-1]); var rings := []; var norms := []; var side := Vector3.ZERO; var m := path.size()
	for i in m:
		var d := (path[mini(i + 1, m - 1)] - path[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO: side = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		side = (side - d * side.dot(d)).normalized(); var u := side.cross(d); var ring := []; var nr := []; var rr := lerpf(r, r1 if r1 >= 0.0 else r, float(i) / (m - 1))
		for j in segs + 1: var a := TAU * j / segs; var o := side * cos(a) + u * sin(a); ring.append(path[i] + o * rr); nr.append(o)
		rings.append(ring); norms.append(nr)
	for i in m - 1:
		for j in segs:
			var t0 := float(i) / (m - 1); var t1 := float(i + 1) / (m - 1); var u0 := float(j) / segs; var u1 := float(j + 1) / segs
			k.quad_n([rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1]], [norms[i][j], norms[i + 1][j], norms[i + 1][j + 1], norms[i][j + 1]], [Vector2(u0, t0), Vector2(u0, t1), Vector2(u1, t1), Vector2(u1, t0)], 0.0)
	return k.mesh()

## Skin between cross sections (each an Array of Vector3 with the same size). edges: indexes of the sides that glow
static func loft(sections: Array, edges := [], flat := true) -> ArrayMesh:
	var k := WpnKit.new(); var mid := Vector3.ZERO; var m: int = sections[0].size(); var ns := sections.size()
	for s: int in ns - 1:
		mid = Vector3.ZERO
		for p: Vector3 in sections[s] + sections[s + 1]: mid += p / (m * 2.0)
		for i in m:
			var j := (i + 1) % m; var a: Vector3 = sections[s][i]; var b: Vector3 = sections[s][j]; var d: Vector3 = sections[s + 1][j]; var f: Vector3 = sections[s + 1][i]; var ed := 1.0 if i in edges else 0.0
			var t0 := float(s) / (ns - 1); var t1 := float(s + 1) / (ns - 1); var from := k.v.size()
			var out := (a + b + d + f) / 4.0 - mid
			k._facing(a, b, d, out, ed); k._facing(a, d, f, out, ed)
			for x in range(from, k.v.size()): k.uv[x] = Vector2(float(i) / m, t0 if k.v[x].is_equal_approx(a) or k.v[x].is_equal_approx(b) else t1)
	for w in 2:
		var s: Array = sections[0 if w == 0 else -1]; var other: Array = sections[1 if w == 0 else -2]; var out: Vector3 = s[0] - other[0]
		for i in range(1, m - 1): k._facing(s[0], s[i], s[i + 1], out, 0.0)
	return k.mesh()

## A cut crystal along Z
static func gem(r: float, front: float, back: float, segs := 6) -> ArrayMesh:
	return lathe([-back, 0.0, -back * 0.35, r * 0.8, 0.0, r, front * 0.45, r * 0.72, front, 0.0], segs, false)
static func ball(r: float, segs := 20) -> SphereMesh:
	var m := SphereMesh.new(); m.radius = r; m.height = r * 2; m.radial_segments = segs; m.rings = segs / 2; return m
static func torus(r: float, w: float, segs := 32) -> ArrayMesh:       ## around Z
	var p := []
	for i in 9: var a := TAU * i / 8.0; p.append(-cos(a) * w); p.append(r + sin(a) * w)
	return lathe(p, segs)
