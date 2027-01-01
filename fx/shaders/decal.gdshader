shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "common.gdshaderinc"
// Projects on whatever is inside the box. col0..2 = half axes (x, normal, z). kind: 0 scorch, 1 bullet mark, 2 warning circle, 3 warning line, 4 void stain
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying flat vec4 v_c; varying flat vec4 v_t; varying flat vec3 v_x; varying flat vec3 v_y; varying flat vec3 v_z; varying flat vec3 v_o;
void vertex() {
	float age = now - INSTANCE_CUSTOM.x; float t = age / INSTANCE_CUSTOM.y;
	if (age < 0.0 || t >= 1.0) VERTEX = gone();
	else {
		v_x = MODEL_MATRIX[0].xyz; v_y = MODEL_MATRIX[1].xyz; v_z = MODEL_MATRIX[2].xyz; v_o = MODEL_MATRIX[3].xyz; vec3 p = v_o + v_x * VERTEX.x + v_y * VERTEX.y + v_z * VERTEX.z;
		VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz; v_c = vec4(lin(COLOR.rgb), COLOR.a); v_t = vec4(t, INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.w, age); NORMAL = vec3(0.0, 0.0, 1.0);
	}
}
void fragment() {
	float z = textureLod(depth_tex, SCREEN_UV, 0.0).r; vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0); vec3 w = (INV_VIEW_MATRIX * vec4(q.xyz / q.w, 1.0)).xyz - v_o;
	vec3 l = vec3(dot(w, v_x) / dot(v_x, v_x), dot(w, v_y) / dot(v_y, v_y), dot(w, v_z) / dot(v_z, v_z)); if (abs(l.x) > 1.0 || abs(l.y) > 1.0 || abs(l.z) > 1.0 || z <= 0.0) discard;
	vec2 p = l.xz; float r = length(p); float t = v_t.x; float s = v_t.y; vec3 c = v_c.rgb; vec3 o = vec3(0.0); float a = 0.0; int k = int(v_t.z + 0.5);
	float an = atan(p.y, p.x) * 0.159155; float ed = smoothstep(1.0, 0.7, abs(l.y)); float px = 0.006 + 0.0015 * length(q.xyz / q.w) / length(v_x);
	if (k == 0 || k == 4) {
		float n = n2(p * 0.35 + s * 5.0); float ray = na(vec2(an * 5.0, s * 3.0)); float m = smoothstep(0.95, 0.15, r + (n - 0.5) * 0.7 - (ray - 0.5) * 0.9 * r) * smoothstep(1.0, 0.75, r); float cr = smoothstep(0.58, 0.72, texture(noise_b, p * 0.55 + s).r + m * 0.12) * m;
		float hot = pow(1.0 - t, 2.5); float fd = smoothstep(1.0, 0.6, t); a = m * 0.82 * fd; o = heat_ramp(c, clamp(cr * hot * 1.2, 0.0, 1.0)) * cr * hot * 1.5 + c * smoothstep(0.25, 0.0, abs(m - 0.3)) * hot * hot * 0.7 + c * m * pow(1.0 - t, 12.0) * 1.6; if (k == 4) a = max(a, m * fd);
	} else if (k == 1) { float n = na(vec2(an * 4.0, s * 3.0)); float m = smoothstep(0.25 + n * 0.7, 0.05, r) * smoothstep(1.0, 0.7, r); float hot = pow(1.0 - t, 2.5); a = m * 0.85 * smoothstep(1.0, 0.7, t); float rg = smoothstep(0.1, 0.0, abs(m - 0.35 - t * 0.5)); o = heat_ramp(c, clamp(m * hot * 0.9, 0.0, 1.0)) * (rg + m * hot * 0.5) * hot * 1.4; }
	else {
		// warnings: dark bed, thick border, fill that grows to the border, last moment bright
		float in_t = smoothstep(0.0, 0.08, t); float last = smoothstep(0.82, 0.9, t); float blink = last * (0.6 + 0.4 * sin(v_t.w * 30.0)); float d; float fl; float tick; float len = 1.0;
		if (k == 2) { float R = mix(1.25, 0.97, in_t); d = r - R; fl = r / 0.97; tick = step(0.5, fract(an * 12.0 + v_t.w * 0.35)) * step(abs(r - 0.86), 0.022); }
		else { len = length(v_z) / length(v_x); d = max(abs(p.x) - 0.94, (abs(p.y) - 1.0) * len + 0.06); fl = p.y * 0.5 + 0.5; float ch = fract((p.y * len + abs(p.x) * 0.7) * 0.5 - v_t.w * 1.8); tick = step(0.72, ch) * step(abs(p.x), 0.72) * 0.6; }
		float insd = step(d, 0.0); float bd = smoothstep(0.05 + px, 0.03, abs(d + 0.03)); float gl = exp(-abs(d) * 9.0) * 0.5 * insd; float fill = step(fl, t * 1.02) * insd; float front = smoothstep(0.05 + px, 0.0, abs(fl - t * 1.02)) * insd;
		float hatch = step(0.5, fract((p.x + p.y * len) * (k == 2 ? 6.0 : 1.5))); vec3 b = mix(c, vec3(1.0), 0.25);
		o = b * bd * 3.0 + c * gl + c * fill * (0.42 + hatch * 0.18 + blink * 1.3) + b * front * 2.6 + b * tick * insd * 1.5; a = clamp(insd * 0.72 + bd * 0.95, 0.0, 0.97); o *= in_t; a *= in_t;
	}
	ALBEDO = o * ed * v_c.a; ALPHA = clamp(a * ed * v_c.a, 0.0, 1.0);
}
