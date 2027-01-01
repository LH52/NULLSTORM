class_name WorldScenery extends Node3D
## Sky, light, fog, color and everything far away. Also feeds the w_* shader globals, which make the world wake up with the style rank.
const LOOKS := [      # key light, fill light, fog, ambient, exposure, contrast, saturation
	{"key": Color(0.55, 0.75, 1.0), "key_e": 0.55, "key_dir": Vector3(-0.5, -1.0, -0.35), "rim": Color(1.0, 0.15, 0.7), "rim_e": 0.9, "rim_dir": Vector3(0.7, -0.25, 0.6), "fog": Color(0.07, 0.03, 0.13), "fog_d": 0.0035, "amb": Color(0.16, 0.14, 0.32), "amb_e": 0.9, "vol": Color(0.10, 0.03, 0.14), "a": Color(0.0, 0.85, 1.0), "b": Color(1.0, 0.04, 0.55)},
	{"key": Color(1.0, 0.74, 0.42), "key_e": 1.3, "key_dir": Vector3(0.75, -0.42, 0.55), "rim": Color(0.45, 0.25, 1.0), "rim_e": 0.7, "rim_dir": Vector3(-0.6, -0.5, -0.7), "fog": Color(0.07, 0.04, 0.10), "fog_d": 0.0018, "amb": Color(0.20, 0.13, 0.34), "amb_e": 0.8, "vol": Color(0.05, 0.025, 0.08), "a": Color(1.0, 0.62, 0.10), "b": Color(0.52, 0.16, 1.0)},
	{"key": Color(0.90, 1.0, 0.95), "key_e": 1.0, "key_dir": Vector3(0.15, -1.0, -0.25), "rim": Color(0.45, 1.0, 0.1), "rim_e": 0.6, "rim_dir": Vector3(-0.6, 0.35, 0.6), "fog": Color(0.035, 0.055, 0.05), "fog_d": 0.0026, "amb": Color(0.20, 0.25, 0.23), "amb_e": 0.5, "vol": Color(0.03, 0.07, 0.02), "a": Color(0.42, 1.0, 0.05), "b": Color(0.85, 1.0, 0.92)},
	{"key": Color(1.0, 0.42, 0.12), "key_e": 3.4, "key_dir": Vector3(-0.24, -0.40, 0.95), "rim": Color(0.8, 0.08, 0.12), "rim_e": 0.5, "rim_dir": Vector3(0.6, -0.6, -0.6), "fog": Color(0.16, 0.035, 0.01), "fog_d": 0.0034, "amb": Color(0.30, 0.10, 0.07), "amb_e": 0.75, "vol": Color(0.12, 0.025, 0.006), "a": Color(1.0, 0.36, 0.02), "b": Color(1.0, 0.03, 0.10)},
	{"key": Color(0.90, 0.84, 1.0), "key_e": 2.2, "key_dir": Vector3(0.05, -0.5, 0.9), "rim": Color(0.42, 0.16, 1.0), "rim_e": 1.1, "rim_dir": Vector3(0.5, -0.5, -0.8), "fog": Color(0.035, 0.025, 0.08), "fog_d": 0.0022, "amb": Color(0.16, 0.13, 0.30), "amb_e": 0.8, "vol": Color(0.03, 0.02, 0.07), "a": Color(0.86, 0.82, 1.0), "b": Color(0.46, 0.10, 1.0)},
]
static var _shaders := {}
static var _mms := {}              ## far scenery is computed once per session
static var _globals := false
var sector := 0
var quality := 2
var rng := RandomNumberGenerator.new()
var env: Environment
var sun: DirectionalLight3D
var rim: DirectionalLight3D
var lamps: Array = []
var shafts: Array = []
var whales: Array = []
var wake := 0.0
var flow := 0.0
var mad := 0.0
var dark := 0.0                    ## blackout event sets dark_to
var dark_to := 0.0
var boss := 0.0
var boss_to := 0.0
var calm := 0.0
var burst := 0.0                   ## short flash of the whole world (rank up, room cleared)
var look: Dictionary

