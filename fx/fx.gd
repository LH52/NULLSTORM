extends Node
## All effects of NULLSTORM. Fire-and-forget, safe to call hundreds of times per second.
## How it works: each kind of effect is one MultiMesh used as a ring buffer. A call only writes one instance (where, when, color, seed);
## the shaders in fx/shaders animate it from its birth time. So nothing is moved by script, and no node is made while playing.

class Pool:
	var mm := MultiMesh.new(); var node := MultiMeshInstance3D.new(); var mat := ShaderMaterial.new(); var size := 0; var head := 0; var until := -1.0
	func put(p: Vector3, a: Vector3, b: Vector3, c: Vector3, col: Color, birth: float, life: float, seed_: float, kind: float) -> int:
		var i := head; head = i + 1 if i + 1 < size else 0
		mm.set_instance_transform(i, Transform3D(Basis(a, b, c), p)); mm.set_instance_color(i, col); mm.set_instance_custom_data(i, Color(birth, life, seed_, kind))
		if birth + life > until:
			until = birth + life
			if not node.visible: node.visible = true
		return i

## The black hole's node. Move it freely; the picture follows smoothly
class Hole extends Node3D:
	var mesh := MeshInstance3D.new(); var age := 0.0; var life := 0.0; var radius := 1.0
	func _init(mat: Material) -> void:
		var q := QuadMesh.new(); q.size = Vector2.ONE; mesh.mesh = q; mesh.material_override = mat; mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mesh.top_level = true; mesh.custom_aabb = AABB(Vector3.ONE * -60, Vector3.ONE * 120); add_child(mesh); visible = false
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	func step(d: float) -> void:
		age += d
		if age >= life: visible = false; return
		mesh.global_position = mesh.global_position.lerp(global_position, 1.0 - exp(-d * 24.0)) if mesh.global_position.distance_squared_to(global_position) < 100.0 else global_position
		var i := minf(1.0, age / 0.35); var o := clampf((life - age) / 0.25, 0.0, 1.0); var grow := 1.0 - pow(1.0 - i, 3.0) + sin(i * PI) * 0.25
		mesh.set_instance_shader_parameter("power", maxf(0.001, grow * o * (1.0 + sin(age * 7.0) * 0.03)))

const ELEMENTS := {"fire": Color(1, .36, .06), "ice": Color(.35, .8, 1), "shock": Color(1, .85, .2), "void": Color(.62, .16, 1)}
const ELEMENT_KIND := {"": 0, "fire": 1, "ice": 2, "shock": 3, "void": 4}
const BIG := 48        ## sparks in a large burst
const SMALL := 14
var now := 10.0                    ## world clock: slows down with slow motion, stops in pause
var root: Node3D
var _pools: Array[Pool] = []
var _spr: Pool; var _ball: Pool; var _bub: Pool; var _ring: Pool; var _spark: Pool; var _spark_s: Pool; var _shard: Pool; var _beam: Pool; var _bolt: Pool; var _wall: Pool; var _tear: Pool; var _dec: Pool; var _num: Pool
var _noise_a: ImageTexture; var _noise_b: ImageTexture
var _cam: Camera3D; var _cam_pos := Vector3.ZERO
var _busy := 0.0                   ## how much was drawn lately: above 1 the extras are left out
var _dly := 0.0                    ## delay for the next instances (big deaths come in stages)
var _rays := 0
var _q := 2; var _flash_set := 1.0; var _shake_set := 1.0; var _numbers := true; var _lines_on := true; var _blur_on := true
# lights
var _lights: Array[OmniLight3D] = []; var _l_e: PackedFloat32Array; var _l_t: PackedFloat32Array; var _l_life: PackedFloat32Array; var _light_max := 6
# camera shake
var _trauma := 0.0; var _shake_t := 0.0; var _shaking := false
# numbers
const RECENT := 24
var _n_pos: PackedVector3Array; var _n_sum: PackedFloat32Array; var _n_time: PackedFloat32Array; var _n_slot: PackedInt32Array; var _n_crit: PackedByteArray; var _n_el: PackedStringArray; var _n_head := 0
# black holes
var _holes: Array = []; var _hole_mat: ShaderMaterial
# full screen
var _layer: CanvasLayer; var _post: ColorRect; var _pm: ShaderMaterial
var _w_pos: PackedVector3Array; var _w_r: PackedFloat32Array; var _w_t: PackedFloat32Array; var _w_life: PackedFloat32Array; var _w_s: PackedFloat32Array; var _w_head := 0; var _w_send: PackedVector4Array
var _rt := 0.0; var _fl_col := Color.WHITE; var _fl_s := 0.0; var _fl_t := 0.0; var _fl_len := 1.0; var _fl_last := -9.0
var _gl := 0.0; var _gl_t := 0.0; var _gl_len := 1.0; var _punch := 0.0; var _chroma := 0.0; var _speed := 0.0; var _speed_want := 0.0; var _speed_at := -9.0; var _burst := 0.0
var _focus := 0.0; var _focus_on := false; var _ripple := -1.0; var _od := 0.0; var _od_start := 0.0; var _hurt := Vector2.ZERO; var _hurt_s := 0.0; var _sat := 1.0; var _dead := false; var _tint := Color.WHITE; var _heat := 0.0
var haze := 0.0                    ## 0..1, set by the world for hot places
var _mats := {}; var _shaders := {}; var _warm := 0; var _warm_cam: Camera3D; var _warm_done := false

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	root = Node3D.new(); root.name = "FXRoot"; root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(root)
	_noise_a = _noise(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.016, false); _noise_b = _noise(FastNoiseLite.TYPE_CELLULAR, 0.045, true)
	var quad := QuadMesh.new()
	_spr = _pool("sprite", quad, 1024, 6); _ball = _pool("ball", _sphere(56, 28), 64, 0); _bub = _pool("bubble", _sphere(48, 24), 64, 1); _ring = _pool("ring", quad, 192, 2)
	_spark = _pool("spark", _spark_mesh(BIG), 192, 8); _spark_s = _pool("spark", _spark_mesh(SMALL), 512, 8); _shard = _pool("shard", _shard_mesh(22), 128, 0)
	var q2 := QuadMesh.new(); q2.subdivide_depth = 5; _beam = _pool("beam", q2, 384, 7); _bolt = _pool("bolt", _bolt_mesh(), 160, 7)
	var q3 := QuadMesh.new(); q3.subdivide_width = 55; _wall = _pool("wall", q3, 96, 1); _tear = _pool("tear", quad, 64, 3)
	var box := BoxMesh.new(); box.size = Vector3.ONE * 2.0; _dec = _pool("decal", box, 256, -10); _num = _pool("number", _num_mesh(), 256, 20)
	for i in 8:
		var l := OmniLight3D.new(); l.visible = false; l.shadow_enabled = false; l.light_specular = 0.6; l.omni_attenuation = 1.4; root.add_child(l); _lights.append(l)
	_l_e.resize(8); _l_t.resize(8); _l_life.resize(8); _l_life.fill(1.0)
	_n_pos.resize(RECENT); _n_sum.resize(RECENT); _n_time.resize(RECENT); _n_time.fill(-9.0); _n_slot.resize(RECENT); _n_crit.resize(RECENT); _n_el.resize(RECENT)
	_w_pos.resize(8); _w_r.resize(8); _w_t.resize(8); _w_life.resize(8); _w_s.resize(8); _w_send.resize(8)
	_hole_mat = ShaderMaterial.new(); _hole_mat.shader = load("res://fx/shaders/hole.gdshader"); _hole_mat.set_shader_parameter("noise_a", _noise_a); _hole_mat.render_priority = 4
	for i in 4: _holes.append(_new_hole())
	_layer = CanvasLayer.new(); _layer.layer = -10; add_child(_layer)
	_post = ColorRect.new(); _post.set_anchors_preset(Control.PRESET_FULL_RECT); _post.mouse_filter = Control.MOUSE_FILTER_IGNORE; _pm = ShaderMaterial.new(); _pm.shader = load("res://fx/shaders/post.gdshader"); _pm.set_shader_parameter("noise_a", _noise_a); _post.material = _pm; _layer.add_child(_post); _post.visible = false
	Events.settings_changed.connect(_settings); _settings()
	Events.focus_changed.connect(_on_focus); Events.overdrive_started.connect(_on_overdrive); Events.player_hurt.connect(_on_hurt); Events.player_healed.connect(func(a): if a >= 5.0: _tint_to(Color(.75, 1.15, .9)))
	Events.player_parried.connect(_on_parry); Events.player_slammed.connect(func(p, w): _slam_debris(p, w)); Events.player_dashed.connect(_on_dash); Events.player_landed.connect(func(s): if s > 18.0: shake(clampf(s / 130.0, .1, .35)))
	Events.boss_phase.connect(_on_phase); Events.boss_started.connect(func(_b): glitch(.8, .6); shake(.5); punch(.6)); Events.boss_killed.connect(_on_boss_killed)
	Events.player_died.connect(func(): _dead = true; glitch(1.0, .9); shake(.9); punch(.8)); Events.run_started.connect(func(): _dead = false)
