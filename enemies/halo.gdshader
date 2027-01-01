shader_type spatial;
// The glare of an eye or a core
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
instance uniform vec4 tint : source_color = vec4(1.0, 0.2, 0.5, 1.0);
instance uniform float charge = 0.0;
instance uniform float fade = 0.0;
void vertex(){
	float s = length(MODEL_MATRIX[0].xyz) * (1.0 + charge * 0.35);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	VERTEX.z += 0.35; // in front of the eye it belongs to
}
void fragment(){
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = pow(max(0.0, 1.0 - r), 2.6);
	float fl = max(0.0, 1.0 - abs(p.y) * 26.0) * pow(max(0.0, 1.0 - abs(p.x)), 2.0) * (0.25 + charge * 0.8);
	ALBEDO = mix(tint.rgb, vec3(1.0), a * 0.55 + charge * 0.1) * (a * (0.65 + charge * 0.55) + fl) * (1.0 - fade);
}
