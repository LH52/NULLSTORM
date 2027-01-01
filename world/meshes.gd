class_name WorldMeshes
## Meshes and shared resources of the world, made once per session. UV2.x tells the shaders the face type: 0 box, 1 cap of a prism, 2 side of a prism (UV2.y = shape factor).
static var _m := {}
static var _noise: ImageTexture
static var _task := -1
static var _moon_arrays: Array = []
static var _mutex := Mutex.new()

static func get_mesh(id: String) -> Mesh:
	if _m.has(id): return _m[id]
	var m: Mesh
	match id:
		"box": m = _box()
		"hex": m = prism(6, 1.0)
		"oct": m = prism(8, 1.0)
		"round": m = prism(20, 1.0)
		"tri": m = prism(3, 1.0)
		"hexcone": m = prism(6, 0.42)
		"roundcone": m = prism(20, 0.3)
		"spike": m = prism(5, 0.0)
		"rock": m = rock(2, 0.36, 5)
		"rock2": m = rock(1, 0.3, 9)
		"crag": m = crag(11)
		"shard": m = shard()
		"ball": m = _sphere(40, 24)
		"blob": m = _sphere(64, 40)
		"quad":
			var q := QuadMesh.new(); q.size = Vector2.ONE; m = q
		"streak":
			var q := QuadMesh.new(); q.size = Vector2(1, 1); m = q
		"gem":
			var s := SphereMesh.new(); s.radius = 0.5; s.height = 1.3; s.radial_segments = 4; s.rings = 1; m = s
		"tube":
			var c := CylinderMesh.new(); c.top_radius = 0.5; c.bottom_radius = 0.5; c.height = 1.0; c.cap_top = false; c.cap_bottom = false; c.radial_segments = 24; c.rings = 0; m = c
		"torus":
			var t := TorusMesh.new(); t.inner_radius = 0.92; t.outer_radius = 1.0; t.rings = 48; t.ring_segments = 8; m = t
		"whale": m = whale()
		"moon": m = moon()
	_m[id] = m
	return m

static func _commit(v: PackedVector3Array, n: PackedVector3Array, u: PackedVector2Array, u2: PackedVector2Array, ix := PackedInt32Array()) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = u2
	if ix.size() > 0: a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
static func _box() -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array()
	for ax in 3:
		for s: float in [-1.0, 1.0]:
			var nn := Vector3.ZERO; nn[ax] = s; var a := Vector3.ZERO; a[(ax + 1) % 3] = 1.0; var b := nn.cross(a)
			var q := [nn - a - b, nn - a + b, nn + a + b, nn + a - b]
			for i: int in [0, 1, 2, 0, 2, 3]: v.append(q[i] * 0.5); n.append(nn); u.append(Vector2(float(i > 1), float(i == 1 or i == 2))); u2.append(Vector2.ZERO)
	return _commit(v, n, u, u2)
## Prism with circumradius 0.5 and height 1. bottom: how wide the lower end is. Flat sides look along +X/-X for six sides turned by half a step
static func prism(sides: int, bottom: float) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array(); var c := cos(PI / sides); var sn := sin(PI / sides)
	for i in sides:
		var a := TAU * i / sides; var b := TAU * (i + 1) / sides; var p := Vector3(cos(a), 0, sin(a)) * 0.5; var q := Vector3(cos(b), 0, sin(b)) * 0.5; var h := Vector3(0, 0.5, 0)
		for k: Array in [[h, 0.0], [p + h, 0.0], [q + h, 0.0]]: v.append(k[0]); n.append(Vector3.UP); u.append(Vector2(1.0 if k[0] == h else 0.0, 0)); u2.append(Vector2(1, c))
		if bottom > 0.0:
			for k: Vector3 in [-h, q * bottom - h, p * bottom - h]: v.append(k); n.append(Vector3.DOWN); u.append(Vector2(1.0 if k == -h else 0.0, 0)); u2.append(Vector2(1, c * bottom))
		var mid := (p + q).normalized(); var nn := (mid + Vector3.UP * -0.5 * (1.0 - bottom)).normalized()
		for k: Array in [[p + h, -1], [p * bottom - h, -1], [q * bottom - h, 1], [p + h, -1], [q * bottom - h, 1], [q + h, 1]]: v.append(k[0]); n.append(nn); u.append(Vector2(k[1], 0)); u2.append(Vector2(2, sn))
	# Godot wants clockwise front faces
	for i in range(0, v.size(), 3):
		if (v[i + 1] - v[i]).cross(v[i + 2] - v[i]).dot(n[i]) > 0.0:
			var t := v[i + 1]; v[i + 1] = v[i + 2]; v[i + 2] = t; var w := u[i + 1]; u[i + 1] = u[i + 2]; u[i + 2] = w
	return _commit(v, n, u, u2)
