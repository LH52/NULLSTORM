class_name UpLooks
## Shared shaders and meshes of things that upgrades create.
const GHOST := "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back; global uniform float beat; void fragment(){ float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0); float l = 0.6 + 0.4 * sin(FRAGCOORD.y * 0.9 + TIME * 14.0); ALBEDO = COLOR.rgb * (0.12 + f * 1.8 + beat * 0.15) * l; ALPHA = COLOR.a; }"
const PLANET := "shader_type spatial; render_mode unshaded, shadows_disabled; varying vec3 o; varying vec4 c; void vertex(){ o = VERTEX; c = COLOR; } void fragment(){ vec3 q = normalize(o); float b = sin(q.y * 11.0 + sin(q.x * 5.0 + c.r * 20.0) * 1.3 + sin(q.z * 7.0) * 0.8); float l = clamp(dot(NORMAL, normalize(vec3(0.3, 0.7, 0.6))), 0.0, 1.0); float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5); ALBEDO = mix(c.rgb * 0.08, c.rgb * 0.6, smoothstep(-0.2, 0.5, b)) * (0.25 + l) + c.rgb * f * 1.5; }"
const SUN := "shader_type spatial; render_mode unshaded, shadows_disabled; global uniform float beat; varying vec3 o; float w(vec3 p){ return sin(p.x * 3.1 + sin(p.y * 4.3 + TIME)) * sin(p.y * 3.7 + sin(p.z * 3.9 - TIME * 1.3)) * sin(p.z * 4.1 + sin(p.x * 3.3 + TIME * 0.7)); } void vertex(){ o = normalize(VERTEX); } void fragment(){ float n = w(o * 2.0) + 0.5 * w(o * 5.0 + 3.0); float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0); vec3 hot = vec3(1.0, 0.78, 0.35); vec3 dark = vec3(0.9, 0.12, 0.02); ALBEDO = mix(dark, hot, smoothstep(-0.35, 0.45, n)) * (2.2 + beat) + vec3(1.0, 0.35, 0.05) * f * 4.0; }"
const SOLID := "shader_type spatial; render_mode unshaded, shadows_disabled; void fragment(){ float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5); ALBEDO = mix(COLOR.rgb * 0.12, COLOR.rgb * 1.9, clamp(f * 1.4 + 0.05, 0.0, 1.0)); }"
static var _mats := {}
static var _meshes := {}
static func mat(code: String) -> ShaderMaterial:
	if not _mats.has(code):
		var h := Shader.new(); h.code = code; var m := ShaderMaterial.new(); m.shader = h; _mats[code] = m
	return _mats[code]
static func _join(parts: Array) -> ArrayMesh:             # [[mesh, position, scale, rotation]]
	var t := SurfaceTool.new()
	for q in parts: t.append_from(q[0], 0, Transform3D(Basis.from_euler(q[3] if q.size() > 3 else Vector3.ZERO).scaled(q[2] if q.size() > 2 else Vector3.ONE), q[1]))
	return t.commit()
static func _ball(r: float, seg := 16, rings := 8) -> SphereMesh:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2.0; s.radial_segments = seg; s.rings = rings; return s
static func _rod(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new(); c.radius = r; c.height = h; c.radial_segments = 10; c.rings = 3; return c
static func _box(v: Vector3) -> BoxMesh:
	var b := BoxMesh.new(); b.size = v; return b
static func mesh(k: String) -> Mesh:
	if _meshes.has(k): return _meshes[k]
	var m: Mesh
	match k:
		"you":                                                # a storm in human shape, running, gun out. Origin at the hips, looks along -Z
			m = _join([[_ball(0.17), Vector3(0, 0.72, -0.08)], [_rod(0.21, 0.72), Vector3(0, 0.3, 0), Vector3(1.15, 1, 0.8), Vector3(-0.2, 0, 0)],
				[_rod(0.085, 0.62), Vector3(0.2, 0.36, -0.28), Vector3.ONE, Vector3(-1.35, 0, 0)], [_rod(0.085, 0.62), Vector3(-0.2, 0.3, -0.2), Vector3.ONE, Vector3(-1.0, 0, 0.3)],
				[_rod(0.1, 0.9), Vector3(0.12, -0.36, -0.16), Vector3.ONE, Vector3(-0.6, 0, 0)], [_rod(0.1, 0.9), Vector3(-0.12, -0.36, 0.2), Vector3.ONE, Vector3(0.7, 0, 0)],
				[_box(Vector3(0.1, 0.14, 0.75)), Vector3(0.18, 0.42, -0.75)]])
		"ghost":                                              # a risen enemy: a hooded comet
			var c := CylinderMesh.new(); c.top_radius = 0.0; c.bottom_radius = 0.45; c.height = 1.5; c.radial_segments = 10; c.rings = 1
			m = _join([[_ball(0.45, 12, 6), Vector3.ZERO], [c, Vector3(0, 0.1, 0.75), Vector3.ONE, Vector3(PI / 2, 0, 0)], [_ball(0.1, 6, 4), Vector3(0.17, 0.1, -0.42)], [_ball(0.1, 6, 4), Vector3(-0.17, 0.1, -0.42)]])
		"pet":
			m = _join([[_ball(0.22, 5, 3), Vector3.ZERO, Vector3(0.8, 0.7, 1.4)], [_box(Vector3(0.7, 0.03, 0.14)), Vector3(0, 0.08, 0.05), Vector3.ONE, Vector3(0, 0.5, 0.2)], [_box(Vector3(0.7, 0.03, 0.14)), Vector3(0, 0.08, 0.05), Vector3.ONE, Vector3(0, -0.5, -0.2)]])
		"drone":
			var t := TorusMesh.new(); t.inner_radius = 0.3; t.outer_radius = 0.38; t.rings = 18; t.ring_segments = 6
			m = _join([[_ball(0.17, 10, 6), Vector3.ZERO], [t, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0)], [_box(Vector3(0.06, 0.06, 0.6)), Vector3(0, -0.12, -0.3)], [_box(Vector3(0.9, 0.03, 0.16)), Vector3(0, 0, 0.1)]])
		_: m = _ball(1.0, 24, 12)
	_meshes[k] = m; return m
