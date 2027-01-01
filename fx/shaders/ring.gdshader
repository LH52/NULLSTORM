shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "common.gdshaderinc"
// Flat shockwave. col0, col1 = axes with the length of the radius. kind: 0 out, 1 inward, 2 faces the camera
varying flat vec4 v_c; varying flat vec3 v_t;
void vertex() {
	float age = now - INSTANCE_CUSTOM.x; float t = age / INSTANCE_CUSTOM.y;
	if (age < 0.0 || t >= 1.0) VERTEX = gone();
	else {
		vec2 q = UV * 2.0 - 1.0; vec3 x = MODEL_MATRIX[0].xyz; vec3 y = MODEL_MATRIX[1].xyz;
		if (INSTANCE_CUSTOM.w > 1.5) { float r = length(x); x = INV_VIEW_MATRIX[0].xyz * r; y = INV_VIEW_MATRIX[1].xyz * r; }
		VERTEX = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + x * q.x + y * q.y, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0); v_c = vec4(lin(COLOR.rgb), COLOR.a); v_t = vec3(t, INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.w);
	}
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float t = v_t.x; bool inw = v_t.z > 0.5 && v_t.z < 1.5;
	float e = inw ? pow(1.0 - t, 1.5) : 1.0 - pow(1.0 - t, 3.0); float rad = e * 0.94; float an = atan(p.y, p.x) * 0.159155;
	float n = na(vec2(an * 4.0 + v_t.y, r * 0.25 - t * 0.3)); float wob = (na(vec2(an * 2.0, v_t.y)) - 0.5) * 0.05; float d = r - rad + wob * e;
	float w = mix(0.032, 0.008, t); float line = smoothstep(w, 0.0, abs(d)); float tail = inw ? smoothstep(0.35, 0.0, d) * step(0.0, d) : smoothstep(-0.45 * (1.0 - t * 0.5), 0.0, d) * step(d, 0.0);
	float hi = na(vec2(an * 17.0 + v_t.y, r * 0.12 - t * 0.15)) * 0.65 + n * 0.35; float st = tail * tail * smoothstep(0.5, 0.72, hi); float fade = inw ? smoothstep(0.0, 0.3, t) : pow(1.0 - t, 1.3); float px = fwidth(r) * 1.5; line = max(line, smoothstep(px, 0.0, abs(d)) * 0.7);
	vec3 o = heat_ramp(v_c.rgb, 0.8) * line + mix(hue(v_c.rgb, -0.5), v_c.rgb, tail) * st * 1.7; float m = fade * v_c.a * step(r, 1.0) * smoothstep(0.6, 4.0, length(VERTEX));
	ALBEDO = o * m; ALPHA = clamp((st * 0.5 + line * 0.8) * m, 0.0, 1.0);
}