static func ico(level: int) -> Array:          # [verts, tris]
	var t := (1.0 + sqrt(5.0)) / 2.0
	var v: Array[Vector3] = []
	for p in [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]: v.append(p.normalized())
	var f := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	for l in level:
		var nf := []; var mid := {}
		for i in range(0, f.size(), 3):
			var m := []
			for e in 3:
				var a: int = f[i + e]; var b: int = f[i + (e + 1) % 3]; var key := mini(a, b) * 100000 + maxi(a, b)
				if not mid.has(key): mid[key] = v.size(); v.append(((v[a] + v[b]) * 0.5).normalized())
				m.append(mid[key])
			nf.append_array([f[i], m[0], m[2], f[i + 1], m[1], m[0], f[i + 2], m[2], m[1], m[0], m[1], m[2]])
		f = nf
	return [v, f]
static func _flat(v: Array[Vector3], f: Array) -> ArrayMesh:
	var pv := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array()
	for i in range(0, f.size(), 3):
		var a := v[f[i]]; var b := v[f[i + 1]]; var c := v[f[i + 2]]; var nn := (b - a).cross(c - a).normalized()
		if nn.dot(a + b + c) < 0.0: nn = -nn
		else: var t := b; b = c; c = t
		for k in [a, b, c]: pv.append(k); n.append(nn); u.append(Vector2(1, 0)); u2.append(Vector2(1, 1))
	return _commit(pv, n, u, u2)
## Lumpy stone with radius about 0.5
static func rock(level: int, rough: float, seed_: int) -> ArrayMesh:
	var g := ico(level); var v: Array[Vector3] = g[0]; var fn := FastNoiseLite.new(); fn.seed = seed_; fn.frequency = 0.9; fn.fractal_octaves = 3
	for i in v.size(): v[i] *= 0.5 * (1.0 + rough * 1.6 * fn.get_noise_3dv(v[i]) + rough * 0.5 * absf(fn.get_noise_3dv(v[i] * 3.0)))
	return _flat(v, g[1])
## The torn underside of a floating island: round and flat on top (y 0.5, radius 0.5), ragged point below
static func crag(seed_: int) -> ArrayMesh:
	var fn := FastNoiseLite.new(); fn.seed = seed_; fn.frequency = 1.6; var v: Array[Vector3] = []; var f := []; var S := 18; var R := 6
	for r in R + 1:
		var t := float(r) / R; var w := 0.5 * (1.0 - pow(t, 1.35) * 0.93)
		for s in S:
			var a := TAU * s / S; var d := Vector3(cos(a), 0, sin(a)); var k := 1.0 + (0.0 if r == 0 else (fn.get_noise_3d(d.x * 1.4, t * 2.4, d.z * 1.4) * 0.75))
			v.append(d * w * k + Vector3(0, 0.5 - t + (0.0 if r == 0 else fn.get_noise_3d(d.x * 3.0, t * 5.0 + 9.0, d.z * 3.0) * 0.14), 0))
	for r in R:
		for s in S:
			var a := r * S + s; var b := r * S + (s + 1) % S; f.append_array([a, b, a + S, b, b + S, a + S])
	return _flat(v, f)
static func shard() -> ArrayMesh:             # a broken blade
	var v: Array[Vector3] = [Vector3(0.05, 0.5, 0), Vector3(0.28, 0.1, 0.12), Vector3(-0.06, 0.02, 0.24), Vector3(-0.3, 0.14, -0.04), Vector3(0.02, 0.08, -0.22), Vector3(-0.04, -0.5, 0.03)]
	return _flat(v, [0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 1, 5, 2, 1, 5, 3, 2, 5, 4, 3, 5, 1, 4])