func _settings() -> void:
	_q = clampi(int(Save.setting("quality")), 0, 3); _flash_set = clampf(Save.setting("flash"), 0, 1); _shake_set = clampf(Save.setting("shake"), 0, 2); _numbers = Save.setting("damage_numbers"); _lines_on = Save.setting("speed_lines"); _blur_on = Save.setting("motion_blur")
	_light_max = [2, 4, 6, 8][_q]
	_spr.mat.set_shader_parameter("soft", _q > 0); _bolt.mat.set_shader_parameter("flicker", lerpf(2.5, 24.0, _flash_set)); _hole_mat.set_shader_parameter("steps", [20, 28, 40, 64][_q])
	_pm.set_shader_parameter("taps", [4, 6, 8, 12][_q]); _pm.set_shader_parameter("calm", 1.0 - _flash_set)

# ---------------------------------------------------------------- building blocks
func _noise(type: FastNoiseLite.NoiseType, freq: float, cell: bool) -> ImageTexture:
	var n := FastNoiseLite.new(); n.seed = 7; n.noise_type = type; n.frequency = freq; n.fractal_octaves = 4 if not cell else 1
	if cell: n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_DIV; n.cellular_jitter = 1.0
	var i := n.get_seamless_image(256, 256); i.generate_mipmaps(); return ImageTexture.create_from_image(i)
func _pool(shader: String, mesh: Mesh, n: int, prio: int) -> Pool:
	var p := Pool.new(); p.size = n; p.mm.transform_format = MultiMesh.TRANSFORM_3D; p.mm.use_colors = true; p.mm.use_custom_data = true; p.mm.mesh = mesh; p.mm.instance_count = n
	for i in n: p.mm.set_instance_custom_data(i, Color(-1, .01, 0, 0))
	p.mat.shader = load("res://fx/shaders/%s.gdshader" % shader); p.mat.render_priority = prio; p.mat.set_shader_parameter("noise_a", _noise_a); p.mat.set_shader_parameter("noise_b", _noise_b)
	p.node.multimesh = p.mm; p.node.material_override = p.mat; p.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.node.custom_aabb = AABB(Vector3.ONE * -5000, Vector3.ONE * 10000); p.node.visible = false; p.node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	root.add_child(p.node); _pools.append(p); return p
func _sphere(a: int, b: int) -> Mesh:
	var s := SphereMesh.new(); s.radius = 1.0; s.height = 2.0; s.radial_segments = a; s.rings = b; return s
func _quads(n: int, rank: Callable) -> Mesh:       # n quads in one mesh, told apart by UV2
	var v := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedVector2Array(); var ix := PackedInt32Array()
	for i in n:
		for c in 4: v.append(Vector3.ZERO); u.append(Vector2(c & 1, c >> 1)); w.append(rank.call(i))
		for k in [0, 1, 2, 1, 3, 2]: ix.append(i * 4 + k)
	return _mesh(v, u, w, ix)
func _mesh(v: PackedVector3Array, u: PackedVector2Array, w: PackedVector2Array, ix: PackedInt32Array, n := PackedVector3Array()) -> Mesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = w
	if ix: a[Mesh.ARRAY_INDEX] = ix
	if n: a[Mesh.ARRAY_NORMAL] = n
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
func _spark_mesh(n: int) -> Mesh: return _quads(n, func(i: int): return Vector2(i, (i + .5) / n))
func _num_mesh() -> Mesh: return _quads(6, func(i: int): return Vector2(i, 0))
func _bolt_mesh() -> Mesh:
	var v := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedVector2Array(); var ix := PackedInt32Array()
	for b in 8:
		var n := 36 if b == 0 else 8
		for i in n + 1:
			for s in 2: v.append(Vector3.ZERO); u.append(Vector2(s, float(i) / n)); w.append(Vector2(b, 0))
			if i < n:
				var k := v.size() - 2
				for o in [0, 1, 2, 1, 3, 2]: ix.append(k + o)
	return _mesh(v, u, w, ix)