static func globals() -> void:
	if _globals: return
	_globals = true
	for k in ["w_wake", "w_flow", "w_dark", "w_mad", "w_boss"]: RenderingServer.global_shader_parameter_add(k, RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
	RenderingServer.global_shader_parameter_add("w_cam", RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3.ZERO)
## Shaders with #define variants are put together here and kept for the whole session
static func shader(name: String, sec := 0, q := 2, extra := "") -> Shader:
	globals(); var key := "%s%d%d%s" % [name, sec, q, extra]
	if _shaders.has(key): return _shaders[key]
	var s: Shader
	if name == "sky":
		s = Shader.new(); var low := "HALF_RES" if q >= 2 else "QUARTER_RES"
		s.code = "shader_type sky;\nrender_mode %s;\n#define SECTOR %d\n#define Q %d\n#define PASS_LOW AT_%s_PASS\n#define LOW_COLOR %s_COLOR\n#include \"res://world/shaders/sky.gdshaderinc\"\n" % ["use_half_res_pass" if q >= 2 else "use_quarter_res_pass", sec, q, low, low]
	elif FileAccess.file_exists("res://world/shaders/%s.gdshaderinc" % name) or ResourceLoader.exists("res://world/shaders/%s.gdshaderinc" % name):
		s = Shader.new(); s.code = "shader_type spatial;\n#define SECTOR %d\n#define Q %d\n%s\n#include \"res://world/shaders/%s.gdshaderinc\"\n" % [sec, q, extra, name]
	else: s = load("res://world/shaders/%s.gdshader" % name)
	_shaders[key] = s; return s
static func material(name: String, sec := 0, q := 2, extra := "", p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = shader(name, sec, q, extra)
	if name in ["sky", "gate", "hole", "cloak"]: m.set_shader_parameter("vol", WorldMeshes.volume())
	for k in p: m.set_shader_parameter(k, p[k])
	return m

func setup(s: int, kind: String, r: RandomNumberGenerator) -> void:
	sector = s; quality = int(Save.setting("quality")); rng.seed = 1000 + s; look = LOOKS[s]; physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; flow = r.randf() * 200.0
	var a: Color = look.a; var b: Color = look.b
	if kind == "trial": a = a.lerp(Color(1.0, 0.0, 0.12), 0.8); b = b.lerp(Color(0.6, 0.0, 1.0), 0.8)
	elif kind == "elite": b = b.lerp(Color(1.0, 0.25, 0.02), 0.45)
	Game.set_accents(a, b)
	_environment(kind); call("_far%d" % s); _air()
func _environment(kind: String) -> void:
	env = Environment.new(); var sky := Sky.new(); sky.sky_material = material("sky", sector, quality); sky.radiance_size = Sky.RADIANCE_SIZE_128 if quality >= 1 else Sky.RADIANCE_SIZE_64; sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = look.amb; env.ambient_light_energy = look.amb_e; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 1.0; env.tonemap_white = 7.0
	env.glow_enabled = true; env.glow_normalized = false; env.glow_intensity = 0.55; env.glow_strength = 1.0; env.glow_bloom = 0.02; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE; env.glow_hdr_threshold = 1.0; env.glow_hdr_scale = 1.6; env.glow_hdr_luminance_cap = 9.0
	for i in 7: env.set_glow_level(i, [0.0, 0.7, 0.8, 0.6, 0.45, 0.3, 0.0][i] if quality >= 1 else [0.0, 0.8, 0.8, 0.5, 0.0, 0.0, 0.0][i])
	env.fog_enabled = true; env.fog_light_color = look.fog; env.fog_light_energy = 1.0; env.fog_density = look.fog_d; env.fog_sky_affect = 0.0; env.fog_sun_scatter = 0.0
	env.adjustment_enabled = true; env.adjustment_contrast = 1.06; env.adjustment_saturation = 1.12
	if kind == "trial": env.adjustment_contrast = 1.16; env.fog_light_color = Color(0.16, 0.0, 0.05); env.fog_density *= 1.5
	var w := WorldEnvironment.new(); w.environment = env; add_child(w); _quality()
	sun = DirectionalLight3D.new(); sun.light_color = look.key; sun.light_energy = look.key_e; sun.look_at_from_position(Vector3.ZERO, look.key_dir, Vector3.UP if absf(look.key_dir.normalized().y) < 0.98 else Vector3.RIGHT); sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; sun.light_specular = 0.25 if sector != 4 else 0.04
	sun.shadow_enabled = quality >= 1; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if quality < 3 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance = 110.0; sun.shadow_blur = 1.2; sun.light_angular_distance = 0.0; sun.shadow_opacity = 0.9; add_child(sun)
	rim = DirectionalLight3D.new(); rim.light_color = look.rim; rim.light_energy = look.rim_e; rim.look_at_from_position(Vector3.ZERO, look.rim_dir, Vector3.UP); rim.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; rim.light_specular = 0.08; add_child(rim)
func _quality() -> void:
	env.volumetric_fog_enabled = quality >= 3; env.volumetric_fog_density = 0.008; env.volumetric_fog_albedo = Color(0.9, 0.9, 1.0); env.volumetric_fog_emission = look.vol; env.volumetric_fog_emission_energy = 1.0; env.volumetric_fog_length = 120.0; env.volumetric_fog_anisotropy = 0.5; env.volumetric_fog_ambient_inject = 0.2; env.volumetric_fog_sky_affect = 0.0
	env.ssr_enabled = quality >= 2; env.ssr_max_steps = 40 if quality == 2 else 72; env.ssr_fade_in = 0.12; env.ssr_fade_out = 1.5; env.ssr_depth_tolerance = 0.6
	env.ssao_enabled = quality >= 3; env.ssao_radius = 1.6; env.ssao_intensity = 2.2

func frame(delta: float) -> void:
	var real := delta
	var want := float(Style.rank) / 5.0 + (0.3 if Style.active else 0.0); want = lerpf(want, 0.15, calm); wake = lerpf(wake, want + burst, 1.0 - exp(-real * 2.5)); burst = maxf(0.0, burst - real * 0.8)
	mad = move_toward(mad, 1.0 if Style.rank >= 5 and calm < 0.5 else 0.0, real * 0.8); dark = move_toward(dark, dark_to, real * 0.9); boss = move_toward(boss, boss_to, real * 0.4); flow += delta * (1.0 + wake * 2.2 + mad * 1.5)
	var cam := get_viewport().get_camera_3d(); var rs := RenderingServer
	if cam: rs.global_shader_parameter_set("w_cam", cam.global_position)
	rs.global_shader_parameter_set("w_wake", wake); rs.global_shader_parameter_set("w_flow", flow); rs.global_shader_parameter_set("w_dark", dark); rs.global_shader_parameter_set("w_mad", mad); rs.global_shader_parameter_set("w_boss", boss)
	var lit := (1.0 - dark * 0.93) * (1.0 + wake * 0.35)
	env.glow_intensity = 0.55 + wake * 0.18
	env.adjustment_saturation = 1.12 + wake * 0.10
	sun.light_energy = look.key_e * lit * (1.0 - boss * 0.25); rim.light_energy = look.rim_e * lit * (1.0 + boss * 0.8)
	env.ambient_light_energy = look.amb_e * (1.0 - dark * 0.85) * (1.0 + wake * 0.3)
	var fe := 1.0 - snappedf(dark, 0.5) * 0.9      # any change of the fog makes Godot paint the reflections again (slow), so only in steps
	if env.fog_light_energy != fe: env.fog_light_energy = fe
	for l in lamps: l[0].light_energy = l[1] * lit * (1.0 + 0.5 * wake)
	var t := Time.get_ticks_msec() * 0.001
	for w in whales:
		var n: MeshInstance3D = w.node; w.a += delta * w.speed * (1.0 + wake); var a: float = w.a; var f := func(x: float) -> Vector3: return Vector3(sin(x) * w.r, w.y + sin(x * 2.0 + w.k) * w.r * 0.13, cos(x) * w.r * 0.9)
		var p: Vector3 = f.call(a); var q: Vector3 = f.call(a + 0.05); n.transform = Transform3D(Basis.looking_at(q - p, Vector3.UP.rotated((q - p).normalized(), sin(t * 0.3 + w.k) * 0.25)).scaled(Vector3.ONE * w.size), p)
func lamp(p: Vector3, c: Color, reach: float, e: float) -> void:
	if quality < 1 or lamps.size() >= 5: return
	var l := OmniLight3D.new(); l.position = p; l.light_color = c; l.omni_range = reach; l.light_energy = e; l.omni_attenuation = 1.2; l.light_specular = 0.0; add_child(l); lamps.append([l, e])

# ---- building blocks
## list: [Transform3D without scale, size, custom Color]
func many(mesh: String, list: Array, mat: Material, key := "") -> MultiMeshInstance3D:
	var mm: MultiMesh
	if key != "" and _mms.has(key): mm = _mms[key]
	else:
		var buf := PackedFloat32Array()
		for e in list:
			var x: Transform3D = e[0]; var s: Vector3 = e[1]; var c: Color = e[2]; var b := x.basis; var o := x.origin; buf.append_array([b.x.x * s.x, b.y.x * s.y, b.z.x * s.z, o.x, b.x.y * s.x, b.y.y * s.y, b.z.y * s.z, o.y, b.x.z * s.x, b.y.z * s.y, b.z.z * s.z, o.z, c.r, c.g, c.b, c.a])
		mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = WorldMeshes.get_mesh(mesh); mm.instance_count = list.size(); if list.size() > 0: mm.buffer = buf
		if key != "": _mms[key] = mm
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3.ONE * -2500, Vector3.ONE * 5000); add_child(i); return i
func has(key: String) -> bool: return _mms.has(key)
func cu(a := -1.0, b := 0.0, c := 1.0, d := 0.0) -> Color: return Color(rng.randf() if a < 0.0 else a, b, c, d)
func rf(a: float, b: float) -> float: return rng.randf_range(a, b)
func mega(look_: int, p := {}) -> ShaderMaterial:
	var d := {"noise_tex": WorldMeshes.noise(), "key_dir": -(look.key_dir as Vector3), "key_col": Vector3(look.key.r, look.key.g, look.key.b) * (1.6 if sector != 0 else 0.8)}; d.merge(p, true); return material("mega", sector, 2, "#define LOOK %d" % look_, d)
## A ring of segments around the Y axis of basis b
func hoop(c: Vector3, b: Basis, r: float, n: int, size: Vector3, speed: float, glow: float, keep := 1.0) -> Array:
	var l := []
	for i in n:
		if rng.randf() > keep: continue
		var a := TAU * i / n; var d := Vector3(cos(a), 0, sin(a)); l.append([Transform3D(b * Basis(Vector3.UP, -a), c + b * d * r), Vector3(size.x, size.y, size.z if size.z > 0.0 else TAU * r / n * 0.985), cu(-1, speed, glow)])
	return l
func shaft(mesh: String, x: Transform3D, size: Vector3) -> void: shafts.append([mesh, x, size])
func finish_shafts() -> void:
	var by := {}
	for s in shafts:
		if not by.has(s[0]): by[s[0]] = []
		by[s[0]].append([s[1], s[2], Color(rng.randf(), 0, rng.randf(), 0.35)])
	for m in by: many(m, by[m], material("city", 0))
func whale(r: float, y: float, size: float, speed: float, a: float) -> void:
	var m := MeshInstance3D.new(); m.mesh = WorldMeshes.get_mesh("whale"); m.material_override = material("whale", 0, 2, "", {"phase": a * 3.0}); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 200.0; add_child(m); whales.append({"node": m, "r": r, "y": y, "size": size, "speed": speed, "a": a, "k": a * 5.0})
func column(p: Vector3, r: float, h: float, col: Color, power := 1.0, tilt := Basis()) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = WorldMeshes.get_mesh("tube"); m.material_override = material("beam", 0, 2, "", {"col": col, "power": power}); m.transform = Transform3D(tilt.scaled_local(Vector3(r * 2, h, r * 2)), p); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); return m
func _air() -> void:
	var n: int = [150, 350, 700, 1300][quality]; var p: Dictionary = [
		{"drift": Vector3(-0.6, -16, 0.4), "box": 44.0, "size": 0.035, "stretch": 0.9, "wobble": 0.0, "col": Color(0.25, 0.7, 1.0), "amount": 0.8},
		{"drift": Vector3(0.7, 0.15, 0.4), "box": 60.0, "size": 0.05, "wobble": 1.5, "col": Color(1.0, 0.75, 0.4), "amount": 0.7},
		{"drift": Vector3(0.1, 1.1, 0.0), "box": 50.0, "size": 0.05, "wobble": 1.2, "col": Color(0.6, 1.0, 0.3), "amount": 0.7},
		{"drift": Vector3(0.8, 3.2, 1.6), "box": 50.0, "size": 0.07, "wobble": 1.6, "col": Color(1.0, 0.35, 0.06), "amount": 1.0},
		{"drift": Vector3(0.0, 2.2, -9.0), "box": 60.0, "size": 0.035, "stretch": 0.7, "wobble": 0.4, "col": Color(0.8, 0.75, 1.0), "amount": 0.8}][sector]
	var l := []; for i in n: l.append([Transform3D(), Vector3.ONE, Color()])
	many("quad", l, material("dust", 0, 2, "", p), "air%d" % n)

