shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "common.gdshaderinc"
// A rip in space. col0 = up * half height, col1 = (half width, 0, 0)
varying flat vec4 v_c; varying flat vec2 v_t; varying vec3 v_w;
void vertex() {
	float age = now - INSTANCE_CUSTOM.x; float t = age / INSTANCE_CUSTOM.y;
	if (age < 0.0 || t >= 1.0) VERTEX = gone();
	else {
		vec3 u = MODEL_MATRIX[0].xyz; vec3 o = MODEL_MATRIX[3].xyz; vec3 to = CAMERA_POSITION_WORLD - o; vec3 s = cross(u, to); s = dot(s, s) > 0.0001 ? normalize(s) : vec3(1.0, 0.0, 0.0); vec2 q = UV * 2.0 - 1.0;
		vec3 p = o + u * q.y + s * q.x * MODEL_MATRIX[1].x - normalize(to) * 0.2; v_w = p - CAMERA_POSITION_WORLD; VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0); v_c = vec4(lin(COLOR.rgb), COLOR.a); v_t = vec2(t, INSTANCE_CUSTOM.z);
	}
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float t = v_t.x; float op = smoothstep(0.0, 0.22, t) * smoothstep(1.0, 0.55, t); float ln = smoothstep(0.0, 0.1, t);
	float y = abs(p.y) / ln; float mid = (n2(vec2(p.y * 0.22 + v_t.y * 3.0, v_t.y)) - 0.5) * 0.9; float sd = p.x > mid ? 0.3 : 0.7; float tk = floor(t * 14.0) * 0.07;
	float jag = (n2(vec2(p.y * 0.35 + sd, v_t.y + sd)) - 0.5) * 1.1 + (n2(vec2(p.y * 1.1 + sd, v_t.y + tk)) - 0.5) * 0.7; float w = op * 0.5 * pow(max(0.0, 1.0 - y * y), 0.9) * max(0.12, 0.8 + jag); float d = abs(p.x - mid) - w;
	float inside = smoothstep(0.02, -0.02, d) * step(y, 1.0); float edge = smoothstep(0.055, 0.0, abs(d)) * smoothstep(1.0, 0.8, y); float gl = exp(-max(d, 0.0) * 9.0) * smoothstep(1.0, 0.2, y);
	vec3 v = normalize(v_w); float st = pow(texture(noise_b, v.xy * 2.2 + v.z).r, 18.0); vec3 space = hue(v_c.rgb, -0.9) * smoothstep(0.45, 0.9, n3(v * 7.0 + t)) * 0.55 + vec3(st);
	float f = smoothstep(1.0, 0.75, t); ALBEDO = (space * inside + heat_ramp(v_c.rgb, 0.93) * edge + v_c.rgb * gl * 0.45) * f; ALPHA = clamp(max(inside * 0.96, edge * 0.6) * f, 0.0, 1.0);
}