static func _sphere(a: int, b: int) -> Mesh:
	var s := SphereMesh.new(); s.radius = 0.5; s.height = 1.0; s.radial_segments = a; s.rings = b; return s
static func whale() -> ArrayMesh:              # nose at -Z, length 1
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array(); var ix := PackedInt32Array(); var L := 44; var S := 20
	for i in L + 1:
		var t := float(i) / L; var w := 0.115 * pow(sin(PI * pow(t, 0.62)), 0.75) * (1.0 - t * 0.35) + 0.006; var h := w * (0.95 - 0.25 * t)
		for s in S + 1:
			var a := TAU * s / S; var d := Vector3(cos(a), sin(a), 0); var y := d.y * h * (1.0 if d.y > 0 else 1.15 + 0.25 * smoothstep(0.5, 0.1, t))
			v.append(Vector3(d.x * w, y, t - 0.5)); n.append(d); u.append(Vector2(t, float(s) / S)); u2.append(Vector2.ZERO)
	for i in L:
		for s in S:
			var a := i * (S + 1) + s; ix.append_array([a, a + 1, a + S + 1, a + 1, a + S + 2, a + S + 1])
	# fins: [root z, root x, length, width, back sweep, y, flaps]
	for f: Array in [[-0.18, 0.09, 0.26, 0.11, 0.20, -0.03, 1.0], [0.46, 0.0, 0.17, 0.10, 0.12, 0.0, 0.5]]:
		for side: float in [-1.0, 1.0]:
			var b := v.size(); var K := 8
			for i in K + 1:
				var t := float(i) / K; var ww: float = f[3] * (1.0 - t * t) * (0.6 + 0.4 * sin(PI * minf(1.0, t + 0.3))) + 0.004
				for e in 2:
					v.append(Vector3(side * (f[1] * 0.7 + f[2] * t), f[5] + 0.02 * sin(t * PI), f[0] + f[4] * t * t + (e - 0.5) * ww)); n.append(Vector3(0.0, 0.35 + 0.6 * absf(e - 0.5), e - 0.5).normalized()); u.append(Vector2(f[0] + 0.5 + t * 0.1, e)); u2.append(Vector2(f[6], t))
			for i in K: ix.append_array([b + i * 2, b + i * 2 + 1, b + i * 2 + 2, b + i * 2 + 1, b + i * 2 + 3, b + i * 2 + 2])
	return _commit(v, n, u, u2, ix)