func _shard_mesh(n: int) -> Mesh:                  # crooked double pyramids with flat faces
	var r := RandomNumberGenerator.new(); r.seed = 11; var v := PackedVector3Array(); var u := PackedVector2Array(); var w := PackedVector2Array(); var nn := PackedVector3Array()
	for i in n:
		var ring: Array[Vector3] = []; var sides := 3 + i % 2
		for s in sides: var a := (s + r.randf() * .6) * TAU / sides; ring.append(Vector3(cos(a) * r.randf_range(.2, .55), r.randf_range(-.25, .25), sin(a) * r.randf_range(.2, .55)))
		var top := Vector3(r.randf_range(-.2, .2), r.randf_range(.5, 1.3), 0); var bot := Vector3(0, r.randf_range(-.9, -.3), r.randf_range(-.2, .2))
		for s in sides:
			for tip in [top, bot]:
				var t := [ring[s], ring[(s + 1) % sides], tip]; var nor: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
				if nor.dot(t[0] + t[1]) < 0.0: nor = -nor
				for k in 3: v.append(t[k]); nn.append(nor); u.append([Vector2(1, 0), Vector2(0, 1), Vector2.ZERO][k]); w.append(Vector2(i, (i + .5) / n))
	return _mesh(v, u, w, PackedInt32Array(), nn)
func _new_hole() -> Hole:
	var h := Hole.new(_hole_mat); root.add_child(h); return h

func _sprite(kind: int, p: Vector3, col: Color, s0: float, s1: float, life: float, bright := 1.0, drift := Vector3.ZERO, rot := 0.0, stretch := 1.0, soft := 0.0, delay := 0.0) -> void:
	_spr.put(p, Vector3(s0, s1, rot), drift, Vector3(stretch, bright, soft), col, now + _dly + delay, life, randf(), kind)
func _sparks(p: Vector3, col: Color, count: int, speed: float, life: float, size := .03, kind := 0, dir := Vector3.ZERO, cone := 0.0, gravity := 14.0, normal := Vector3.ZERO) -> void:
	var big := count > SMALL; col.a = float(count) / (BIG if big else SMALL)
	(_spark if big else _spark_s).put(p, dir, Vector3(speed, gravity, size), normal, col, now + _dly, life, randf(), kind + clampf(cone, 0.0, .98))
func _shards(p: Vector3, col: Color, count: int, push: Vector3, speed: float, size: float, radius: float, life := 1.2, tall := 1.0, floor_ := 0.0, gravity := 16.0) -> void:
	col.a = count / 22.0; _shard.put(p, push, Vector3(speed, gravity, size), Vector3(radius, tall, floor_), col, now + _dly, life, randf(), 0)
func _decal(kind: int, p: Vector3, n: Vector3, r: float, life: float, col: Color, depth := .6) -> void:
	var x := _side(n).rotated(n, randf() * TAU); _dec.put(p, x * r, n * depth, x.cross(n) * r, col, now + _dly, life, randf(), kind)
func _side(n: Vector3) -> Vector3: return n.cross(Vector3.RIGHT if absf(n.x) < .8 else Vector3.UP).normalized()
func _floor(p: Vector3, length: float) -> Dictionary:      # ground below, with a limit per frame
	if _rays > 10: return {}
	_rays += 1; var w := get_viewport().world_3d
	return w.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Game.up * .3, p - Game.up * length, 1))
func _far(p: Vector3) -> float: return p.distance_to(_cam_pos)
func _shift(c: Color, a: float) -> Color: return Color.from_hsv(fposmod(c.h + a, 1.0), c.s, c.v)
## A short light from a small pool: the weakest one is reused
func light(pos: Vector3, color: Color, energy: float, reach: float, time := .25) -> void:
	if _far(pos) > 120.0 or _dly > 0.0: return
	var b := 0; var low := INF
	for i in _light_max:
		var e := _l_e[i] * _l_t[i] / _l_life[i]
		if e < low: low = e; b = i
	if low > energy: return
	var l := _lights[b]; l.position = pos; l.light_color = color; l.omni_range = reach; _l_e[b] = energy * (.35 + .65 * _flash_set); _l_t[b] = time; _l_life[b] = time; l.light_energy = _l_e[b]; l.visible = true

# ---------------------------------------------------------------- the public effects
func shake(amount: float, pos = null) -> void:                            ## 0.1 small .. 1 huge. With pos: weaker when far
	if pos != null: amount *= 1.0 / (1.0 + pow(_far(pos) / 18.0, 2.0))
	amount *= Game.pace.fx
	_trauma = minf(1.15, maxf(_trauma, amount * .6) + amount * .45)
func explosion(pos: Vector3, color: Color, size := 3.0) -> void:
	var d := _far(pos); var near := d < 30.0 + size * 12.0; var calm := _busy > 1.0; var up := Game.up; _busy += .1
	var dim := 1.0 / (1.0 + maxf(0.0, _busy - .1) * 2.5)                                  # many at once: less glare each, so that the sum is not plain white
	_sprite(1, pos, color, size * 1.0, size * 2.3, .15, dim, Vector3.ZERO, randf() * TAU)
	_sprite(0, pos, color, size * 1.6, size * 2.8, .4, .9 * dim)
	_ball.put(pos, Vector3(size * .8, 7.0, size * .35), Vector3.ZERO, Vector3.ZERO, Color(color, .45 + .4 * dim), now + _dly, .42 + size * .05, randf(), 0)
	_sparks(pos, color, BIG if near and not calm and _q > 0 else 12, size * 9.0, .55 + size * .09, .022 + size * .009, 0, up, .12, 16.0)
	_ring.put(pos, Vector3.RIGHT * size * 1.9, Vector3.ZERO, Vector3.ZERO, color, now + _dly, .34, randf(), 2)
	if near:
		_shards(pos, color, 9 if calm else 16, up * size * 2.0, size * 5.5, .07 + size * .05, size * .3, .9 + size * .08)
		if not calm or randf() < .4:
			for i in (1 if calm else [1, 2, 4, 5][_q]):
				var o := Vector3(randf() - .5, randf() - .5, randf() - .5) * size; _sprite(2, pos + o * .8, _shift(color, randf_range(-.07, .05)), size * .5, size * randf_range(.9, 1.4), randf_range(.6, 1.05), .85, o * 1.6 + up * size * .5, randf() * TAU, 1.0, .8, .05)
		if size > 4.0 and not calm:
			for i in 3: var o := Vector3(randf() - .5, randf() - .3, randf() - .5) * size * 1.3; _ball.put(pos + o, Vector3(size * .38, 8.0, size * .3), Vector3.ZERO, Vector3.ZERO, Color(_shift(color, .05), .7), now + _dly + .05 + i * .05, .45, randf(), 0)
		var g := _floor(pos, size * .9)
		if g:
			_decal(0, g.position, g.normal, size * 1.15, 3.2 if not calm else 1.6, color, maxf(.5, size * .3)); var x := _side(g.normal)
			_ring.put(g.position + g.normal * .12, x * size * 2.4, x.cross(g.normal) * size * 2.4, Vector3.ZERO, color, now + _dly, .5, randf(), 0)
	light(pos + up * .5, color, 4.0 + size * 1.6, size * 4.5, .3)
	if _dly == 0.0:
		shake(clampf(size * .085, .08, .8), pos)
		if not calm or size > 5.0: distort(pos, size * 2.2, .35)