# ---- 0 NEON ABYSS: a city without end, below and above
func _far0() -> void:
	var l := []; var up := []
	if not has("city"):
		var g := 36.0
		for x in range(-24, 25):
			for z in range(-24, 25):
				var p := Vector2(x * g + rf(-7, 7), z * g + rf(-7, 7)); var d := p.length()
				if d < 96.0 or d > 860.0: continue
				var far := smoothstep(110.0, 420.0, d); var h := rf(-150, -40) + far * (70.0 + 190.0 * pow(rng.randf(), 3.0)); if absf(p.x) < 60.0 and p.y < 0.0 and d < 420.0: h = minf(h, -70.0)      # a canyon of air towards the spire
				var w := rf(15, 29); var w2 := rf(15, 29); l.append([Transform3D(Basis(Vector3.UP, 0.0), Vector3(p.x, h - 190.0, p.y)), Vector3(w, 380, w2), Color(rng.randf(), 0, rng.randf(), rf(0.1, 1.0))])
				if rng.randf() < 0.45: l.append([Transform3D(Basis(), Vector3(p.x, h + 10.0, p.y)), Vector3(w * 0.5, rf(20, 70), w2 * 0.5), Color(rng.randf(), 0, rng.randf(), rf(0.2, 1.0))])
				if rng.randf() < 0.62:
					var h2 := rf(190, 330) - far * rf(0, 130); up.append([Transform3D(Basis(), Vector3(p.x + 12, h2 + 190.0, p.y + 9)), Vector3(rf(16, 34), 380, rf(16, 34)), Color(rng.randf(), 1, rng.randf(), rf(0.1, 0.9))])
	many("box", l + up, material("city", 0), "city")
	# the spire: two needles which almost touch, with a light between them
	var s := []
	for k in 7: var w := 74.0 - k * 9.0; s.append([Transform3D(Basis(Vector3.UP, 0.4 + k * 0.1), Vector3(30, -230 + k * 46.0 + 60, -430)), Vector3(w, 120, w), Color(0.13 * k + 0.05, 0, 0.2, 1.0)]); s.append([Transform3D(Basis(Vector3.UP, 0.4 - k * 0.1), Vector3(30, 520 - k * 42.0, -430)), Vector3(w + 14, 110, w + 14), Color(0.11 * k, 1, 0.8, 1.0)])
	many("box", s, material("city", 0), "spire"); column(Vector3(30, 170, -430), 9, 330, Color(0.5, 0.9, 1.0), 2.2); column(Vector3(30, 170, -430), 26, 400, Color(1.0, 0.1, 0.6), 0.5)
	var m := mega(0, {"pivot": Vector3(30, 165, -430), "axis": Vector3(0.18, 1, 0.1).normalized()}); var tb := Basis(Quaternion(Vector3.UP, Vector3(0.18, 1, 0.1).normalized())); many("box", hoop(Vector3(30, 165, -430), tb, 120, 40, Vector3(10, 7, 0), 0.03, 1.4, 0.9) + hoop(Vector3(30, 165, -430), tb, 152, 52, Vector3(5, 14, 0), -0.02, 1.0, 0.85), m, "spire_rings")
	# tracks and trains
	var t1 := hoop(Vector3(0, -15, 0), Basis(), 104, 72, Vector3(5, 1.4, 0), 0.0, 0.7); var ax2 := Vector3(0.16, 1, 0.08).normalized(); var b2 := Basis(Quaternion(Vector3.UP, ax2)); var t2 := hoop(Vector3(0, 46, -40), b2, 190, 100, Vector3(6, 2, 0), 0.0, 0.5)
	for k in 3:
		for i in 9: var a := TAU * k / 3.0 + i * 0.098; t1.append([Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 104, -11.6, sin(a) * 104)), Vector3(4.2, 4.6, 9.6), cu(0.02 if k % 2 else 0.05, 0.22 + 0.0 * k, 1.6)])
		for i in 12: var a := TAU * k / 3.0 + i * 0.056; var d := b2 * Vector3(cos(a), 0, sin(a)); t2.append([Transform3D(b2 * Basis(Vector3.UP, -a), Vector3(0, 50, -40) + d * 190), Vector3(5, 5.4, 10), cu(0.04, -0.16, 1.6)])
	many("box", t1, mega(0), "trains1"); many("box", t2, mega(0, {"pivot": Vector3(0, 46, -40), "axis": ax2}), "trains2")
	# flying traffic
	if not has("traffic"):
		l = []
		for lane: int in 46:
			var a := rng.randf() * TAU; var dir := Vector3(sin(a), 0, cos(a)) if rng.randf() < 0.5 else (Vector3(1, 0, 0) if lane % 2 == 0 else Vector3(0, 0, 1)); var off := rf(100, 380) * (1.0 if rng.randf() < 0.5 else -1.0); var y := rf(-90, 10) if rng.randf() < 0.6 else rf(60, 190); var side: Vector3 = Vector3.UP.cross(dir); var sp := rf(25, 70) * (1.0 if lane % 2 else -1.0); var hue := rng.randf()
			for i in 26: l.append([Transform3D(Basis.looking_at(dir), side * off + Vector3(rf(-2, 2), y + rf(-1.5, 1.5), 0)), Vector3(1, 1, 900), Color(rng.randf(), sp, hue, rf(0.35, 0.7))])
	many("quad", l, material("traffic"), "traffic")
	l = []
	for i in 11:
		var a := 0.5 + TAU * i / 11.0 + rf(-0.15, 0.15); var r := rf(135, 230); var h := rf(24, 62); l.append([Transform3D(Basis(Vector3.UP, a + PI + rf(-0.3, 0.3)), Vector3(sin(a) * r, rf(-15, 75), cos(a) * r)), Vector3(h * rf(0.5, 1.4), h, 1), Color(rng.randf(), rng.randf(), 0, 0)])
	many("quad", l, material("holo"), "holos")
