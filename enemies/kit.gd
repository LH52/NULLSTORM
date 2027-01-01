class_name Kit extends RefCounted
## Builds the bodies of the enemies: faceted lofts and plates with per-facet data for shell.gdshader. Meshes are made once and shared.
static var _cache := {}
static var _mat := {}
var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var u := PackedVector2Array(); var w := PackedVector2Array()
# the brush
var glow := 0.0               ## 0 black glass .. 1 pure light
var line := 1.0               ## how bright the seams are
var tone := 1.0               ## brightness of the black
var alt := 0.0                ## 0 the enemy's color, 1 the second color
var mirror := false           ## also builds the other side (x)
var loops := true             ## seams around
var rails := -1               ## seams along: bit mask of the corners
var _r := RandomNumberGenerator.new()

static func made(key: String, f: Callable) -> ArrayMesh:
	if not _cache.has(key):
		var k := Kit.new(); k._r.seed = hash(key); f.call(k); _cache[key] = k.mesh()
	return _cache[key]
static func material(kind := "shell") -> ShaderMaterial:
	if not _mat.has(kind):
		var m := ShaderMaterial.new(); m.shader = load("res://enemies/%s.gdshader" % kind); _mat[kind] = m
	return _mat[kind]
func mesh() -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = w
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
func paint(glow_ := 0.0, line_ := 1.0, tone_ := 1.0, alt_ := 0.0) -> Kit:
	glow = glow_; line = line_; tone = tone_; alt = alt_; return self

## One facet. ref is a point inside the body, the facet looks away from it. ed: which edges get a seam (ab, bc, cd, da)
func quad(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, ref: Vector3, ab := true, bc := true, cd := true, da := true, g := -1.0) -> void:
	_quad(a, b, cc, d, ref, ab, bc, cd, da, g)
	if mirror:
		var m := Vector3(-1, 1, 1); _quad(a * m, b * m, cc * m, d * m, ref * m, ab, bc, cd, da, g)
func _quad(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, ref: Vector3, ab: bool, bc: bool, cd: bool, da: bool, g: float) -> void:
	var nn := (cc - a).cross(d - b); if nn.length_squared() < 1e-10: return
	nn = nn.normalized(); var flip := nn.dot((a + b + cc + d) * 0.25 - ref) < 0.0
	if flip: nn = -nn
	var su := maxf((b - a).length(), (cc - d).length()); var sv := maxf((d - a).length(), (cc - b).length())
	var x0 := 0.0 if da else 9.0; var x1 := 0.0 if bc else 9.0; var y0 := 0.0 if ab else 9.0; var y1 := 0.0 if cd else 9.0
	var size := Vector2(x0 + su + x1, y0 + sv + y1); var col := Color(glow if g < 0.0 else g, line, tone * _r.randf_range(0.65, 1.35), alt)
	var p := [a, b, cc, d]; var q := [Vector2(x0, y0), Vector2(x0 + su, y0), Vector2(x0 + su, y0 + sv), Vector2(x0, y0 + sv)]
	# Godot wants clockwise front faces
	for i in ([0, 1, 2, 0, 2, 3] if flip else [0, 2, 1, 0, 3, 2]):
		v.append(p[i]); n.append(nn); c.append(col); u.append(q[i]); w.append(size)
## Flat cap over a loop of points
func cap(loop: PackedVector3Array, ref: Vector3, g := -1.0) -> void:
	var m := Vector3.ZERO
	for p in loop: m += p
	m /= loop.size()
	for i in loop.size():
		var a := loop[i]; var b := loop[(i + 1) % loop.size()]; quad(a, b, m, m, ref, loops, false, false, false, g)