func impact(pos: Vector3, normal: Vector3, color := Color.WHITE) -> void:
	var d := _far(pos); _busy += .008
	if d > 130.0: return
	_sprite(1, pos + normal * .05, color, .22, .6, .09, 1.0, Vector3.ZERO, randf() * TAU)
	_sparks(pos + normal * .04, color, SMALL if _busy < 1.0 and d < 60.0 else 6, 9.0, .42, .018, 0, normal, .5, 18.0, normal)
	if d < 70.0: _decal(1, pos, normal, .3, 1.8, color, .25)
	if _busy < 1.3 and d < 45.0: _sprite(2, pos + normal * .15, color, .12, .55, .4, .6, normal * 1.6, randf() * TAU, 1.0, .2)
func hit_spark(pos: Vector3, normal: Vector3, hit: Hit) -> void:
	var el := hit.element if hit else ""; var big := hit != null and (hit.crit or hit.weak); var c: Color = ELEMENTS.get(el, Color(1, .8, .45) if not big else Color(1, .62, .1)); var k: int = ELEMENT_KIND.get(el, 0); _busy += .01
	if normal == Vector3.ZERO: normal = (_cam_pos - pos).normalized()
	var dir := (normal - hit.dir * .35).normalized() if hit else normal; var p := pos + normal * .1
	_sprite(1, p, c, .3, .95 if not big else 1.9, .09 if not big else .13, 1.0, Vector3.ZERO, randf() * TAU)
	_sparks(p, c, (30 if big and _busy < 1.0 else SMALL) if _busy < 1.6 else 6, 13.0 if not big else 21.0, .38 if not big else .6, .022 if not big else .032, k, dir, .45, 15.0 if k != 1 else 2.0)
	if big:
		_sprite(4, p, c, .5, 2.1, .2, 1.3, Vector3.ZERO, randf_range(-.3, .3)); _ring.put(p, Vector3.RIGHT * 1.5, Vector3.ZERO, Vector3.ZERO, c, now, .22, randf(), 2)
		if hit.weak: _shards(p, c, 7, dir * 7.0, 5.0, .12, .15, .6); _sprite(3, p, c, 1.6, 3.2, .16, 1.4)
	if _busy < 1.5:
		match k:
			1: _sprite(2, p, c, .25, .9, .45, 1.2, Game.up * 3.0, randf() * TAU, 1.0, .3)
			2: _sprite(6, p, c, .35, .95, .42, 1.0, Vector3.ZERO, randf() * TAU); _shards(p, c, 5, dir * 5.0, 3.5, .1, .1, .6)
			3: lightning(p, p + (dir + Vector3(randf() - .5, randf() - .5, randf() - .5) * 2.2).normalized() * randf_range(1.0, 2.0), c, .12, .012)
			4: _sprite(7, p, c, .5, 1.0, .45, 1.0, Vector3.ZERO, randf() * TAU)
func muzzle(pos: Vector3, color: Color, dir: Vector3) -> void:
	_sprite(5, pos + dir * .08, color, .13, .3, .055, .85, Vector3.ZERO, randf() * TAU); _sprite(0, pos, color, .2, .42, .09, .7); _sprite(3, pos + dir * .05, color, .3, .5, .05, .6)
	_sparks(pos, color, 5, 9.0, .16, .005, 0, dir, .8, 3.0); light(pos + dir * .5, color, 1.6, 9.0, .07)
func beam(a: Vector3, b: Vector3, color: Color, width := 0.1, time := 0.15) -> void:
	_beam.put(a, b - a, Vector3(width, 0, 0), Vector3.ZERO, color, now + _dly, time, randf(), 0)
func lightning(a: Vector3, b: Vector3, color: Color, time := 0.2, width := 0.03) -> void:
	_bolt.put(a, b - a, Vector3(width, 0, 0), Vector3.ZERO, color, now + _dly, time, randf(), 0); _busy += .006
	if width > .02 and _busy < 1.4: _sprite(1, b, color, .25, .8, .1, 1.0, Vector3.ZERO, randf() * TAU); _sparks(b, color, 8, 8.0, .3, .018, 3)
func ring(pos: Vector3, color: Color, radius: float, time := 0.5, normal := Vector3.UP) -> void:      ## flat shockwave
	var x := _side(normal) * radius; _ring.put(pos + normal * .08, x, x.cross(normal), Vector3.ZERO, color, now + _dly, time, randf(), 0)
	if radius > 2.5: _wall.put(pos, normal * radius * .22, Vector3(radius * .94, 0, 0), Vector3.ZERO, color, now + _dly, time, randf(), 2)
func sphere(pos: Vector3, color: Color, radius: float, time := 0.4) -> void:                          ## bubble that bursts
	_bub.put(pos, Vector3(radius, 0, 0), Vector3.ZERO, Vector3.ZERO, color, now + _dly, time, randf(), 0)
func distort(pos: Vector3, radius: float, time := 0.5, strength := 1.0) -> void:                      ## bends the picture
	var i := _w_head; _w_head = (i + 1) % 8; _w_pos[i] = pos; _w_r[i] = radius; _w_t[i] = time; _w_life[i] = time; _w_s[i] = strength
func trail_puff(pos: Vector3, color: Color, size := 0.5) -> void:
	if _busy < 2.0: _busy += .003; _sprite(2, pos, color, size * .4, size, .45, .8, Vector3.ZERO, randf() * TAU, 1.0, size * .5)
