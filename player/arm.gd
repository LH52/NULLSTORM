class_name PlayerArm extends Node3D
## One gauntlet: dark chrome with lines of light. The wrist is the origin, fingers point to -Z, the back of the hand to +Y.
var right := false
var _fingers: Array = []          ## [[joint nodes], ...]; the thumb is last
var _curl := [0.4, 0.4, 0.4, 0.4, 0.3]
var _spread := 0.0
var _core: MeshInstance3D
var _mat: ShaderMaterial
var _ring: Node3D
static var _shared := {}
## joint bend per finger (0 straight .. 1 closed), thumb, spread
const POSES := {"grip": [0.5, 0.78, 0.82, 0.86, 0.55, 0.0], "fist": [1.0, 1.0, 1.0, 1.0, 0.85, 0.0], "flat": [0.05, 0.02, 0.02, 0.06, 0.05, 0.5], "open": [0.22, 0.16, 0.2, 0.28, 0.1, 1.0], "grab": [0.62, 0.7, 0.72, 0.75, 0.7, 0.1], "rest": [0.3, 0.42, 0.5, 0.56, 0.35, 0.25]}
const CODE := "shader_type spatial; render_mode fog_disabled;
global uniform vec4 accent_a : source_color; global uniform vec4 accent_b : source_color; global uniform float beat; global uniform float overdrive; global uniform float world_time; global uniform float intensity;
uniform float glow = 1.0; varying vec3 m;
void vertex(){ m = COLOR.rgb; }
void fragment(){
 vec3 n = normalize(NORMAL); vec3 w = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz); float fr = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
 vec3 a = accent_a.rgb; vec3 b = accent_b.rgb;
 float hz = w.y - 0.12 * sin(w.x * 3.0 + w.z * 2.0); vec3 sky = mix(b * 0.5, a * 0.6, smoothstep(-0.6, 0.6, w.y)) * (smoothstep(0.02, 0.10, hz) * smoothstep(0.55, 0.12, hz) * 0.55 + smoothstep(-0.75, -0.55, hz) * smoothstep(-0.25, -0.5, hz) * 0.35) + vec3(0.85, 0.92, 1.0) * (smoothstep(0.035, 0.0, abs(hz - 0.62)) * 0.5 + smoothstep(0.02, 0.0, abs(hz - 0.5)) * 0.25);
 float along = UV.y; float line = smoothstep(0.03, 0.012, abs(UV.x - 0.25)) * m.r;
 float rows = along * 7.0; float cells = UV.x * 8.0 + 0.5 * step(0.5, fract(rows * 0.5)); float sc = step(0.01, m.g);
 float seam = max(smoothstep(0.05, 0.02, abs(fract(rows) - 0.5)), smoothstep(0.07, 0.03, abs(fract(cells) - 0.5))) * sc; float cell = fract(sin(dot(vec2(floor(rows + 0.5), floor(cells + 0.5)), vec2(12.9, 78.2))) * 43758.5) * sc;
 float vent = step(0.8, cell) * smoothstep(0.3, 0.45, abs(fract(rows * 6.0) - 0.5) ) * (1.0 - seam);
 float flow = 0.55 + 0.45 * sin(along * 9.0 + world_time * (6.0 + intensity * 10.0)); vec3 c = mix(a, b, clamp(0.5 + 0.5 * sin(along * 3.0 + world_time), 0.0, 1.0) * 0.55); c = mix(c, vec3(1.0, 0.85, 0.4), overdrive * 0.7);
 ALBEDO = vec3(0.012, 0.012, 0.025) * (1.0 - seam * 0.9) * (1.0 + cell * 2.0); METALLIC = 0.85; ROUGHNESS = 0.2 + cell * 0.25; SPECULAR = 0.6;
 EMISSION = sky * (0.30 + 0.7 * fr) * (1.0 - seam) * (1.0 - cell * 0.6) + c * vent * 0.55 * glow + a * fr * fr * 0.5 * (1.0 + overdrive * 3.0) + c * line * (0.5 + flow * 0.8 + beat * 0.8) * glow + c * m.b * (0.6 + beat * 1.2) * glow;
}"
static func material() -> ShaderMaterial:
	if not _shared.has("shader"): _shared.shader = Shader.new(); _shared.shader.code = CODE
	var m := ShaderMaterial.new(); m.shader = _shared.shader; return m