# ---- 1 SHATTERED ORBIT
func _far1() -> void:
	var c := Vector3(70, 250, -720); var m := MeshInstance3D.new(); m.mesh = WorldMeshes.get_mesh("moon"); m.material_override = material("moon", 1, 2, "", {"noise_tex": WorldMeshes.noise()}); m.transform = Transform3D(Basis(Vector3.UP, 0.25).scaled(Vector3.ONE * 255.0), c); m.extra_cull_margin = 400.0; add_child(m)
	var ax := Vector3(0.34, 1, 0.22).normalized(); var b := Basis(Quaternion(Vector3.UP, ax)); var l := []
	if not has("belt"):
		for i in 1500:
			var a := rng.randf() * TAU; var r := 340.0 + 190.0 * pow(rng.randf(), 0.8) + rng.randfn() * 9.0; if absf(r - 432.0) < 15.0: r += 30.0
			var s := rf(1.2, 4.0) + 15.0 * pow(rng.randf(), 16.0); l.append([Transform3D(Basis(Vector3(rf(-1, 1), 1, rf(-1, 1)).normalized(), rng.randf() * TAU), c + b * Vector3(cos(a) * r, rng.randfn() * 4.5, sin(a) * r)), Vector3(s, s * rf(0.6, 1), s * rf(0.7, 1.3)), cu(-1, 0.018 * 420.0 / r, 0.4 if rng.randf() < 0.1 else 0.0)])
	many("rock2", l, mega(1, {"pivot": c, "axis": ax, "fade": 1500.0}), "belt"); l = []
	if not has("debris"):
		for i in 260:       # a second ring, low, around the arena
			var a := rng.randf() * TAU; var r := rf(95, 330); var s := rf(1.5, 9) + 30.0 * pow(rng.randf(), 9.0); l.append([Transform3D(Basis(Vector3(rf(-1, 1), 1, rf(-1, 1)).normalized(), rng.randf() * TAU), Vector3(cos(a) * r, rf(-95, 75) * (0.3 + r / 330.0), sin(a) * r)), Vector3(s, s * rf(0.6, 1), s), cu(-1, rf(0.006, 0.014), 0.6 if rng.randf() < 0.35 else 0.0, 1.0)])
	many("rock", l, mega(1, {"axis": Vector3(0.05, 1, 0)}), "debris")
	l = []      # what is left of a station: a broken golden ring
	var b2 := Basis(Quaternion(Vector3.UP, Vector3(-0.5, 0.8, 0.3).normalized())); many("box", hoop(Vector3(-230, 70, -330), b2, 130, 46, Vector3(12, 18, 0), 0.02, 1.2, 0.72) + hoop(Vector3(-230, 70, -330), b2, 108, 46, Vector3(3, 6, 0), 0.02, 1.6, 0.6), mega(0, {"pivot": Vector3(-230, 70, -330), "axis": b2.y}), "station")
	whale(205, 62, 120, 0.035, 2.5); whale(150, -38, 70, -0.05, 0.4); whale(260, 120, 165, 0.022, 4.2)