func spawn_in(pos: Vector3, color: Color, radius: float) -> void:
	var up := Game.up; var c := pos + up * radius; _busy += .04
	_tear.put(pos + up * radius * 1.7, up * radius * 2.0, Vector3(radius * 1.7, 0, 0), Vector3.ZERO, color, now, .85, randf(), 0)
	_wall.put(pos - up * .2, up * (16.0 + radius * 6.0), Vector3(radius * .7, 0, 0), Vector3.ZERO, color, now, .6, randf(), 1)
	var x := _side(up) * radius * 2.6; _ring.put(pos + up * .1, x, x.cross(up), Vector3.ZERO, color, now, .5, randf(), 1)
	_sparks(c, color, 24 if _busy < 1.0 else 10, radius * 3.5, .6, .03, 5); _sprite(3, c, color, radius * 2.0, radius * 4.0, .3, 1.2)
	_dly = .5; ring(pos, color, radius * 2.4, .35, up); _sparks(c, color, 12, radius * 7.0, .45, .03); _sprite(1, c, color, radius, radius * 2.6, .12, 1.0, Vector3.ZERO, randf() * TAU); _dly = 0.0
	if radius > 1.6: distort(c, radius * 3.0, .5); light(c, color, 5.0, radius * 6.0, .6)
func enemy_death(enemy, hit) -> void:                                     ## shatters into shards, before the enemy is freed
	if not is_instance_valid(enemy): return
	var p: Vector3 = enemy.center() if enemy.has_method("center") else enemy.global_position; var c: Color = enemy.color; var r: float = enemy.radius; var boss: bool = enemy.is_boss; var el: String = hit.element if hit else ""
	var dir: Vector3 = hit.dir if hit else Vector3.ZERO; var hard := clampf(hit.knock / 10.0, .3, 2.0) if hit else .3
	shatter(p, c, r, dir * (7.0 + 9.0 * hard), el)
	if boss: return                                                       # boss_killed plays the large show
	if r > 1.5 or enemy.elite != "":
		for i in 2: _dly = .1 + i * .09; explosion(p + Vector3(randf() - .5, randf() - .5, randf() - .5) * r * 1.6, _shift(c, .06 * (i + 1)), r * 1.1)
		_dly = .12; ring(p, c, r * 5.0, .55, Game.up); _shards(p, c, 22, dir * 9.0, r * 7.0, .14 + r * .1, r * .8, 1.6); _dly = 0.0
		shake(.28 + r * .07, p); distort(p, r * 4.5, .45)
		if _far(p) < 45.0: punch(.35 + r * .08)
## Breaks something into glowing shards that fly along push
func shatter(p: Vector3, c: Color, r: float, push := Vector3.ZERO, element := "") -> void:
	var calm := _busy > 1.2; var d := _far(p); _busy += .05; var g := _floor(p, r + 3.0) if d < 60.0 else {}; var fl: float = (p - g.position).dot(Game.up) if g else 0.0
	_sprite(1, p, c, r * 1.1, r * 2.6, .13, 1.0, Vector3.ZERO, randf() * TAU); _sprite(0, p, c, r * 2.0, r * 2.6, .28, .7)
	_ball.put(p, Vector3(r * .75, 9.0, r * .3), Vector3.ZERO, Vector3.ZERO, Color(c, .75 if not calm else .5), now + _dly, .3 + r * .05, randf(), 0)
	_shards(p, c, 11 if calm else 22, push, 5.0 + r * 3.0, .15 + r * .21, r * .85, 1.25 + r * .15, 1.25, fl)
	_sparks(p, c, 14 if calm else 40, 15.0 + r * 4.0, .7, .045, ELEMENT_KIND.get(element, 0), push.normalized(), .35 if push else 0.0, 12.0)
	_ring.put(p, Vector3.RIGHT * r * 2.9, Vector3.ZERO, Vector3.ZERO, c, now + _dly, .3, randf(), 2)
	if d < 70.0 and not calm:
		for i in 2: _sprite(2, p + Vector3(randf() - .5, randf() - .5, randf() - .5) * r, _shift(c, randf_range(-.08, .04)), r * .6, r * 1.5, .55, .8, push * .25, randf() * TAU, 1.0, .5)
		if g and fl < r * 2.5: _decal(0, g.position, g.normal, r * 1.3, 2.4, c, .6)
	light(p, c, 3.0 + r, 6.0 + r * 3.0, .2)
## Tiny pop for mites: two cheap instances
func mite_pop(pos: Vector3, color: Color, dir := Vector3.ZERO) -> void:
	_busy += .006; _sprite(1, pos, color, .3, 1.0, .1, 1.0, Vector3.ZERO, randf() * TAU)
	if _busy < 1.5: _shards(pos, color, 6, dir * 6.0, 5.0, .13, .2, .6); _sparks(pos, color, 7, 9.0, .35, .022, 0, dir, .3)
func damage_number(pos: Vector3, amount: float, crit: bool, element := "") -> void:
	if not _numbers or amount < .5 or _far(pos) > 130.0: return
	for i in RECENT:
		if now - _n_time[i] < .28 and (_n_crit[i] == 1) == crit and _n_el[i] == element and _n_pos[i].distance_squared_to(pos) < 2.2:
			_n_sum[i] += amount; _n_time[i] = now; _number(i); return
	var k := _n_head; _n_head = (k + 1) % RECENT; _n_pos[k] = pos + Vector3(randf() - .5, randf() * .6 + .2, randf() - .5) * .8 * Game.up.y; _n_sum[k] = amount; _n_time[k] = now; _n_crit[k] = 1 if crit else 0; _n_el[k] = element; _n_slot[k] = -1; _number(k)
func _number(k: int) -> void:
	var a := _n_sum[k]; var crit := _n_crit[k] == 1; var s: String = str(roundi(a)) if a < 10000.0 else ("%.1fK" % (a / 1000.0) if a < 1e6 else "%.1fM" % (a / 1e6))
	if crit and s.length() < 6: s += "!"
	s = s.left(6); var bits := 0
	for i in 6: bits |= (("0123456789KM!.".find(s[i]) & 15) if i < s.length() else 15) << (i * 4)
	var c: Color = ELEMENTS.get(_n_el[k], Color(.82, .95, 1) if not crit else Color(1, .72, .1)); var size := (.34 + minf(.16, log(maxf(a, 1.0)) * .018)) * (1.75 if crit else 1.0); var life := .7 if not crit else .95; var old := _num.head
	if _n_slot[k] >= 0: _num.head = _n_slot[k]
	var i := _num.put(_n_pos[k], Vector3(s.length(), size, randf_range(-.35, .35)), Game.up * 2.6, Vector3.ZERO, c, now, life, float(bits), 1.0 if crit else 0.0)
	if _n_slot[k] >= 0: _num.head = old
	_n_slot[k] = i
func telegraph_circle(pos: Vector3, radius: float, time: float, color := Color(1, .1, .2)) -> void:   ## fills up, then gone: something lands here
	var u := Game.up; var x := _side(u) * radius / .97; _dec.put(pos, x, u * 3.0, x.cross(u), color, now, time, randf(), 2)
	_wall.put(pos - u * .1, u * clampf(radius * .5, .8, 3.0), Vector3(radius, 0, 0), Vector3.ZERO, color, now, time, randf(), 0)
