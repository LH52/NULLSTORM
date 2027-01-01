shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "common.gdshaderinc"
// Burst of tumbling crystal shards. VERTEX = shard shape, UV/UV2.x.. : UV = edge coordinates, UV2 = (number, rank)
// col0 = push direction * speed, col1 = (burst speed, gravity, size), col2 = (start radius, height stretch, floor distance below or 0)
varying vec3 v_b; varying flat vec4 v_c; varying vec3 v_n;
void vertex() {
	float age = now - INSTANCE_CUSTOM.x; float id = UV2.x + INSTANCE_CUSTOM.z * 311.0; vec3 r = h3(id + 1.0); float life = INSTANCE_CUSTOM.y * (0.45 + 0.55 * r.x); float t = age / life;
	if (age < 0.0 || t >= 1.0 || UV2.y > COLOR.a) VERTEX = gone();
	else {
		vec3 b = MODEL_MATRIX[1].xyz; vec3 c = MODEL_MATRIX[2].xyz; vec3 dir = on_sphere(id + 9.0); float dr = 1.7; float k = (1.0 - exp(-dr * age)) / dr;
		vec3 s = dir * c.x * (0.35 + 0.65 * r.y); s += up_dir * dot(s, up_dir) * (c.y - 1.0);
		vec3 off = s + (dir * b.x * (0.35 + r.z) + MODEL_MATRIX[0].xyz * (0.3 + r.y * 1.0)) * k - up_dir * b.y * age * age * 0.5;
		if (c.z > 0.0) { float h = dot(off, up_dir) + c.z; if (h < 0.0) off -= up_dir * h * (1.0 + 0.35 * exp(-age * 1.5)); }
		vec3 ax = on_sphere(id + 5.0); float a = (4.0 + 14.0 * r.z) * k * 1.6 + id; float sz = b.z * (0.35 + 1.1 * r.x * r.y + 0.3 * r.z) * (1.0 - pow(t, 3.0));
		vec3 v = VERTEX * sz; v = v * cos(a) + cross(ax, v) * sin(a) + ax * dot(ax, v) * (1.0 - cos(a)); vec3 n = NORMAL * cos(a) + cross(ax, NORMAL) * sin(a) + ax * dot(ax, NORMAL) * (1.0 - cos(a));
		VERTEX = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + off + v, 1.0)).xyz; v_n = mat3(VIEW_MATRIX) * n; NORMAL = v_n; v_b = vec3(UV, 1.0 - UV.x - UV.y); if (-(VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + off, 1.0)).z < 0.6 + sz) VERTEX = gone(); v_c = vec4(hue(lin(COLOR.rgb), (r.y - 0.5) * 0.6), t);
	}
}
void fragment() {
	float e = min(v_b.x, min(v_b.y, v_b.z)); float w = fwidth(e); float line = 1.0 - smoothstep(0.03, 0.05 + w * 1.5, e); vec3 n = normalize(v_n); vec3 v = normalize(VIEW);
	float f = pow(1.0 - abs(dot(n, v)), 2.0); float gl = pow(abs(dot(n, normalize(v + vec3(0.4, 0.8, 0.3)))), 24.0); float hot = pow(1.0 - v_c.a, 5.0);
	vec3 c = v_c.rgb; ALBEDO = c * 0.10 + hue(c, 0.7) * f * 0.7 + c * line * (2.2 * (1.0 - v_c.a) + 0.4) + mix(c, vec3(1.0), 0.6) * gl * 1.8 + heat_ramp(c, 0.65) * hot * 0.7;
}
