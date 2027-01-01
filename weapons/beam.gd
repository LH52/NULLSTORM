class_name WpnBeam extends MeshInstance3D
## A glowing line in the world that can bend (curve through a middle point) and jump (lightning). Cheap: one strip, all in the shader.
const CODE := "shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never, skip_vertex_transform;
#INC
instance uniform vec3 a; instance uniform vec3 b; instance uniform vec3 m; instance uniform vec4 col : source_color; instance uniform float width = .2; instance uniform float jag = 0.0; instance uniform float fade = 1.0; instance uniform float seed = 0.0; instance uniform float core = 1.0;
varying float len;
vec3 path(float s){ vec3 p = mix(mix(a,m,s),mix(m,b,s),s);
 if (jag > 0.0) { float k = floor(world_time*24.0)+seed; float e = min(s,1.0-s)*4.0; e = min(e,1.0); float l = length(b-a); float q = s*l*.9; vec3 o = vec3(ns(vec3(q,k,1.0)),ns(vec3(q,k,7.0)),ns(vec3(q,k,13.0)))-.5; vec3 o2 = vec3(ns(vec3(q*3.7,k,21.0)),ns(vec3(q*3.7,k,27.0)),ns(vec3(q*3.7,k,33.0)))-.5; p += (o*1.5+o2*.7)*e*jag; }
 return p; }
void vertex(){ float s = UV.y; vec3 p = path(s); vec3 d = path(min(1.0,s+.01))-path(max(0.0,s-.01)); vec3 side = normalize(cross(d, CAMERA_POSITION_WORLD-p)+vec3(1e-6)); p += side*(UV.x-.5)*min(width, distance(p,CAMERA_POSITION_WORLD)*.13); len = length(b-a); VERTEX = (VIEW_MATRIX*vec4(p,1.0)).xyz; NORMAL = vec3(0,0,1); }
void fragment(){ float x = abs(UV.x*2.0-1.0); float n = fbm(vec3(UV.y*len*.7 - world_time*14.0 + seed, x*1.5, world_time*3.0));
 float c = smoothstep(.34,.06,x + (n-.5)*.25)*core; float g = pow(max(0.0,1.0-x),2.2); ALBEDO = (col.rgb*g*(1.0+1.6*n) + mix(col.rgb,vec3(1.0),.75)*c*1.5)*fade; }"
static var _mat: ShaderMaterial
static var _mesh: ArrayMesh
var life := -1.0               ## seconds for one-shot beams
var _all := 1.0
func _init() -> void:
	if _mat == null:
		_mat = ShaderMaterial.new(); _mat.shader = WpnMat.compile(CODE, false)
		var k := WpnKit.new(); const N := 40
		for i in N: k.quad(Vector3(0, 0, i), Vector3(1, 0, i), Vector3(1, 0, i + 1), Vector3(0, 0, i + 1), 0.0, Vector2(0, i / float(N)), Vector2(1, i / float(N)), Vector2(1, (i + 1) / float(N)), Vector2(0, (i + 1) / float(N)))
		_mesh = k.mesh()
	mesh = _mesh; material_override = _mat; cast_shadow = SHADOW_CASTING_SETTING_OFF; top_level = true; custom_aabb = AABB(Vector3.ONE * -3000, Vector3.ONE * 6000); physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	set_instance_shader_parameter("seed", randf() * 100.0); visible = false
func _ready() -> void: set_process(life > 0.0)          # only one-shot beams have a clock
func line(a: Vector3, b: Vector3, col: Color, width := 0.2, mid = null, jag := 0.0, fade := 1.0) -> void:
	visible = true
	set_instance_shader_parameter("a", a); set_instance_shader_parameter("b", b); set_instance_shader_parameter("m", mid if mid != null else (a + b) * 0.5); set_instance_shader_parameter("col", col)
	set_instance_shader_parameter("width", width); set_instance_shader_parameter("jag", jag); set_instance_shader_parameter("fade", fade)
static func burst(parent: Node, a: Vector3, b: Vector3, col: Color, width := 0.2, time := 0.25, jag := 0.0, mid = null) -> WpnBeam:    ## one-shot, fades and frees itself
	var w := WpnBeam.new(); parent.add_child(w); w.line(a, b, col, width, mid, jag); w.life = time; w._all = time; w.set_process(true); return w
func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0: queue_free(); return
	set_instance_shader_parameter("fade", pow(life / _all, 1.5))