# ---- 2 CHROME HIVE
func _far2() -> void:
	var l := []
	if not has("dome"):
		var n := 2300; var R := 262.0
		for i in n:
			var y := 1.0 - 2.0 * (i + 0.5) / n; if y > 0.80 or y < -0.975: continue
			var r := sqrt(1.0 - y * y); var a := i * 2.399963; var d := Vector3(cos(a) * r, y * 0.86, sin(a) * r); var up := -d.normalized(); var sx := Vector3.UP.cross(up).normalized(); l.append([Transform3D(Basis(sx, up, sx.cross(up)), d * (R + rf(0, 14))), Vector3(rf(17.5, 20.5), rf(50, 80), 19.5), Color(rng.randf(), 0, 0, rf(0.3, 1))])
	many("hex", l, material("hive"), "dome"); l = []
	for i in 15: var a := TAU * i / 15.0 + rf(-0.1, 0.1); var s := rf(6, 15) + (20.0 if i % 5 == 0 else 0.0); var r := rf(100, 165); l.append([Transform3D(Basis(), Vector3(sin(a) * r, rf(-40, 90), cos(a) * r)), Vector3.ONE * s, cu()])
	many("blob", l, material("blob"), "blobs")
	# the worm: hexagonal plates which circle the arena
	var ax := Vector3(0.22, 1, -0.16).normalized(); var b := Basis(Quaternion(Vector3.UP, ax)); l = []
	for i in 58: var a := i * 0.052; var s := 15.0 * (1.0 - absf(i - 20) / 46.0); var d := b * Vector3(cos(a), 0, sin(a)); l.append([Transform3D(b * Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI / 2), d * 172.0 + Vector3(0, 22 + sin(a * 5.0) * 15.0, 0)), Vector3(s, 5.6, s), Color(0.02, 0.09, 1.3, 0)])
	many("hex", l, mega(0, {"axis": ax, "gain": 2.2, "key_col": Vector3(2.2, 2.6, 2.1)}), "worm")
	for i in 3: column(Vector3(sin(i * 2.1 + PI) * 130, 80, cos(i * 2.1 + PI) * 130), 11, 420, Color(0.55, 1.0, 0.25), 0.7)
	column(Vector3(0, 190, 0), 60, 260, Color(0.7, 1.0, 0.6), 0.10)
