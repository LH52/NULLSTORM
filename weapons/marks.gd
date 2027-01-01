class_name WpnMarks extends MultiMeshInstance3D
## Lock signs over enemies, always visible, the same size on the screen.
const CODE := "shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never, depth_test_disabled, skip_vertex_transform;
#INC
varying flat vec4 cd; varying flat vec3 cc;
void vertex(){ cd = INSTANCE_CUSTOM; cc = COLOR.rgb; vec4 c = MODELVIEW_MATRIX*vec4(0.0,0.0,0.0,1.0); float s = -c.z*.075*(1.0+(1.0-cd.x)*2.2); float a = (1.0-cd.x)*2.5 + cd.y*world_time; c.xy += mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*VERTEX.xy*max(s,.35); VERTEX = c.xyz; NORMAL = vec3(0,0,1); }
void fragment(){ vec2 p = UV*2.0-1.0; float r = length(p); float d = abs(p.x)+abs(p.y); float q = 0.0;
 if (cd.z < .5) { float an = atan(p.y,p.x); q = smoothstep(.05,.02,abs(r-.72))*step(.35,abs(sin(an*2.0))) + smoothstep(.04,.01,abs(d-.3)) + smoothstep(.1,.05,r); }
 else if (cd.z < 1.5) { q = smoothstep(.07,.0,abs(p.y+p.x*.35)*(1.0+r))*smoothstep(1.0,.6,r) + smoothstep(.05,.02,abs(d-.85)); }
 else { q = smoothstep(.05,.02,abs(max(abs(p.x),abs(p.y))-.7))*step(.4,max(min(abs(p.x),abs(p.y)),0.0)) + smoothstep(.09,.05,r); }
 ALBEDO = cc*q*3.0 + vec3(q*q)*.5; ALPHA = clamp(q,0.0,1.0)*cd.x; }"
static var _mat: ShaderMaterial
func _init() -> void:
	if _mat == null: _mat = ShaderMaterial.new(); _mat.shader = WpnMat.compile(CODE, false)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(2, 2); mm.mesh = q; mm.instance_count = 48; mm.visible_instance_count = 0
	multimesh = mm; material_override = _mat; top_level = true; cast_shadow = SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3.ONE * -3000, Vector3.ONE * 6000); physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; sorting_offset = 50.0
func show_marks(list: Array) -> void:          ## [[pos, progress 0..1, color, style 0 lock / 1 cut / 2 node], ...]
	var n := mini(list.size(), 48); multimesh.visible_instance_count = n
	for i in n:
		var l: Array = list[i]; multimesh.set_instance_transform(i, Transform3D(Basis(), l[0])); multimesh.set_instance_color(i, l[2]); multimesh.set_instance_custom_data(i, Color(l[1], 0.8, l[3] if l.size() > 3 else 0.0, 0))
