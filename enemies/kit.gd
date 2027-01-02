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
var inked := false            ## painted bodies (skin.gdshader) instead of glass and neon
var metal := false
var smooth := false           ## round: muscles, skin, cloth
var _ink := Color.WHITE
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

## Solid paint for everything that follows. glow 1 is a lamp or an eye
func ink(c_: Color, smooth_ := false, metal_ := false, glow_ := 0.0) -> Kit:
	if glow_ <= 0.0: c_ = forged(c_)
	var q := c_.srgb_to_linear(); _ink = Color(q.r, q.g, q.b, glow_); inked = true; smooth = smooth_; metal = metal_; return self
## Every paint goes through the same forge: dark, heavy colors, so that the neon is what shines
static func forged(q: Color) -> Color: return Color.from_hsv(q.h, clampf(q.s * 1.08, 0, 1), q.v * lerpf(.62, .5, q.s)).lerp(Color(.07, .08, .13), .22)
## Light in the color of the enemy itself (elites and the RIVAL change it)
func neon(power := 1.0) -> Kit: ink(Color.BLACK, false, false, power); return self
static func painted(key: String, f: Callable) -> ArrayMesh:
	var m := made("ink:" + key, f); m.set_meta("ink", true); return m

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
	if inked:
		var f := _r.randf_range(.93, 1.07); col = Color(_ink.r * f, _ink.g * f, _ink.b * f, _ink.a)
		if metal: size.x = -size.x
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
	if smooth: _round(ls, rings); return self
	var rl := rails if not inked or sides < 6 else (1 | 1 << sides / 2)        # painted armor shows two long seams, not a wire cage
	for i in rings.size() - 1:
		var g: float = rings[i][3] if rings[i].size() > 3 else -1.0; var ref: Vector3 = (rings[i][0] + rings[i + 1][0]) * 0.5
		for k in sides:
			var j := (k + 1) % sides
			quad(ls[i][k], ls[i][j], ls[i + 1][j], ls[i + 1][k], ref, loops, bool(rl >> j & 1), loops, bool(rl >> k & 1), g)
	for e in [0, rings.size() - 1]:
		if maxf(rings[e][1], rings[e][2]) > 0.004: cap(ls[e], rings[1 if e == 0 else e - 1][0], rings[e][3] if rings[e].size() > 3 and e > 0 else -1.0)
	return self
## Smooth skin over rings
func _round(ls: Array[PackedVector3Array], rings: Array) -> void:
	var m := ls.size(); var s := ls[0].size(); var ns: Array[PackedVector3Array] = []
	for i in m:
		var o := PackedVector3Array()
		for k in s:
			var along: Vector3 = ls[mini(i + 1, m - 1)][k] - ls[maxi(i - 1, 0)][k]; var round_: Vector3 = ls[i][(k + 1) % s] - ls[i][posmod(k - 1, s)]
			if round_.length_squared() < 1e-9: var j := 1 if i == 0 else i - 1; round_ = ls[j][(k + 1) % s] - ls[j][posmod(k - 1, s)]; if rings[i][1] < .004 and i in [0, m - 1]: along = ls[1][k] - ls[0][k] if i == 0 else ls[i][k] - ls[i - 1][k]
			var q := along.cross(round_); var c0: Vector3 = (rings[0][0] + rings[m - 1][0]) * .5 if i in [0, m - 1] and rings[i][1] < .004 else rings[i][0]
			q = q.normalized() if q.length_squared() > 1e-12 else (ls[i][k] - c0).normalized()
			if i in [0, m - 1] and rings[i][1] < .004: q = ((rings[i][0] - rings[1 if i == 0 else i - 1][0]) as Vector3).normalized()
			elif q.dot(ls[i][k] - rings[i][0]) < 0.0: q = -q
			o.append(q)
		ns.append(o)
	for i in m - 1:
		for k in s:
			var j := (k + 1) % s
			if inked: quad(ls[i][k], ls[i][j], ls[i + 1][j], ls[i + 1][k], (rings[i][0] + rings[i + 1][0]) * .5, false, false, false, false); continue      # cut like a gem, no round toys
			_patch([ls[i][k], ls[i][j], ls[i + 1][j], ls[i + 1][k]], [ns[i][k], ns[i][j], ns[i + 1][j], ns[i + 1][k]])
	for e in [0, m - 1]:
		if maxf(rings[e][1], rings[e][2]) <= .004: continue
		var out: Vector3 = ((rings[e][0] - rings[1 if e == 0 else e - 1][0]) as Vector3).normalized()
		for k in s: _patch([ls[e][k], ls[e][(k + 1) % s], rings[e][0], rings[e][0]], [out, out, out, out])
func _patch(p: Array, q: Array) -> void:
	_patch1(p, q)
	if mirror: var f := Vector3(-1, 1, 1); _patch1(p.map(func(x): return x * f), q.map(func(x): return x * f))
func _patch1(p: Array, q: Array) -> void:
	var g: Vector3 = (p[2] - p[0]).cross(p[3] - p[1]); var flip := g.dot(q[0] + q[1] + q[2] + q[3]) < 0.0; var sz := Vector2(-9, 9) if metal else Vector2(9, 9)
	for i in ([0, 1, 2, 0, 2, 3] if flip else [0, 2, 1, 0, 3, 2]): v.append(p[i]); n.append(q[i]); c.append(_ink); u.append(Vector2(4, 4)); w.append(sz)