func telegraph_line(a: Vector3, b: Vector3, width: float, time: float, color := Color(1, .1, .2)) -> void:
	var u := Game.up; var z := (b - a) * .5; var x := z.cross(u)
	if x.length() > .01:
		x = x.normalized(); _dec.put(a + z, x * width * .5 / .94, x.cross(z.normalized()) * 3.0, z, color, now, time, randf(), 3)
	_beam.put(a + u * .15, b - a, Vector3(.1, 0, 0), Vector3.ZERO, color, now, time, randf(), 1)
func black_hole(pos: Vector3, radius: float, time: float, color := Color(.62, .22, 1)) -> Node3D:     ## visual only, can be moved
	var best := 0
	for i in _holes.size():
		if not is_instance_valid(_holes[i]): _holes[i] = _new_hole()
		if not _holes[i].visible: best = i; break
		if _holes[i].life - _holes[i].age < _holes[best].life - _holes[best].age: best = i
	var h: Hole = _holes[best]; h.global_position = pos; h.mesh.global_position = pos; h.age = 0.0; h.life = time; h.radius = radius; h.visible = true
	h.mesh.set_instance_shader_parameter("size", radius * .5); h.mesh.set_instance_shader_parameter("tint", color); h.mesh.set_instance_shader_parameter("axis", (Game.up + Vector3(randf() - .5, 0, randf() - .5) * .9).normalized()); h.step(0.0)
	_sparks(pos, color, 48, radius * 3.0, 1.0, .035, 5); _sprite(3, pos, color, radius * 2.0, radius * 5.0, .35, 1.5); distort(pos, radius * 3.0, .5, -1.0); shake(.25, pos); return h

# ---------------------------------------------------------------- full screen
func flash(color: Color, strength := 0.5, time := 0.25) -> void:          ## respects the flash setting
	var s := strength * _flash_set
	if s < .01: return
	if _rt - _fl_last < .34: s *= .35                                     # never a fast strobe
	else: _fl_last = _rt
	if s > _fl_s * (_fl_t / _fl_len): _fl_col = color; _fl_s = minf(s, .8); _fl_t = time; _fl_len = time
func glitch(strength := 0.5, time := 0.3) -> void:                        ## screen tears and splits colors
	strength *= Game.pace.fx
	if strength >= _gl * _gl_t / _gl_len: _gl = strength; _gl_t = time; _gl_len = time
func speed_lines(amount: float) -> void: _speed_want = clampf(amount, 0, 1); _speed_at = _rt          ## 0..1, set each frame by the player
## Short zoom and streaks toward the middle, for the best moments. 0..1
func punch(strength := .5) -> void: _punch = maxf(_punch, strength * Game.pace.fx)
func chroma(strength := .5) -> void: _chroma = maxf(_chroma, strength * Game.pace.fx)    ## color split that calms down. 0..1
func _tint_to(c: Color) -> void: _tint = c.lerp(Color.WHITE, .4)
func _on_focus(on: bool) -> void:
	_focus_on = on
	if on: _ripple = 0.0
	chroma(.35)
func _on_overdrive() -> void:
	_od_start = 1.0; punch(.9); shake(.6); chroma(.8)
	if is_instance_valid(Game.player): var p: Vector3 = Game.player.center(); sphere(p, Game.accent_b, 16.0, .6); ring(p - Game.up * .9, Game.accent_b, 22.0, .7, Game.up); _sparks(p, Game.accent_b, 48, 26.0, .9, .04); light(p, Game.accent_b, 9.0, 30.0, .6)
func _on_hurt(amount: float, from: Vector3) -> void:
	var s := clampf(.45 + amount / 45.0, .45, 1.0); _hurt_s = maxf(_hurt_s, s); chroma(s); shake(.2 + s * .3); glitch(s * .22, .12)
	if is_instance_valid(_cam): var l := _cam.global_basis.inverse() * (from - _cam.global_position); _hurt = Vector2(l.x, l.z).normalized()
func _on_parry(pos: Vector3, n: int) -> void:
	var c := Color(1, .85, .3); var f := pos; if is_instance_valid(_cam): f = pos - _cam.global_basis.z * 1.5
	_sprite(4, f, c, .5, 1.5, .2, 1.2); _sparks(f, c, 40, 24.0, .5, .03, 0, -_cam.global_basis.z if is_instance_valid(_cam) else Vector3.ZERO, .4); light(f, c, 7.0, 16.0, .25)
	punch(.35 + .08 * minf(n, 5)); chroma(.5)                              # ring, flash and shake come from the player
func _on_dash(pos: Vector3, dir: Vector3) -> void:
	_burst = 1.0; chroma(.4); _sparks(pos, Game.accent_a, 24, 14.0, .35, .025, 0, -dir, .6, 2.0)
## A complete ground slam, for bosses and big enemies
func slam(pos: Vector3, power: float, color := Color(0, 0, 0, 0)) -> void:
	var k := clampf(power, .4, 3.0); var c: Color = color if color.a > 0.0 else Game.accent_a; var u := Game.up; var r := 5.0 + k * 3.5
	ring(pos, c, r, .5, u); _dly = .07; ring(pos, _shift(c, .12), r * .7, .5, u); _dly = 0.0; distort(pos, r * 1.3, .45, 1.2); shake(.35 + .2 * k, pos); _slam_debris(pos, power, c)
func _slam_debris(pos: Vector3, power: float, color := Color(0, 0, 0, 0)) -> void:       # the player adds his own rings and shake
	var k := clampf(power, .4, 3.0); var c: Color = color if color.a > 0.0 else Game.accent_a; var u := Game.up; var r := 5.0 + k * 3.5; _decal(0, pos, u, r * .45, 3.5, c, 1.0)
	_shards(pos + u * .3, c, 22, u * 9.0 * k, 7.0 + k * 3.0, .22, 1.6, 1.3, .3, .2); _sparks(pos + u * .2, c, 48, 20.0 + 6.0 * k, .8, .035, 0, u, .25, 16.0, u); _sprite(3, pos + u * .4, c, 3.0, 7.0, .2, 1.2)
	for i in 5: var a := (i + randf()) * TAU / 5.0; var o := _side(u).rotated(u, a); _sprite(2, pos + o * 1.5 + u * .4, _shift(c, randf_range(-.06, .06)), 1.0, 2.4, .7, .7, o * 9.0, a, 1.0, .6)
	light(pos + u, c, 8.0, r * 2.0, .35)
	if _far(pos) < 12.0: punch(.25 + .15 * k)