## A tapered rounded box along -Z. rings: [z, half width, half height, y offset]. mask: line, panel seams, full glow
static func tube(rings: Array, mask: Color, square := 3.2) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var seg := 20; var first: float = rings[0][0]; var last: float = rings[-1][0]
	for r in rings:
		for i in seg + 1:
			var a := TAU * i / seg; var c := cos(a); var s := sin(a); var k := pow(pow(absf(c), square) + pow(absf(s), square), -1.0 / square)
			st.set_color(mask); st.set_uv(Vector2(i / float(seg), (r[0] - first) / (last - first))); st.add_vertex(Vector3(c * k * r[1], s * k * r[2] + r[3], -r[0]))
	for j in rings.size() - 1:
		for i in seg:
			var a := j * (seg + 1) + i; var b := a + seg + 1
			for v in [a, a + 1, b, a + 1, b + 1, b]: st.add_index(v)
	for e in 2:                                            # caps
		var r: Array = rings[0] if e == 0 else rings[-1]; var base := 0 if e == 0 else (rings.size() - 1) * (seg + 1); var ci := rings.size() * (seg + 1) + e
		st.set_color(Color(0, 0, mask.b)); st.set_uv(Vector2(0.6, e)); st.add_vertex(Vector3(0, r[3], -r[0]))
		for i in seg:
			for v in ([ci, base + i + 1, base + i] if e == 0 else [ci, base + i, base + i + 1]): st.add_index(v)
	st.generate_normals(); return st.commit()
func _part(key: String, make: Callable, at: Node3D, pos := Vector3.ZERO) -> MeshInstance3D:
	if not _shared.has(key): _shared[key] = make.call()
	var m := MeshInstance3D.new(); m.mesh = _shared[key]; m.material_override = _mat; m.position = pos; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; at.add_child(m); return m
func _ready() -> void:
	scale = Vector3.ONE * 1.2; _mat = material(); var o := 1.0 if not right else -1.0          # the thumb points to the middle of the picture
	var body := Node3D.new(); add_child(body)
	if right: position = Vector3(0.012, -0.055, 0.1); rotation = Vector3(0.1, 0.1, 0.0)        # behind and under the grip of the weapon
	_part("palm", func(): return tube([[-0.012, 0.030, 0.019, 0], [0.0, 0.036, 0.022, 0], [0.045, 0.045, 0.0205, 0.001], [0.085, 0.046, 0.017, 0.001], [0.096, 0.041, 0.011, 0]], Color(0, 0, 0)), body)
	_part("plate", func(): return tube([[0.004, 0.018, 0.003, 0.021], [0.012, 0.028, 0.007, 0.022], [0.06, 0.036, 0.007, 0.0205], [0.078, 0.030, 0.003, 0.018]], Color(1, 0, 0), 5.0), body)
	_part("wrist", func(): return tube([[-0.05, 0.030, 0.026, 0], [-0.03, 0.026, 0.021, 0], [0.0, 0.028, 0.019, 0]], Color(0, 0, 0)), body)
	_part("fore", func(): return tube([[-0.72, 0.050, 0.047, 0.0], [-0.34, 0.051, 0.047, 0], [-0.24, 0.0505, 0.0465, 0], [-0.12, 0.043, 0.038, 0.0], [-0.06, 0.039, 0.034, 0], [-0.052, 0.033, 0.029, 0]], Color(1, 0.7, 0)), body)
	_part("guard", func(): return tube([[-0.36, 0.024, 0.008, 0.050], [-0.34, 0.033, 0.014, 0.050], [-0.13, 0.027, 0.011, 0.042], [-0.085, 0.014, 0.004, 0.038]], Color(1, 0, 0), 4.5), body)
	_ring = Node3D.new(); body.add_child(_ring); _ring.position.z = 0.041
	_part("ring", func(): return tube([[-0.004, 0.0345, 0.0300, 0], [-0.0035, 0.0365, 0.032, 0], [0.0035, 0.0365, 0.032, 0], [0.004, 0.0345, 0.0300, 0]], Color(0, 0, 1)), _ring)
	_core = _part("core", func(): return tube([[0.02, 0.006, 0.002, 0.0285], [0.024, 0.0115, 0.0035, 0.029], [0.044, 0.0115, 0.0035, 0.0285], [0.048, 0.006, 0.002, 0.028]], Color(0, 0, 1), 2.0), body)
	var xs := [0.034, 0.0115, -0.0115, -0.033]; var ls := [0.92, 1.0, 0.95, 0.78]
	for i in 4: _fingers.append(_finger(body, Vector3(xs[i] * o, 0.001, -0.09), ls[i], "f%d" % i))
	var th := Node3D.new(); th.position = Vector3(0.036 * o, -0.006, -0.018); th.rotation = Vector3(-0.15, -0.85 * o, -0.5 * o); body.add_child(th); _fingers.append(_finger(th, Vector3.ZERO, 0.98, "t"))