## Ellipsoid
func orb(at: Vector3, r: Vector3, rings := 8, sides := 12, b := Basis()) -> Kit:
	var s := []; var old := smooth; smooth = true
	for i in rings + 1: var a := PI * i / rings; s.append([at + b * (Vector3.BACK * -cos(a) * r.z), sin(a) * r.x, sin(a) * r.y])
	loft(s, sides, 0.0, b.y); smooth = old; return self
## Round limb from a to b
func tube_(a: Vector3, b: Vector3, r0: float, r1: float, bulge := 0.0, sides := 9, up := Vector3.UP) -> Kit:
	var d := b - a; var t := d.normalized(); var s := []; var old := smooth; smooth = true
	s.append([a - t * r0 * .55, 0.0, 0.0]); s.append([a - t * r0 * .38, r0 * .7, r0 * .7]); s.append([a, r0, r0]); s.append([a + d * .35, lerpf(r0, r1, .3) * (1.0 + bulge), lerpf(r0, r1, .3) * (1.0 + bulge)]); s.append([a + d * .7, lerpf(r0, r1, .7) * (1.0 + bulge * .4), lerpf(r0, r1, .7) * (1.0 + bulge * .4)])
	s.append([b, r1, r1]); s.append([b + t * r1 * .38, r1 * .7, r1 * .7]); s.append([b + t * r1 * .55, 0.0, 0.0])
	loft(s, sides, 0.0, up if absf(t.dot(up)) < .95 else Vector3.BACK); smooth = old; return self
## Block with beveled ends. size: full width, height, depth
func box(at: Vector3, sz: Vector3, bevel := .15, b := Basis(), top := 1.0) -> Kit:
	var h := sz * .5; var e := minf(minf(h.x, h.y), h.z) * 2.0 * bevel; var k := 1.41421; var old := smooth; smooth = false
	var f := func(z: float, i: float, t: float) -> Array: return [at + b * Vector3(0, 0, z), (h.x * t - i) * k, (h.y * t - i) * k]
	loft([f.call(h.z, e, 1.0), f.call(h.z - e, 0.0, 1.0), f.call(-h.z + e, 0.0, top), f.call(-h.z, e, top)], 4, .5, b.y); smooth = old; return self
## Cone, spike or horn
func spike(a: Vector3, b: Vector3, r: float, sides := 6, bend := Vector3.ZERO) -> Kit:
	var s := []
	for i in 5: var t := i / 4.0; s.append([a.lerp(b, t) + bend * t * t, r * (1.0 - t), r * (1.0 - t)])
	return loft(s, sides)
## Wheel or barrel along z
func drum(at: Vector3, r: float, depth: float, sides := 12, b := Basis(), hole := 0.0) -> Kit:
	var h := depth * .5; var x := minf(r, depth) * .14; loft([[at + b * Vector3(0, 0, h), r - x, r - x], [at + b * Vector3(0, 0, h - x), r, r], [at + b * Vector3(0, 0, -h + x), r, r], [at + b * Vector3(0, 0, -h), r - x, r - x]], sides, 0.0, b.y); return self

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
# ---- details that many bodies share
## Two slanted slits of light under a heavy brow. at: the right eye, tilt: how angry
func eyes(at: Vector3, sz: Vector3, tilt := .4, lid := Color("2a2f40"), turn := -.3) -> Kit:
	var m := mirror; mirror = true; var b := Basis(Vector3.UP, turn) * Basis(Vector3.BACK, tilt); neon(); box(at, sz, .25, b, .5)
	ink(lid, false, true); box(at + b * Vector3(sz.x * .08, sz.y * .95, -sz.z * .2), Vector3(sz.x * 1.35, sz.y * .8, sz.z * 2.0), .3, b); mirror = m; return self
## A reactor: a dark ring around a light, looking along dir
func core(at: Vector3, r: float, dir := Vector3.FORWARD, frame := Color("3a4054")) -> Kit:
	var m := mirror; mirror = absf(at.x) > .001 and m; var b := Basis.looking_at(dir, Vector3.UP if absf(dir.y) < .9 else Vector3.BACK); ink(frame, false, true); drum(at, r * 1.45, r * .7, 8, b); neon(); drum(at + dir * r * .3, r * .95, r * .3, 8, b); mirror = m; return self
## A row of fins or spikes from a to b, each pointing to out, the longest in the middle
func fins(a: Vector3, b: Vector3, out: Vector3, count: int, w: float, sweep := Vector3.ZERO) -> Kit:
	for i in count:
		var t := i / maxf(1.0, count - 1.0); var q := a.lerp(b, t); var l := .55 + .45 * sin(t * PI); blade([q - out * .1, q + out * l * .55 + sweep * .25, q + out * l + sweep], w, .3, Vector3.RIGHT if absf(out.normalized().x) < .7 else Vector3.UP, .9)
	return self
func horns(pts: Array, r: float) -> Kit:          ## a pair of curved horns, both sides
	var m := mirror; mirror = true; var s := []
	for i in pts.size(): var t := float(i) / (pts.size() - 1); s.append([pts[i], r * (1.0 - t), r * (1.0 - t)])
	loft(s, 6); mirror = m; return self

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