# ---- 3 BLEEDING SUN
func _far3() -> void:
	var c := Vector3(0.2389, 0.2102, -0.9480) * 900.0; var ax := Vector3(-0.35, 0.9, 0.12).normalized(); var b := Basis(Quaternion(Vector3.UP, ax)); var l := []
	many("box", hoop(c, b, 800, 110, Vector3(34, 22, 0), 0.006, 1.0, 0.8) + hoop(c, b, 735, 100, Vector3(12, 46, 0), 0.006, 0.7, 0.55), mega(2, {"pivot": c, "axis": ax, "fade": 2600.0}), "dyson")
	if not has("fallers"):
		for i in 90: var a := rng.randf() * TAU; var r := rf(105, 420); var s := rf(5, 15); l.append([Transform3D(Basis(Vector3(rf(-1, 1), 0.4, rf(-1, 1)).normalized(), rf(-0.5, 0.5)), Vector3(sin(a) * r, rf(-20, 80), cos(a) * r)), Vector3(s, s * rf(3, 7), s * rf(0.4, 1)), cu(-1, rf(6, 15), 1.0)])
	many("box", l, mega(2, {"fall": 560.0, "fall_dir": Vector3(0.12, 0.96, -0.25).normalized()}), "fallers"); l = []
	if not has("ruins"):
		for i in 34:       # black needles standing in the glow
			var a := rf(-1.5, 1.5) + PI if i < 22 else rng.randf() * TAU; var r := rf(190, 520); var w := rf(16, 50); var h := rf(160, 420); l.append([Transform3D(Basis(Vector3(rf(-1, 1), 0, rf(-1, 1)).normalized(), rf(-0.12, 0.12)) * Basis(Vector3.UP, rng.randf() * TAU), Vector3(sin(a) * r, -230 + h * 0.3 + r * 0.06, cos(a) * r)), Vector3(w, h, w), cu(-1, 0, 1.0)])
	many("hexcone", l, mega(2), "ruins"); l = []
	for i in 9: var a := PI + (i - 4) * 0.42; l.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, rf(-0.12, 0.12)), Vector3(sin(a) * 300, -130 + rf(-20, 20), cos(a) * 300)), Vector3(rf(120, 210), 14, rf(120, 200)), cu(-1, 0, 1.6)])
	many("hex", l, mega(2), "slag")