# ---- the broken moon: a sphere cut into pieces with walls of molten stone. Computed on a worker thread
static func _moon_make() -> void:
	var g := ico(4); var v: Array[Vector3] = g[0]; var f: Array = g[1]; var r := RandomNumberGenerator.new(); r.seed = 4; var seeds: Array[Vector3] = []; var fn := FastNoiseLite.new(); fn.seed = 3; fn.frequency = 1.3
	for i in 34: seeds.append(Vector3(r.randfn(), r.randfn(), r.randfn()).normalized())
	var ids := PackedInt32Array(); var wob: Array[Vector3] = []
	for p in v: wob.append((p + Vector3(fn.get_noise_3dv(p * 2.0), fn.get_noise_3dv(p * 2.0 + Vector3.ONE * 9), fn.get_noise_3dv(p * 2.0 - Vector3.ONE * 7)) * 0.3).normalized())
	for i in range(0, f.size(), 3):
		var c := wob[f[i]] + wob[f[i + 1]] + wob[f[i + 2]]; var best := 0; var bd := -9.0
		for s in seeds.size():
			var d := c.dot(seeds[s])
			if d > bd: bd = d; best = s
		ids.append(best)
	var edge := {}
	for t in ids.size():
		for e in 3:
			var a: int = f[t * 3 + e]; var b: int = f[t * 3 + (e + 1) % 3]; edge[a * 100000 + b] = ids[t]
	for i in v.size(): v[i] *= 1.0 + 0.02 * fn.get_noise_3dv(v[i] * 3.0)
	var pv := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array(); var cc := PackedFloat32Array()
	for t in ids.size():
		var s := seeds[ids[t]]; var rnd := fposmod(ids[t] * 0.618, 1.0); var core := s * (0.18 + 0.3 * rnd)
		for e in 3: var p := v[f[t * 3 + e]]; pv.append(p); n.append(p.normalized()); u.append(Vector2.ZERO); u2.append(Vector2.ZERO)
		for k in 3: cc.append_array([s.x * 0.7, s.y * 0.7, s.z * 0.7, rnd])
		for e in 3:
			var a: int = f[t * 3 + e]; var b: int = f[t * 3 + (e + 1) % 3]
			if edge.get(b * 100000 + a, -1) == ids[t]: continue
			var pa := v[a]; var pb := v[b]; var ma := pa.lerp(core, 0.45); var mb := pb.lerp(core, 0.45); var nn := (pb - pa).cross(core - pa).normalized()
			for k: Array in [[pa, 0.02], [pb, 0.02], [mb, 0.5], [pa, 0.02], [mb, 0.5], [ma, 0.5], [ma, 0.5], [mb, 0.5], [core, 1.0]]:
				pv.append(k[0]); n.append(nn); u.append(Vector2.ZERO); u2.append(Vector2(k[1], 0)); cc.append_array([s.x * 0.7, s.y * 0.7, s.z * 0.7, rnd])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = pv; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = u2; a[Mesh.ARRAY_CUSTOM0] = cc
	_mutex.lock(); _moon_arrays = a; _mutex.unlock()
static func moon() -> ArrayMesh:
	_wait(); var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _moon_arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); return m

# ---- one noise texture for everything: r soft clouds, g distance to cracks, b fine grain
static var _img: Image
static func _prepare() -> void:
	var a := FastNoiseLite.new(); a.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; a.seed = 1; a.frequency = 0.016; a.fractal_octaves = 5
	var b := FastNoiseLite.new(); b.noise_type = FastNoiseLite.TYPE_CELLULAR; b.seed = 2; b.frequency = 0.028; b.fractal_type = FastNoiseLite.FRACTAL_NONE; b.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB; b.domain_warp_enabled = true; b.domain_warp_amplitude = 12.0; b.domain_warp_frequency = 0.02
	var c := FastNoiseLite.new(); c.seed = 3; c.frequency = 0.09; c.fractal_octaves = 3
	var S := 256; var ia := a.get_seamless_image(S, S); var ib := b.get_seamless_image(S, S, false, false, 0.15, true); var ic := c.get_seamless_image(S, S)
	for i in [ia, ib, ic]: i.convert(Image.FORMAT_L8)
	var da := ia.get_data(); var db := ib.get_data(); var dc := ic.get_data(); var o := PackedByteArray(); o.resize(S * S * 4)
	for i in S * S: o[i * 4] = da[i]; o[i * 4 + 1] = db[i]; o[i * 4 + 2] = dc[i]; o[i * 4 + 3] = 255
	var im := Image.create_from_data(S, S, false, Image.FORMAT_RGBA8, o); im.generate_mipmaps(); _img = im
	_moon_make()
static var _vol: ImageTexture3D
static func volume() -> ImageTexture3D:       ## random values for smooth 3D noise in the shaders
	if _vol == null:
		var r := RandomNumberGenerator.new(); r.seed = 9; var l: Array[Image] = []
		for z in 32:
			var d := PackedByteArray(); d.resize(1024)
			for i in 1024: d[i] = r.randi() & 255
			l.append(Image.create_from_data(32, 32, false, Image.FORMAT_R8, d))
		_vol = ImageTexture3D.new(); _vol.create(Image.FORMAT_R8, 32, 32, 32, false, l)
	return _vol
## Starts the slow work in the background. Call it early
static func warm() -> void:
	if _task == -1: _task = WorkerThreadPool.add_task(_prepare, true, "world meshes")
static func _wait() -> void:
	warm()
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task); _task = -2
static func noise() -> ImageTexture:
	if _noise == null: _wait(); _noise = ImageTexture.create_from_image(_img)
	return _noise
