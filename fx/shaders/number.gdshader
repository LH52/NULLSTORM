shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "common.gdshaderinc"
// Damage number: 6 letter quads per instance, letters drawn from line pieces. INSTANCE_CUSTOM = (birth, life, packed letters 4 bits each, crit)
// col0 = (letter count, size, tilt), col1 = drift
const vec4 SEG[70] = {
	vec4(0,0,1,0), vec4(1,0,1,1), vec4(1,1,0,1), vec4(0,1,0,0), vec4(0,1,0,0),
	vec4(.2,.2,.6,0), vec4(.6,0,.6,1), vec4(.2,1,1,1), vec4(.6,0,.6,1), vec4(.6,0,.6,1),
	vec4(0,0,1,0), vec4(1,0,1,.42), vec4(1,.42,0,1), vec4(0,1,1,1), vec4(0,1,1,1),
	vec4(0,0,1,0), vec4(1,0,.45,.42), vec4(.45,.42,1,.5), vec4(1,.5,1,1), vec4(1,1,0,1),
	vec4(.75,1,.75,0), vec4(.75,0,0,.68), vec4(0,.68,1,.68), vec4(0,.68,1,.68), vec4(0,.68,1,.68),
	vec4(1,0,0,0), vec4(0,0,0,.45), vec4(0,.45,1,.45), vec4(1,.45,1,1), vec4(1,1,0,1),
	vec4(1,0,0,0), vec4(0,0,0,1), vec4(0,1,1,1), vec4(1,1,1,.45), vec4(1,.45,0,.45),
	vec4(0,0,1,0), vec4(1,0,.35,1), vec4(1,0,.35,1), vec4(1,0,.35,1), vec4(1,0,.35,1),
	vec4(0,0,1,0), vec4(1,0,1,1), vec4(1,1,0,1), vec4(0,1,0,0), vec4(0,.48,1,.48),
	vec4(0,1,1,1), vec4(1,1,1,0), vec4(1,0,0,0), vec4(0,0,0,.52), vec4(0,.52,1,.52),
	vec4(0,0,0,1), vec4(1,0,0,.55), vec4(.3,.4,1,1), vec4(0,0,0,1), vec4(0,0,0,1),
	vec4(0,1,0,0), vec4(0,0,.5,.45), vec4(.5,.45,1,0), vec4(1,0,1,1), vec4(1,0,1,1),
	vec4(.5,0,.5,.6), vec4(.5,.98,.5,1), vec4(.5,0,.5,.6), vec4(.5,0,.5,.6), vec4(.5,0,.5,.6),
	vec4(.5,.98,.5,1), vec4(.5,.98,.5,1), vec4(.5,.98,.5,1), vec4(.5,.98,.5,1), vec4(.5,.98,.5,1)
};
varying flat vec4 v_c; varying flat vec3 v_g;
void vertex() {
	float age = now - INSTANCE_CUSTOM.x; float t = age / INSTANCE_CUSTOM.y; int i = int(UV2.x); int g = (int(INSTANCE_CUSTOM.z) >> (i * 4)) & 15; vec3 a = MODEL_MATRIX[0].xyz;
	if (age < 0.0 || t >= 1.0 || float(i) >= a.x || g == 15) VERTEX = gone();
	else {
		vec3 wp = MODEL_MATRIX[3].xyz + MODEL_MATRIX[1].xyz * (1.0 - exp(-age * 4.0)) * 0.4; vec3 vp = (VIEW_MATRIX * vec4(wp, 1.0)).xyz; float d = max(0.4, -vp.z); float cr = INSTANCE_CUSTOM.w;
		float s = a.y * clamp(d * 0.085, 0.2, 4.5); float pop = 1.0 + (cr > 0.5 ? 0.95 : 0.6) * exp(-age * 16.0) * cos(age * 34.0) ; s *= pop * (1.0 - smoothstep(0.72, 1.0, t)); float tl = a.z * exp(-age * 7.0);
		vec2 q = vec2((float(i) - (a.x - 1.0) * 0.5) * 0.86, 0.0) + (UV - 0.5) * vec2(1.35, 1.75); q.x += -(UV.y - 0.5) * 0.28 * -1.0 * -1.0; q = vec2(q.x * cos(tl) - q.y * sin(tl), q.x * sin(tl) + q.y * cos(tl));
		vp.xy += q * s * vec2(1.0, -1.0); VERTEX = vp; NORMAL = vec3(0.0, 0.0, 1.0); v_c = vec4(lin(COLOR.rgb), cr); v_g = vec3(float(g), t, exp(-age * 9.0)); UV = (UV - 0.5) * vec2(1.35, 1.75) / vec2(0.58, 1.06) + 0.5;
	}
}
void fragment() {
	int g = int(v_g.x + 0.5) * 5; float d = 9.0; vec2 p = UV * vec2(0.58, 1.06);
	for (int i = 0; i < 5; i++) { vec4 s = SEG[g + i] * vec4(0.58, 1.06, 0.58, 1.06); vec2 pa = p - s.xy; vec2 ba = s.zw - s.xy; vec2 v = pa - ba * clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0); d = min(d, max(max(abs(v.x), abs(v.y)), (abs(v.x) + abs(v.y)) * 0.75)); }
	float w = fwidth(d) * 0.8; float th = v_c.a > 0.5 ? 0.105 : 0.085; float ink = smoothstep(th + w, th - w, d); float outl = smoothstep(th + 0.075 + w, th + 0.06 - w, d); float glow = exp(-d * 9.0) * v_c.a * 0.35;
	vec3 c = mix(mix(v_c.rgb, vec3(1.0), 0.18), hue(v_c.rgb, -0.3) * 0.9, UV.y) * (v_c.a > 0.5 ? 1.25 : 1.0); c = mix(c, vec3(2.2), v_g.z * 0.8); ALBEDO = c * ink + v_c.rgb * glow; ALPHA = clamp(max(outl * 0.85, ink), 0.0, 1.0);
}
