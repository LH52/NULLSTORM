shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "common.gdshaderinc"
// Open cylinder. col0 = axis * height, col1 = (radius, 0, 0). kind: 0 warning fence, 1 light pillar from above, 2 shock wall running outward
varying flat vec4 v_c; varying flat vec3 v_t; varying float v_f;
void vertex() {
	float age = now - INSTANCE_CUSTOM.x; float t = age / INSTANCE_CUSTOM.y;
	if (age < 0.0 || t >= 1.0) VERTEX = gone();
	else {
		float k = INSTANCE_CUSTOM.w; vec3 ax = MODEL_MATRIX[0].xyz; vec3 u = normalize(ax); vec3 x = normalize(cross(u, abs(u.x) < 0.8 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0))); vec3 z = cross(u, x); float a = UV.x * 6.283185; vec3 n = x * cos(a) + z * sin(a);
		float r = MODEL_MATRIX[1].x; float h = UV.y; if (k == 2.0) { r *= 1.0 - pow(1.0 - t, 3.0); h *= (1.0 - t) * smoothstep(0.0, 0.1, t); } if (k == 1.0) r *= pow(1.0 - t, 0.7) * (0.6 + 0.5 * smoothstep(0.0, 0.12, t));
		vec3 p = MODEL_MATRIX[3].xyz + n * r + ax * h; VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz; NORMAL = mat3(VIEW_MATRIX) * n; v_c = vec4(lin(COLOR.rgb), COLOR.a); v_t = vec3(t, INSTANCE_CUSTOM.z, k); v_f = smoothstep(1.0, 5.0, length(VERTEX));
	}
}
void fragment() {
	float t = v_t.x; float y = UV.y; vec3 o; float a = 0.0; float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
	if (v_t.z == 0.0) { float bars = step(0.5, fract(UV.x * 48.0 + y * 3.0 - t * 4.0)); float g = pow(1.0 - y, 3.0); o = v_c.rgb * (g * (0.5 + 1.3 * bars * t) + smoothstep(0.06, 0.0, y) * 2.0) * smoothstep(0.0, 0.1, t); a = g * 0.25; }
	else if (v_t.z == 1.0) { float n = n2(vec2(UV.x * 2.0 + v_t.y, y * 0.5 + t * 1.5)); float dn = smoothstep(1.0 - t * 9.0, 1.0 - t * 9.0 + 0.1, y); o = (v_c.rgb * 1.6 * smoothstep(0.3, 0.8, n) + heat_ramp(v_c.rgb, 0.9) * pow(face, 6.0) * 0.8) * dn * pow(1.0 - y, 0.8) * (1.0 - t); a = dn * 0.2 * (1.0 - t); }
	else { float n = n2(vec2(UV.x * 6.0 + v_t.y, y * 0.4 - t)); float m = smoothstep(y - 0.25, y + 0.05, n * (1.1 - y * 0.5)); float e = m * smoothstep(0.5, 0.0, y); o = (heat_ramp(v_c.rgb, 0.45 + e * 0.5) * m * (1.0 - y)) * (1.0 - t); a = m * 0.4 * (1.0 - t); }
	ALBEDO = o * v_f * v_c.a; ALPHA = clamp(a * v_f, 0.0, 1.0);
}
