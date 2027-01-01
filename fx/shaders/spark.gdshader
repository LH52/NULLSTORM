shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "common.gdshaderinc"
// One instance is a whole burst. UV2.x = particle number, UV2.y = its rank 0..1 (COLOR.a = how many are shown)
// col0 = direction, col1 = (speed, gravity, size), col2 = surface normal to bounce on (or zero)
// kind = integer part (0 normal, 1 fire, 2 ice, 3 shock, 4 void, 5 inward) + cone 0..0.99 as fraction
varying flat vec3 v_c; varying flat vec2 v_t;
vec3 path(float age, float life, vec3 dir, float sp, float gr, float k, float id, vec3 n) {
	float drag = 2.6; vec3 p;
	if (k == 5.0) { float q = clamp(1.0 - age / life, 0.0, 1.0); p = dir * sp * q * q; float a = q * 2.5; p += cross(up_dir, p) * sin(a) * 0.5; return p; }
	p = dir * sp * (1.0 - exp(-drag * age)) / drag - up_dir * gr * age * age * 0.5;
	if (k == 1.0) p += (vec3(sin(age * 9.0 + id), 0.0, cos(age * 8.0 + id * 2.0)) * 0.25 + up_dir * 1.4) * age;
	if (k == 4.0) { float a = age * 6.0; p = p * (1.0 - smoothstep(0.3, 1.0, age / life) * 0.9) + cross(dir, up_dir) * sin(a + id) * 0.35 * sp * 0.1; }
	if (k == 3.0) p += (h3(floor(age * 30.0) + id) - 0.5) * sp * 0.035;
	if (dot(n, n) > 0.5) { float h = dot(p, n); if (h < 0.0) p -= n * h * 1.45; }
	return p;
}
void vertex() {
	float age = now - INSTANCE_CUSTOM.x; float id = UV2.x + INSTANCE_CUSTOM.z * 517.0; vec3 r = h3(id + 3.0); float life = INSTANCE_CUSTOM.y * (0.35 + 0.65 * r.x);
	if (INSTANCE_CUSTOM.w >= 5.0) life = INSTANCE_CUSTOM.y * (0.6 + 0.4 * r.x);
	float t = age / life;
	if (age < 0.0 || t >= 1.0 || UV2.y > COLOR.a) VERTEX = gone();
	else {
		vec3 b = MODEL_MATRIX[1].xyz; float k = floor(INSTANCE_CUSTOM.w); float cone = fract(INSTANCE_CUSTOM.w); vec3 dir = normalize(on_sphere(id) * (1.0 - cone) + MODEL_MATRIX[0].xyz * cone + vec3(0.0001));
		vec3 n = MODEL_MATRIX[2].xyz; float sp = b.x * (k == 5.0 ? 0.6 + 0.4 * r.y : 0.25 + 1.0 * r.y * r.y);
		vec3 o = MODEL_MATRIX[3].xyz; vec3 p0 = o + path(age, life, dir, sp, b.y, k, id, n); float dt = 0.02 + 0.03 * (1.0 - t); vec3 p1 = o + path(max(0.0, age - dt), life, dir, sp, b.y, k, id, n);
		vec3 v0 = (VIEW_MATRIX * vec4(p0, 1.0)).xyz; vec3 v1 = (VIEW_MATRIX * vec4(p1, 1.0)).xyz; float d = max(0.1, -v0.z);
		float w = max(b.z * (0.5 + r.z) * (1.0 - t * t), d * 0.0011); if (k == 2.0) w *= 1.3;
		vec2 al = v0.xy - v1.xy; float l = length(al); al = l > 0.0005 ? al / l : vec2(0.0, 1.0); vec2 si = vec2(-al.y, al.x);
		vec3 vp = mix(v1, v0, UV.y); vp.xy += si * (UV.x * 2.0 - 1.0) * w + al * (UV.y * 2.0 - 1.0) * w; VERTEX = vp; NORMAL = vec3(0.0, 0.0, 1.0);
		float near = smoothstep(0.25, 1.2, d); float fl = 0.75 + 0.5 * h1(id + floor(age * 20.0));
		v_c = hue(lin(COLOR.rgb), (r.z - 0.5) * 0.7) * near * fl; v_t = vec2(t, k);
	}
}
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0); float a; 
	if (v_t.y == 2.0) a = step(x, min(UV.y, 1.0 - UV.y) * 2.2); else a = smoothstep(1.0, 0.0, x / max(0.05, UV.y)) * smoothstep(1.0, 0.9, UV.y);
	float h = a * (0.35 + UV.y * 0.75) * (1.0 - v_t.x * 0.7); ALBEDO = heat_ramp(v_c, clamp(h, 0.0, 1.0)) * smoothstep(0.0, 0.25, a) * 1.3; ALPHA = min(1.0, a * 1.4) * 0.8;
}