func _finger(at: Node3D, pos: Vector3, l: float, key: String) -> Array:
	var out := []; var p := at; var q := pos; var lens := [0.046 * l, 0.033 * l, 0.027 * l]; var w := [0.0108, 0.0098, 0.0085]
	for i in 3:
		var j := Node3D.new(); j.position = q; p.add_child(j); var ln: float = lens[i]; var r: float = w[i]
		_part(key + str(i), func(): return tube([[-0.005, r * 0.6, r * 0.6, 0], [0.0, r, r, 0], [ln * 0.45, r * 0.94, r * 0.9, 0], [ln - 0.004, r * 0.9, r * 0.86, 0], [ln + (0.004 if i == 2 else -0.001), r * 0.45, r * 0.45, 0]], Color(0.9 if i < 2 else 0.0, 0, 0.0), 2.6), j)
		if i == 0: _part("knuckle", func(): return tube([[-0.007, 0.005, 0.003, 0.0095], [-0.003, 0.0095, 0.0055, 0.0095], [0.008, 0.0085, 0.005, 0.0095], [0.013, 0.004, 0.002, 0.009]], Color(0, 0, 0), 4.0), j)
		if i == 2: _part("tip", func(): return tube([[0.0, 0.003, 0.001, 0.0082], [0.003, 0.0045, 0.0018, 0.008], [0.014, 0.0035, 0.0018, 0.0075], [0.017, 0.002, 0.001, 0.007]], Color(0, 0, 0.8), 2.5), j)
		out.append(j); p = j; q = Vector3(0, 0, -ln)
	return out
func palm() -> Vector3: return global_transform * Vector3(0, -0.02, -0.12)
func step(dt: float, glow: float, pose: String, _parry: float) -> void:
	var want: Array = POSES[pose]; var k := 1.0 - exp(-dt * 26.0); _spread = lerpf(_spread, want[5], k); var o := 1.0 if not right else -1.0
	for i in 5:
		_curl[i] = lerpf(_curl[i], want[i], k); var c: float = _curl[i]; var f: Array = _fingers[i]
		if i < 4:
			f[0].rotation = Vector3(-c * 1.5, (i - 1.4) * 0.13 * _spread * o, 0); f[1].rotation.x = -c * 1.75; f[2].rotation.x = -c * 1.15
		else: f[0].rotation = Vector3(-c * 0.4, c * 0.9 * o, 0); f[1].rotation.x = -c * 0.9; f[2].rotation.x = -c * 0.9
	_ring.rotation.z += dt * (1.0 + glow); _mat.set_shader_parameter("glow", glow)
