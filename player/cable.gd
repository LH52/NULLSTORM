class_name PlayerCable extends MeshInstance3D
## The glowing grapple cable: a ribbon that faces the camera. It flies out in a wild wave and snaps straight when it bites.
var end := Vector3.ZERO
var _from := Vector3.ZERO
var _mat: ShaderMaterial
var _t := 0.0
var _fly := 0.1
var _wave := 0.0
var _state := 0               ## 0 hidden, 1 on, 2 fading
var _tip := Vector3.ZERO
var _claw: MeshInstance3D
const N := 64
const CODE := "shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
global uniform vec4 accent_a : source_color; global uniform vec4 accent_b : source_color; global uniform float world_time; global uniform float beat;
uniform vec3 a; uniform vec3 b; uniform float wave; uniform float fade = 1.0; varying float along;
vec3 path(float t, vec3 u, vec3 s, float len){ float env = sin(3.14159 * min(t, 1.0)) ; float ph = t * len * 0.55 - world_time * 42.0; float sag = -env * len * 0.004; return mix(a, b, t) + (s * sin(ph) + u * cos(ph * 0.83)) * wave * env + vec3(0.0, sag, 0.0); }
void vertex(){ float t = VERTEX.z; along = t; vec3 d = b - a; float len = max(length(d), 0.01); d /= len; vec3 s = normalize(cross(d, abs(d.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0))); vec3 u = cross(s, d);
 vec3 p = path(t, u, s, len); vec3 q = path(t + 0.01, u, s, len) - p; vec3 side = normalize(cross(q, CAMERA_POSITION_WORLD - p)); float dist = length(CAMERA_POSITION_WORLD - p); VERTEX = p + side * VERTEX.x * (0.035 + dist * 0.0045); NORMAL = vec3(0.0, 1.0, 0.0); }
void fragment(){ float x = abs(UV.x * 2.0 - 1.0); float core = smoothstep(0.3, 0.08, x); float halo = pow(1.0 - x, 2.5); float run = pow(0.5 + 0.5 * sin(along * 50.0 - world_time * 60.0), 6.0); ALBEDO = (vec3(1.0) * core * 2.0 + mix(accent_a.rgb, accent_b.rgb, along) * halo * (1.6 + run * 3.0 + beat)) ; ALPHA = clamp(core + halo, 0.0, 1.0) * fade; }"
func _ready() -> void:
	top_level = true; cast_shadow = SHADOW_CASTING_SETTING_OFF; extra_cull_margin = 16000.0; visible = false
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in N + 1:
		for s in 2: st.set_uv(Vector2(s, i / float(N))); st.set_normal(Vector3.UP); st.add_vertex(Vector3(s * 2 - 1, 0, i / float(N)))
	mesh = st.commit(); var sh := Shader.new(); sh.code = CODE; _mat = ShaderMaterial.new(); _mat.shader = sh; material_override = _mat
	_claw = MeshInstance3D.new(); var o := SphereMesh.new(); o.radius = 0.12; o.height = 0.34; o.radial_segments = 6; o.rings = 1; _claw.mesh = o; _claw.top_level = true; _claw.cast_shadow = SHADOW_CASTING_SETTING_OFF; _claw.material_override = PlayerArm.material(); add_child(_claw)
func fire(p: Vector3, fly: float) -> void: end = p; _fly = fly; _t = 0.0; _wave = 1.0; _state = 1; visible = true
func drop() -> void: if _state == 1: _state = 2; _t = 0.0; _wave = 0.35; _from = _tip
func update(from: Vector3, to: Vector3, real: float) -> void:
	if _state == 0: return
	_t += real; var fade := 1.0
	if _state == 1:
		end = to; var k := clampf(_t / _fly, 0.0, 1.0); _tip = from.lerp(to, k)
		_wave = lerpf(1.1, 0.0, clampf((_t - _fly * 0.5) / 0.16, 0.0, 1.0)) * clampf(from.distance_to(to) / 25.0, 0.3, 1.0)
	else:
		var k := _t / 0.16; fade = 1.0 - k; _wave = 0.5 * k; _tip = _from.lerp(from, k * k)
		if k >= 1.0: _state = 0; visible = false; return
	global_transform = Transform3D.IDENTITY
	_mat.set_shader_parameter("a", from); _mat.set_shader_parameter("b", _tip); _mat.set_shader_parameter("wave", _wave); _mat.set_shader_parameter("fade", fade)
	var d := _tip - from
	if d.length() > 0.1: _claw.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT) * Basis(Vector3.RIGHT, PI / 2), _tip)
