shader_type spatial;
// A mite bursts: star of needles. CUSTOM: birth time, seed, size
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled;
uniform float now = 0.0;
global uniform vec4 accent_a : source_color;
global uniform vec4 accent_b : source_color;
varying float age; varying vec3 col;
void vertex(){
	age = clamp((now - INSTANCE_CUSTOM.x) / 0.32, 0.0, 1.0); vec3 c = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	float s = INSTANCE_CUSTOM.z * (0.35 + 1.5 * (1.0 - pow(1.0 - age, 3.0))) * step(age, 0.999); float a = INSTANCE_CUSTOM.y * 6.28; mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	c.xy += m * VERTEX.xy * s; VERTEX = c; col = mix(accent_a.rgb, accent_b.rgb, INSTANCE_CUSTOM.y);
}
void fragment(){
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x); float ray = pow(abs(cos(a * 3.5)), 18.0) * smoothstep(1.0, 0.2, r) * smoothstep(age * 0.9 - 0.25, age * 0.9 + 0.05, r);
	float ring = exp(-abs(r - age * 0.75) * 24.0); ALBEDO = mix(col, vec3(1.0), (1.0 - age) * 0.5) * (ray * 2.2 + ring * 1.2 + exp(-r * 9.0) * (1.0 - age) * 3.0) * (1.0 - age * age) * 1.6;
}