func _on_phase(boss, _n: int) -> void:
	glitch(.9, .5); shake(.8); punch(.9); chroma(.9)
	if is_instance_valid(boss): var p: Vector3 = boss.center(); sphere(p, boss.color, boss.radius * 7.0, .8); distort(p, boss.radius * 9.0, .8, 1.6); ring(p, boss.color, boss.radius * 9.0, .9, Game.up); _shards(p, boss.color, 22, Vector3.ZERO, 16.0, .5, boss.radius, 1.8); flash(boss.color, .3, .3)
func _on_boss_killed(boss) -> void:
	shake(1.1); punch(1.0); glitch(1.0, .7); flash(Color(1, .95, 1), .6, .5); _tint_to(Color(1.3, 1.2, 1.35))
	if not is_instance_valid(boss): return
	var p: Vector3 = boss.center(); var c: Color = boss.color; var r := maxf(2.0, boss.radius); _busy = 0.0
	for i in 9: _dly = i * .17; explosion(p + Vector3(randf() - .5, randf() - .4, randf() - .5) * r * 2.4, _shift(c, randf_range(-.1, .1)), r * randf_range(.7, 1.3)); _busy = minf(_busy, .5)
	_dly = 1.55; sphere(p, c, r * 12.0, .9); ring(p, _shift(c, .05), r * 14.0, 1.2, Game.up); _sprite(1, p, c, r * 5.0, r * 11.0, .35); _sprite(3, p, c, r * 12.0, r * 20.0, .6, 1.5)
	for i in 4: _shards(p, _shift(c, i * .04), 22, Vector3.ZERO, 12.0 + i * 9.0, .35 + r * .08, r, 3.0, 1.0, 0.0, 6.0); _sparks(p, _shift(c, -i * .05), 48, 30.0 + i * 16.0, 2.0, .07, 0, Vector3.ZERO, 0.0, 6.0)
	_dly = 0.0; distort(p, r * 14.0, 1.1, 2.0); light(p, c, 16.0, 70.0, 1.6)

# ---------------------------------------------------------------- materials
## Dark shell with glowing rim and veins. Instance uniforms: flash (white hit flash), dissolve 0..1 (burns away), charge 0..1 (about to attack)
## style: "" circuits, "metal", "ghost" (see-through), "crystal", "flesh". density: pattern size, lower for large bodies
func enemy_material(color: Color, style := "", density := 1.0) -> Material:
	var key := "%s%s%.2f" % [color.to_html(), style, density]
	if _mats.has(key): return _mats[key]
	var n := "enemy_ghost" if style == "ghost" else "enemy"
	if not _shaders.has(n): _shaders[n] = load("res://fx/shaders/%s.gdshader" % n)
	var m := ShaderMaterial.new(); m.shader = _shaders[n]; m.set_shader_parameter("color", color); m.set_shader_parameter("style", maxi(0, ["", "metal", "ghost", "crystal", "flesh"].find(style))); m.set_shader_parameter("density", density); m.set_shader_parameter("noise_a", _noise_a); m.set_shader_parameter("noise_b", _noise_b)
	_mats[key] = m; return m

func clear() -> void:                                                     ## between rooms
	now += 60.0; _dly = 0.0; _busy = 0.0; _trauma = 0.0; _n_time.fill(-9.0); _dead = false      # everything is now older than its life
	for p in _pools: p.until = -1.0; p.node.visible = false
	for i in _lights.size(): _lights[i].visible = false; _l_t[i] = 0.0
	for h in _holes: if is_instance_valid(h): h.visible = false
	_w_t.fill(0.0); _fl_t = 0.0; _fl_s = 0.0; _gl_t = 0.0; _punch = 0.0; _chroma = 0.0; _hurt_s = 0.0; _od_start = 0.0; _ripple = -1.0; _focus_on = false; _burst = 0.0; _speed_want = 0.0

# ---------------------------------------------------------------- every frame
var _up_sent := Vector3.ZERO
func _process(delta: float) -> void:
	var real := minf(delta / maxf(Engine.time_scale, .001), .1); var paused := get_tree().paused; var d := 0.0 if paused else delta; now += d; _rt += real; _rays = 0
	_busy = maxf(0.0, _busy - real * (3.0 + _busy * 3.0)); _cam = get_viewport().get_camera_3d()
	if is_instance_valid(_cam): _cam_pos = _cam.global_position
	if not _warm_done: _warming()
	for p in _pools:
		if p.node.visible:
			if now > p.until: p.node.visible = false
		if _up_sent != Game.up: p.mat.set_shader_parameter("up_dir", Game.up)
		p.mat.set_shader_parameter("now", now)                         # hidden ones too: a stale clock would show old effects for one frame
	_up_sent = Game.up
	for i in _lights.size():
		if _l_t[i] > 0.0:
			_l_t[i] -= d; var k := maxf(0.0, _l_t[i] / _l_life[i]); _lights[i].light_energy = _l_e[i] * k * k
			if k <= 0.0: _lights[i].visible = false
	for h in _holes:
		if is_instance_valid(h) and h.visible: h.step(d)
	_do_shake(lerpf(real, d, .5) if not paused else 0.0); _do_post(real, d)
func _do_shake(d: float) -> void:
	if _trauma <= 0.0 and not _shaking: return
	_trauma = maxf(0.0, _trauma - d * (1.1 + _trauma * .9)); _shake_t += d; var s := minf(1.0, _trauma * _trauma) * _shake_set; _shaking = _trauma > 0.0
	var off := Vector3(_wave(0.0), _wave(3.1), _wave(7.7) * .5) * .2 * s; var rot := Vector3(_wave(11.3), _wave(17.9), _wave(23.5) * 1.6) * .042 * s
	if is_instance_valid(Game.player) and Game.player.has_method("add_shake"): Game.player.call("add_shake", off, rot)
	elif is_instance_valid(_cam): _cam.h_offset = off.x + rot.y * 2.0; _cam.v_offset = off.y + rot.x * 2.0
