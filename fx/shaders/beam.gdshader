shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "common.gdshaderinc"
// col0 = a to b, col1 = (width, 0, 0)
varying flat vec4 v_c; varying flat vec4 v_t; varying float v_near;   // kind 1: steady aim line
void vertex() {
	float age = now - INSTANCE_CUSTOM.x; float t = age / INSTANCE_CUSTOM.y;
	if (age < 0.0 || t >= 1.0) VERTEX = gone();
	else {
		vec3 ab = MODEL_MATRIX[0].xyz; vec3 p = MODEL_MATRIX[3].xyz + ab * UV.y; vec3 to = CAMERA_POSITION_WORLD - p; vec3 s = cross(ab, to); s = dot(s, s) > 0.00001 ? normalize(s) : INV_VIEW_MATRIX[0].xyz;
		float d = length(to); float w = max(MODEL_MATRIX[1].x * 3.0, d * 0.003); p += s * (UV.x * 2.0 - 1.0) * w; VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0);
		v_c = vec4(lin(COLOR.rgb), COLOR.a); v_t = vec4(t, INSTANCE_CUSTOM.z, length(ab) / max(0.05, MODEL_MATRIX[1].x), INSTANCE_CUSTOM.w); v_near = smoothstep(0.1, 0.7, d);
	}
}
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0); float t = v_t.x; float s = UV.y * v_t.z; float n = n2(vec2(s * 0.02 - t * 0.6 + v_t.y, UV.x * 0.2 + v_t.y)); float fade = 1.0 - t;
	if (v_t.w > 0.5) { float on = smoothstep(0.0, 0.1, t) * smoothstep(1.0, 0.97, t); float da = 0.55 + 0.45 * step(0.5, fract(s * 0.02 - now * 3.0)); ALBEDO = v_c.rgb * smoothstep(0.3, 0.1, x) * on * da * (0.8 + t * 2.0) * v_near; ALPHA = smoothstep(0.4, 0.2, x) * on * 0.4 * v_near; }
	else {
	float w = 0.34 * pow(fade, 1.4) + 0.02; float core = smoothstep(w, w * 0.4, x + (n - 0.5) * 0.12); float glow = pow(max(0.0, 1.0 - x), 3.0) * fade * fade;
	float coil = smoothstep(0.1, 0.0, abs(x - 0.25 - 0.45 * abs(sin(s * 0.35 - t * 9.0)) * (0.4 + t))) * fade * smoothstep(0.3, 0.7, n + 0.15); float cap = smoothstep(0.0, 0.5 / max(v_t.z, 1.0), UV.y) ;
	float burn = smoothstep(t * 0.9 - 0.15, t * 0.9, n + 0.05); vec3 o = mix(heat_ramp(v_c.rgb, 0.95), v_c.rgb * 2.2, smoothstep(w * 0.2, w, x)) * core * burn + v_c.rgb * glow * 0.9 + hue(v_c.rgb, 0.6) * coil * 1.4;
	ALBEDO = o * v_near * cap; ALPHA = clamp((core * burn * 0.85 + glow * 0.5 + coil * 0.4) * v_near * cap, 0.0, 0.95);
}
}