## A tube with any cross section. rings: [position, half width, half height, (glow of the band that starts here)]. side_up: where the section's "height" points
func loft(rings: Array, sides := 6, phase := 0.0, side_up := Vector3.UP) -> Kit:
	var ls: Array[PackedVector3Array] = []
	for i in rings.size():
		var r: Array = rings[i]; var t: Vector3 = (rings[mini(i + 1, rings.size() - 1)][0] - rings[maxi(i - 1, 0)][0])
		t = t.normalized() if t.length() > 0.0001 else Vector3.FORWARD
		var s := t.cross(side_up); s = s.normalized() if s.length() > 0.01 else t.cross(Vector3.BACK if absf(t.z) < 0.9 else Vector3.RIGHT).normalized()
		var h := s.cross(t); var l := PackedVector3Array()
		for k in sides:
			var a := TAU * (k + phase) / sides; l.append(r[0] + s * cos(a) * r[1] + h * sin(a) * r[2])
		ls.append(l)
	for i in rings.size() - 1:
		var g: float = rings[i][3] if rings[i].size() > 3 else -1.0; var ref: Vector3 = (rings[i][0] + rings[i + 1][0]) * 0.5
		for k in sides:
			var j := (k + 1) % sides
			quad(ls[i][k], ls[i][j], ls[i + 1][j], ls[i + 1][k], ref, loops, bool(rails >> j & 1), loops, bool(rails >> k & 1), g)
	for e in [0, rings.size() - 1]:
		if maxf(rings[e][1], rings[e][2]) > 0.004: cap(ls[e], rings[1 if e == 0 else e - 1][0], rings[e][3] if rings[e].size() > 3 and e > 0 else -1.0)
	return self
## Curved blade or horn through points, widest at the root. thin: thickness / width
func blade(pts: Array, width: float, thin := 0.25, flat := Vector3.UP, root := 0.6) -> Kit:
	var r := []; var m := pts.size() - 1; var old := rails; rails = 5
	for i in pts.size():
		var t := float(i) / m; var k := lerpf(root, 1.0, t / 0.25) if t < 0.25 else 1.0 - pow((t - 0.25) / 0.75, 1.6)
		r.append([pts[i], width * k, width * thin * k])
	var ol := loops; loops = false; loft(r, 4, 0.0, flat); rails = old; loops = ol; return self
## Armor plate: a flat outline (x right, y up) pushed along z, with a beveled front
func plate(outline: Array, thick: float, bevel: float, at := Transform3D()) -> Kit:
	var m := Vector2.ZERO
	for p in outline: m += p
	m /= outline.size()
	var back := PackedVector3Array(); var mid := PackedVector3Array(); var front := PackedVector3Array()
	for p: Vector2 in outline:
		var q := m + (p - m) * (1.0 - bevel); back.append(at * Vector3(p.x, p.y, thick * 0.5)); mid.append(at * Vector3(p.x, p.y, -thick * 0.1)); front.append(at * Vector3(q.x, q.y, -thick * 0.5))
	var ref := at * Vector3(m.x, m.y, 0)
	for i in outline.size():
		var j := (i + 1) % outline.size()
		quad(back[i], back[j], mid[j], mid[i], ref, false, false, true, false); quad(mid[i], mid[j], front[j], front[i], ref, true, false, true, false)
	cap(front, ref); var l := loops; loops = false; cap(back, ref); loops = l; return self
## Part of a ring around axis y of at. wide: radial half size, high: half size along the axis
func arc(r: float, wide: float, high: float, from := 0.0, to := TAU, steps := 24, at := Transform3D(), taper := false) -> Kit:
	var s := []
	for i in steps + 1:
		var t := float(i) / steps; var a := lerpf(from, to, t); var k := sin(t * PI) * 0.92 + 0.08 if taper else 1.0
		s.append([at * (Vector3(cos(a), 0, sin(a)) * r), wide * k * 1.414, high * k * 1.414])
	var l := loops; loops = false; loft(s, 4, 0.5, at.basis.y); loops = l; return self
func gem(at: Vector3, size: Vector3, sides := 6, up := Vector3.UP) -> Kit:
	var d := up.normalized() * size.y; return loft([[at - d, 0.0, 0.0], [at - d * 0.15, size.x, size.z], [at + d * 0.25, size.x * 0.85, size.z * 0.85], [at + d, 0.0, 0.0]], sides, 0.5, Vector3.BACK if absf(up.normalized().z) < 0.9 else Vector3.UP)
func ball(at: Vector3, r: float, rings := 5, sides := 10) -> Kit:
	var s := []
	for i in rings + 1: var a := PI * i / rings; s.append([at + Vector3.UP * -cos(a) * r, sin(a) * r, sin(a) * r])
	return loft(s, sides, 0.0, Vector3.BACK)