func _wave(o: float) -> float: var t := _shake_t * 1.0; return sin(t * 47.0 + o * 1.3) * .5 + sin(t * 71.3 + o * 2.7) * .3 + sin(t * 23.1 + o) * .4
func _do_post(real: float, d: float) -> void:
	var on := is_instance_valid(_cam) or _warm > 0
	if _post.visible != on: _post.visible = on
	if not on: return
	var e := func(rate: float) -> float: return 1.0 - exp(-real * rate)
	if _rt - _speed_at > .12: _speed_want = 0.0
	_speed = lerpf(_speed, _speed_want, e.call(7.0)); _burst = maxf(0.0, _burst - real * 4.0); _punch = lerpf(_punch, 0.0, e.call(8.0)); _chroma = lerpf(_chroma, 0.0, e.call(5.0)); _hurt_s = maxf(0.0, _hurt_s - real * 1.7); _focus = lerpf(_focus, 1.0 if _focus_on else 0.0, e.call(9.0)); _od = lerpf(_od, 1.0 if Style.active else 0.0, e.call(5.0)); _od_start = maxf(0.0, _od_start - real * 2.2)
	if _ripple >= 0.0:
		_ripple += real * 1.9
		if _ripple > 1.0: _ripple = -1.0
	_fl_t = maxf(0.0, _fl_t - real); _gl_t = maxf(0.0, _gl_t - real); _tint = _tint.lerp(Color.WHITE, e.call(3.0)); _heat = lerpf(_heat, maxf(haze, _od * .7), e.call(3.0))
	_sat = lerpf(_sat, .05 if _dead else .94 + Style.rank * .045 + _od * .1, e.call(1.6 if not _dead else 3.0)); var low := 0.0; var p = Game.player
	if is_instance_valid(p) and not p.dead and Game.playing(): low = clampf(1.0 - p.hp / maxf(1.0, p.stats.v("max_hp")) / .35, 0.0, 1.0)
	var vs := get_viewport().get_visible_rect().size; var n := 0
	if is_instance_valid(_cam) and _cam.is_inside_tree():
		var f := .5 / tan(deg_to_rad(_cam.fov) * .5)
		for i in 8:
			if _w_t[i] <= 0.0: continue
			_w_t[i] -= d
			if _w_t[i] <= 0.0 or _cam.is_position_behind(_w_pos[i]): continue
			var k := 1.0 - _w_t[i] / _w_life[i]; var s := _cam.unproject_position(_w_pos[i]) / vs; var dist := maxf(1.0, _far(_w_pos[i])); var r := _w_r[i] * (1.0 - pow(1.0 - k, 2.5)) * f / dist
			_w_send[n] = Vector4(s.x, s.y, minf(r, 1.6), (1.0 - k) * .09 * _w_s[i] * clampf(_w_r[i] * f / dist * 2.0, .1, 1.0)); n += 1
	var fk := _fl_t / _fl_len; var flash_a := _fl_s * fk * fk; var gk := _gl * minf(1.0, _gl_t / _gl_len * 1.6) * _flash_set; var mb := 1.0 if _blur_on else 0.0
	var v := {"wave_n": n, "waves": _w_send, "t": fmod(_rt, 1000.0), "aspect": vs.x / maxf(1.0, vs.y), "flash": Color(_fl_col.r, _fl_col.g, _fl_col.b, flash_a), "hurt": Vector4(_hurt.x, _hurt.y, 1.0, _hurt_s * (.55 + .45 * _flash_set)), "chroma": _chroma * .030 + _speed * .0035 + _od * .003 + _focus * .002, "blur": (_speed * .5 + _burst * .8) * mb, "punch": _punch * (.35 + .65 * _flash_set), "speed": (maxf(_speed, _burst * .85)) if _lines_on else 0.0, "focus": _focus, "ripple": _ripple, "od": _od, "od_start": _od_start, "glitch": gk, "low_hp": low, "sat": _sat, "heat": _heat, "tint": Vector3(_tint.r, _tint.g, _tint.b)}
	for key in v: _pm.set_shader_parameter(key, v[key])

# ---------------------------------------------------------------- warm up: draw everything once, tiny, behind the menu, so that the first fight does not stutter
func warmup() -> void: _warm = 0; _warm_done = false
func _warming() -> void:
	_warm += 1
	if _warm == 1:
		if not is_instance_valid(_cam): _warm_cam = Camera3D.new(); root.add_child(_warm_cam); _warm_cam.make_current(); _cam = _warm_cam; _cam_pos = Vector3.ZERO
		for s in ["", "metal", "ghost", "crystal", "flesh"]:
			var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3.ONE * .004; m.mesh = b; m.material_override = enemy_material(Color(1, .2, .5), s); m.add_to_group("fx_warm"); root.add_child(m)
	if _warm <= 5:
		var b := _cam.global_basis if is_instance_valid(_cam) else Basis(); var p := _cam_pos - b.z * 2.0; var c := Color(.02, .02, .03); var n := now - .01
		for m in get_tree().get_nodes_in_group("fx_warm"): m.global_position = p
		_spr.put(p, Vector3(.01, .01, 0), Vector3.ZERO, Vector3(1, .1, .1), c, n, 1.0, .5, 1); _ball.put(p, Vector3(.01, 9, 0), Vector3.ZERO, Vector3.ZERO, c, n - .2, 1.0, .5, 0); _bub.put(p, Vector3(.01, 0, 0), Vector3.ZERO, Vector3.ZERO, c, n, 1.0, .5, 0); _ring.put(p, Vector3(.01, 0, 0), Vector3(0, .01, 0), Vector3.ZERO, c, n, 1.0, .5, 2)
		_sparks(p, c, 20, .01, 1.0, .002); _sparks(p, c, 3, .01, 1.0, .002); _shards(p, c, 4, Vector3.ZERO, .01, .003, .01); _beam.put(p, b.x * .01, Vector3(.001, 0, 0), Vector3.ZERO, c, n, 1.0, .5, 0); _bolt.put(p, b.x * .01, Vector3(.001, 0, 0), Vector3.ZERO, c, n, 1.0, .5, 0); _wall.put(p, b.y * .01, Vector3(.01, 0, 0), Vector3.ZERO, c, n, 1.0, .5, 0)
		_tear.put(p, b.y * .01, Vector3(.01, 0, 0), Vector3.ZERO, c, n, 1.0, .5, 0); _dec.put(p, b.x * .01, b.y * .01, b.z * .01, c, n, 1.0, .5, 2); _num.put(p, Vector3(1, .001, 0), Vector3.ZERO, Vector3.ZERO, c, n, 1.0, 1.0, 0)
		for p2 in _pools: p2.mat.set_shader_parameter("now", now)
		var h: Hole = _holes[0]; h.global_position = p; h.mesh.global_position = p; h.mesh.set_instance_shader_parameter("size", .003); h.age = .5; h.life = 2.0; h.visible = true
		_lights[0].position = p; _lights[0].light_energy = .01; _lights[0].visible = true; _l_t[0] = .0
	else:
		for m in get_tree().get_nodes_in_group("fx_warm"): m.queue_free()
		if is_instance_valid(_warm_cam): _warm_cam.queue_free(); _warm_cam = null; _cam = null
		_warm = 0; _warm_done = true; clear()
