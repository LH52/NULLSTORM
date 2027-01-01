shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "common.gdshaderinc"
// col0 = (radius, 0, 0)
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec3 v_n; varying flat vec4 v_c; varying flat float v_t;
void vertex() {
	float age = now - INSTANCE_CUSTOM.x; float t = age / INSTANCE_CUSTOM.y;
	if (age < 0.0 || t >= 1.0) VERTEX = gone();
	else { vec3 n = normalize(VERTEX); float e = 1.0 - pow(1.0 - t, 4.0); v_n = n; v_t = t; v_c = vec4(lin(COLOR.rgb), INSTANCE_CUSTOM.z); VERTEX = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + n * MODEL_MATRIX[0].x * e, 1.0)).xyz; NORMAL = mat3(VIEW_MATRIX) * n; }
}
float hexd(vec2 p) { const vec2 s = vec2(1.0, 1.7320508); vec4 c = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5; vec4 h = vec4(p - c.xy * s, p - (c.zw + 0.5) * s); vec2 q = abs(dot(h.xy, h.xy) < dot(h.zw, h.zw) ? h.xy : h.zw); return 0.5 - max(q.x, dot(q, s * 0.5)); }
void fragment() {
	vec3 n = normalize(v_n); float f = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.6);
	vec2 sp = vec2(atan(n.z, n.x) * 3.5, n.y * 7.0); float hx = smoothstep(0.07, 0.01, hexd(sp)) * smoothstep(0.95, 0.6, abs(n.y));
	float no = n3(n * 4.0 + v_c.a * 5.0); float burst = smoothstep(v_t * 1.5 - 0.5, v_t * 1.5 - 0.42, no + 0.02); float edge = burst * (1.0 - smoothstep(v_t * 1.5 - 0.42, v_t * 1.5 - 0.32, no)) * step(0.3, v_t);
	float z = texture(depth_tex, SCREEN_UV).r; vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0); float hit = smoothstep(0.7, 0.0, abs(VERTEX.z - q.z / q.w));
	float fade = 1.0 - v_t * v_t; float near = smoothstep(0.3, 3.0, length(VERTEX));
	vec3 o = v_c.rgb * (f * 2.2 + hx * (0.25 + f * 1.3) + 0.04) + heat_ramp(v_c.rgb, 0.72) * (edge * 0.9 + hit * 0.8);
	ALBEDO = o * burst * fade * near; ALPHA = clamp(f * 0.35 * burst * fade * near, 0.0, 1.0);
}