## One bone of a limb, along -z, from the joint at the origin
static func bone(key: String, length: float, r: float, style := 0) -> ArrayMesh:
	return made("bone%s%.2f%.2f%d" % [key, length, r, style], func(k: Kit):
		k.loops = false
		if style == 0:      # thigh: swollen armor that leaves the joint visible
			k.paint(0.0, 0.0, 0.7); k.loft([[Vector3.ZERO, r * .5, r * .5], [Vector3(0, 0, -length), r * .35, r * .35]], 6)
			k.rails = 2; k.paint(0, 1); k.loft([[Vector3(0, r * .1, -length * .06), r * .5, r * .5], [Vector3(0, r * .3, -length * .28), r * .95, r * 1.15], [Vector3(0, r * .2, -length * .62), r * .8, r * .85], [Vector3(0, r * .05, -length * .93), r * .45, r * .45]], 6, 0.5)
			k.paint(1.0, 0); k.ball(Vector3(0, 0, -length), r * .42, 4, 6)
		elif style == 1:    # shin: a blade that ends in a point
			k.rails = 5; k.paint(0, 1); k.loft([[Vector3(0, 0, r * .6), r * .25, r * .35], [Vector3(0, r * .35, -length * .12), r * .62, r * .85], [Vector3(0, r * .2, -length * .5), r * .42, r * .6], [Vector3(0, 0, -length), 0.0, 0.0]], 4, 0.0)
			k.paint(1.0, 0); k.loft([[Vector3(0, r * .75, -length * .2), .0, .0], [Vector3(0, r * .78, -length * .3), r * .16, r * .2], [Vector3(0, r * .4, -length * .62), .0, .0]], 4)
		else:               # heavy shin with a wide foot
			k.rails = 2; k.paint(0, 1); k.loft([[Vector3.ZERO, r * .5, r * .5], [Vector3(0, r * .1, -length * .2), r * .95, r * 1.05], [Vector3(0, 0, -length * .7), r * .75, r * .75], [Vector3(0, 0, -length * .8), r * .5, r * .5]], 6, 0.5)
			k.rails = -1; k.loft([[Vector3(0, 0, -length * .76), r * .8, r * .8], [Vector3(0, 0, -length), r * 1.5, r * 1.5]], 6, 0.5)
			k.paint(1.0, 0); k.loft([[Vector3(0, 0, -length * .7), r * .62, r * .62], [Vector3(0, 0, -length * .77), r * .62, r * .62]], 6, 0.5))
static func tube(radius: float, tip := 0.1, sides := 7, steps := 14) -> ArrayMesh:       ## for cord.gdshader
	var key := "tube%.3f%.2f%d" % [radius, tip, sides]
	if _cache.has(key): return _cache[key]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps:
		for k in sides:
			for q in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
				var t := float(i + q[0]) / steps; var a: float = TAU * (k + q[1]) / sides; var r := radius * lerpf(1.0, tip, pow(t, 0.8)); var d := Vector3(cos(a), sin(a), 0)
				st.set_normal(d); st.add_vertex(d * r + Vector3(0, 0, t))
	_cache[key] = st.commit(); return _cache[key]
static func quad_mesh() -> Mesh:
	if not _cache.has("quad"): _cache["quad"] = QuadMesh.new()
	return _cache["quad"]
static func beam_mesh() -> Mesh:
	if not _cache.has("beam"):
		var m := CylinderMesh.new(); m.top_radius = 1.0; m.bottom_radius = 1.0; m.height = 1.0; m.radial_segments = 8; m.rings = 0; m.cap_top = false; m.cap_bottom = false
		var a := m.get_mesh_arrays(); var b := Basis(Vector3.RIGHT, -PI / 2)
		for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
			var p: PackedVector3Array = a[k]
			for i in p.size(): p[i] = b * p[i] - (Vector3(0, 0, 0.5) if k == Mesh.ARRAY_VERTEX else Vector3.ZERO)
			a[k] = p
		a[Mesh.ARRAY_TANGENT] = null
		var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); _cache["beam"] = am
	return _cache["beam"]
