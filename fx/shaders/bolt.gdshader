shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "common.gdshaderinc"
// Lightning: main ribbon and branches in one mesh. UV = (side, place 0..1), UV2.x = ribbon (0 main)
// col0 = a to b, col1 = (width, 0, 0)
uniform float flicker = 24.0;
varying flat vec4 v_c; varying flat vec3 v_t; varying float v_s;
vec3 zig(float s, float seed) {        // straight pieces between random points, three sizes
	vec3 o = vec3(0.0); float am = 1.0; float fr = 5.0;
	for (int i = 0; i < 3; i++) { float x = s * fr; float k = floor(x); o += (mix(h3(k + seed * 91.0 + fr), h3(k + 1.0 + seed * 91.0 + fr), fract(x)) - 0.5) * am; am *= 0.45; fr *= 2.3; }
	return o;
}
vec3 at(float s, float br, vec3 ab, float seed) {
	float l = length(ab); float am = min(l * 0.16, 2.6);
	if (br < 0.5) return ab * s + zig(s, seed) * am * smoothstep(0.0, 0.08, s) * smoothstep(1.0, 0.92, s);
	float s0 = 0.08 + 0.8 * h1(br + seed * 17.0); vec3 d = normalize(ab / max(l, 0.01) * 0.9 + on_sphere(br * 7.0 + seed * 31.0)) * l * (0.1 + 0.2 * h1(br * 3.0 + seed));
	return ab * s0 + zig(s0, seed) * am + d * s + (zig(s * 0.5, seed + br) - zig(0.0, seed + br)) * am * 0.6;
}
void vertex() {
	float age = now - INSTANCE_CUSTOM.x; float t = age / INSTANCE_CUSTOM.y; float br = UV2.x; float seed = fract(INSTANCE_CUSTOM.z * 7.31 + floor(age * flicker) * 0.371);
	if (age < 0.0 || t >= 1.0) VERTEX = gone();
	else {
		vec3 ab = MODEL_MATRIX[0].xyz; vec3 o = MODEL_MATRIX[3].xyz; vec3 p = o + at(UV.y, br, ab, seed); vec3 q = o + at(UV.y + 0.03, br, ab, seed); vec3 to = CAMERA_POSITION_WORLD - p; vec3 s = cross(q - p, to); vec3 s0 = cross(ab, to); s0 = dot(s0, s0) > 0.0001 ? normalize(s0) : INV_VIEW_MATRIX[0].xyz; s = dot(s, s) > 0.000001 ? normalize(s) : s0; s = normalize(s * (dot(s, s0) < 0.0 ? -1.0 : 1.0) + s0 * 0.35);
		float w = max(MODEL_MATRIX[1].x, length(to) * 0.0035) * (br < 0.5 ? 1.0 : 0.55 * (1.0 - UV.y)) * 4.0; p += s * (UV.x * 2.0 - 1.0) * w;
		VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0); v_c = vec4(lin(COLOR.rgb), COLOR.a); v_t = vec3(t, br, seed); v_s = smoothstep(0.1, 0.8, length(to));
	}
}
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0); float f = pow(1.0 - v_t.x, 1.2); float core = smoothstep(0.24, 0.1, x); float g = pow(max(0.0, 1.0 - x), 2.5);
	vec3 o = mix(v_c.rgb, vec3(1.0), 0.75) * 4.0 * core + v_c.rgb * g * 1.5; ALBEDO = o * f * v_s; ALPHA = clamp(core + g * 0.5, 0.0, 0.95) * f * v_s;
}
