shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "common.gdshaderinc"
// Plasma fireball. Solid with eaten-away holes: crisp, no soft blob. col0 = (radius, growth speed, rise)
varying vec3 v_n; varying flat vec4 v_c; varying flat float v_t; varying flat float v_age; varying flat float v_br;
float field(vec3 n, float s, float age) { return n3(n * 2.3 + s * 7.0 + up_dir * -age * 1.6) * 0.62 + n3(n * 5.5 - s * 3.0 - up_dir * age * 3.0) * 0.38; }
void vertex() {
	float age = now - INSTANCE_CUSTOM.x; float t = age / INSTANCE_CUSTOM.y; vec3 a = MODEL_MATRIX[0].xyz; vec3 wp = MODEL_MATRIX[3].xyz;
	if (age < 0.0 || t >= 1.0 || distance(CAMERA_POSITION_WORLD, wp) < a.x * 1.15) VERTEX = gone();
	else {
		vec3 n = normalize(VERTEX); float e = 1.0 - exp(-t * a.y); float f = field(n, INSTANCE_CUSTOM.z, age);
		wp += n * a.x * e * (0.55 + f * 0.95) + up_dir * a.z * t * t; v_n = n; v_br = COLOR.a; v_c = vec4(lin(COLOR.rgb), INSTANCE_CUSTOM.z); v_t = t; v_age = age;
		VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz; NORMAL = mat3(VIEW_MATRIX) * n;
	}
}
void fragment() {
	vec3 n = normalize(v_n); float f = field(n, v_c.a, v_age) + (n3(n * 13.0 + v_c.a - up_dir * v_age * 4.0) - 0.5) * 0.28;
	float er = mix(-0.2, 0.92, pow(v_t, 0.75)); float h = f - er; if (h < 0.0) discard;
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float cool = smoothstep(0.0, 0.75, v_t); float heat = clamp(h * mix(2.6, 1.5, cool) * (0.45 + face * 0.75) * (1.0 - cool * 0.35), 0.0, 1.0);
	vec3 c = heat_ramp(v_c.rgb, heat); c += v_c.rgb * 3.0 * smoothstep(0.07, 0.0, h);                      // burning edge of each hole
	c = mix(c, c * vec3(0.16, 0.1, 0.2), smoothstep(0.35, 0.9, v_t) * smoothstep(0.05, 0.2, h) * 0.85);   // dark crust at the end
	if (!FRONT_FACING) c = heat_ramp(hue(v_c.rgb, 0.3), 0.55 * (1.0 - v_t));
	ALBEDO = c * v_br;
}