# ---- 4 EVENT HORIZON
func _far4() -> void:
	var bh := Vector3(0, 0.3240, -0.9461); var l := []
	if not has("stream"):
		var ax := Vector3(0.28, 0.93, 0.3).normalized(); var b := Basis(Quaternion(Vector3.UP, ax))
		for i in 1100:      # everything that was ever here, on its way in
			var t := pow(rng.randf(), 0.7); var a := t * 7.2 + rng.randfn() * 0.06; var r := 620.0 * (1.0 - t) + 90.0; var p := bh * 760.0 * smoothstep(0.0, 1.0, t) + b * Vector3(sin(a) * r * 0.55, rng.randfn() * 7.0 * (1.2 - t), cos(a) * r * 0.55); var s := (rf(1.0, 4.5) + 16.0 * pow(rng.randf(), 12.0)) * (1.15 - t * 0.6)
			if p.length() < 100.0: continue
			l.append([Transform3D(Basis(Vector3(rf(-1, 1), rf(-1, 1), rf(-1, 1)).normalized(), rng.randf() * TAU), p), Vector3(s * rf(0.4, 1.1), s * rf(0.6, 2.4), s * rf(0.3, 1)), cu(-1, 0.0, 0.8 if rng.randf() < 0.3 else 0.1, 1.5)])
	many("box", l, mega(3, {"fade": 1400.0}), "stream"); l = []
	for k in 3:      # broken arches
		var ax := [Vector3(0.9, 0.35, 0.2), Vector3(-0.8, 0.5, 0.3), Vector3(0.15, 0.25, 1.0)][k].normalized() as Vector3; var b := Basis(Quaternion(Vector3.UP, ax)); l.append_array(hoop([Vector3(-150, 0, -170), Vector3(175, 20, -150), Vector3(0, 10, -260)][k], b, [95.0, 120.0, 150.0][k], 34, Vector3([13.0, 16.0, 12.0][k], [9.0, 11.0, 14.0][k], 0), 0.0, 1.0, 0.68))
	for e in l: e[2].a = 2.0
	many("box", l, mega(3), "arches"); l = []
	if not has("towers4"):
		for i in 46: var a := rng.randf() * TAU; var r := rf(105, 360); var h := rf(40, 190); l.append([Transform3D(Basis(Vector3(rf(-1, 1), 0, rf(-1, 1)).normalized(), rf(-0.3, 0.3)) * Basis(Vector3.UP, rng.randf() * TAU), Vector3(sin(a) * r, rf(-130, 60), cos(a) * r)), Vector3(h * 0.13, h, h * 0.05), cu(-1, rf(-0.008, 0.012), 1.0, 2.5)])
	many("box", l, mega(3), "towers4")
