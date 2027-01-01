shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "common.gdshaderinc"
// col0 = (size start, size end, rotation), col1 = drift velocity, col2 = (stretch x, brightness, softness in m)
// kinds: 0 glow, 1 star flash, 2 smoke of light, 3 flat streak, 4 sharp cross, 5 muzzle petals, 6 ice flake, 7 void swirl
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform bool soft = true;
varying flat vec4 v_col; varying flat vec4 v_a; varying vec3 v_pos;
void vertex() {
	float age = now - INSTANCE_CUSTOM.x; float t = age / INSTANCE_CUSTOM.y;
	if (age < 0.0 || t >= 1.0) { VERTEX = gone(); }
	else {
		vec3 a = MODEL_MATRIX[0].xyz; vec3 c = MODEL_MATRIX[2].xyz;
		float e = 1.0 - pow(1.0 - t, 3.0);
		vec3 wp = MODEL_MATRIX[3].xyz + MODEL_MATRIX[1].xyz * (1.0 - exp(-age * 3.0)) / 3.0;
		vec3 vp = (VIEW_MATRIX * vec4(wp, 1.0)).xyz; float d = max(0.05, -vp.z);
		float s = min(mix(a.x, a.y, e), d * 0.62); float big = s / d;                         // never covers the whole screen
		float r = a.z + (INSTANCE_CUSTOM.w > 1.5 && INSTANCE_CUSTOM.w < 2.5 ? age * (h1(INSTANCE_CUSTOM.z) - 0.5) : 0.0);
		vec2 q = (UV * 2.0 - 1.0) * vec2(c.x, 1.0); q = mat2(vec2(cos(r), sin(r)), vec2(-sin(r), cos(r))) * q;
		vp.xy += q * s; vp.z += min(s * 0.35, d * 0.4);
		VERTEX = vp; NORMAL = vec3(0.0, 0.0, 1.0); v_pos = vp;
		v_col = vec4(lin(COLOR.rgb), COLOR.a * smoothstep(0.1, 0.8, d) * mix(1.0, 0.4, smoothstep(0.22, 0.62, big))); v_a = vec4(t, INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.w, c.z); UV2 = vec2(c.y, age);
	}
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float t = v_a.x; int k = int(v_a.z + 0.5); vec3 c = v_col.rgb; float fade = 1.0 - t; vec3 o = vec3(0.0); float a = 0.0;
	if (k == 0) { float g = exp(-r * r * 4.0) * smoothstep(1.0, 0.6, r); o = c * g * g * fade * fade * 1.6; }
	else if (k == 1) {
		float an = atan(p.y, p.x); float sp = pow(na(vec2(an * 0.9549 * 0.5, v_a.y * 0.37)), 2.0) * 1.7; float w = 0.16 + sp * 0.85;
		float g = pow(max(0.0, 1.0 - r / max(w, 0.02)), 1.6); float core = smoothstep(0.22 * fade, 0.0, r);
		o = heat_ramp(c, clamp(g * 0.75 * (1.0 - t * 0.6) + core * 0.7, 0.0, 1.0)) * smoothstep(0.0, 0.25, g + core) * fade; a = clamp(g * 1.1 + core, 0.0, 0.85) * fade;
	} else if (k == 2) {
		float n = n2(UV * 0.55 + vec2(v_a.y * 3.1, v_a.y * 1.7 + UV2.y * 0.06)) * 0.65 + n2(UV * 1.5 - vec2(v_a.y, UV2.y * 0.1)) * 0.35;
		float m = smoothstep(1.0, 0.1, r); float d = smoothstep(0.0, 0.35, m * (0.45 + n) - 0.3 - t * 0.7);
		float rim = d * (1.0 - smoothstep(0.1, 0.75, m * (0.45 + n) - 0.3 - t * 0.7));
		o = mix(hue(c, -0.5) * 0.22, c * 1.3, rim * fade) * d * fade + c * d * fade * fade * fade * 1.2; a = d * 0.6 * fade;
	} else if (k == 3) { float g = exp(-abs(p.y) * 14.0) * pow(max(0.0, 1.0 - abs(p.x)), 2.0); o = mix(c * 2.0, vec3(3.0), g * g) * g * fade; }
	else if (k == 4) {
		float g = max(0.0, 1.0 - pow(abs(p.x * p.y) * 90.0, 0.5) - r * 0.65); o = heat_ramp(c, clamp(g * 1.3, 0.0, 1.0)) * smoothstep(0.0, 0.1, g) * fade; a = smoothstep(0.0, 0.25, g) * 0.7 * fade;
	} else if (k == 5) {
		float an = atan(p.y, p.x); float n = na(vec2(an * 0.159155 * 2.0, v_a.y)) * 0.55 + na(vec2(an * 0.159155 * 7.0, v_a.y * 3.0)) * 0.45; float w = 0.1 + 0.9 * smoothstep(0.42, 0.78, n);
		float g = max(0.0, 1.0 - r / w); float cut = smoothstep(t * 0.45, t * 0.45 + 0.2, g);
		o = heat_ramp(c, clamp(g * 1.35, 0.0, 1.0)) * cut; a = cut * 0.6;
	} else if (k == 6) {
		float an = mod(atan(p.y, p.x) + v_a.y, 1.0472) - 0.5236; vec2 q = r * vec2(cos(an), abs(sin(an))); float l = smoothstep(0.045, 0.015, q.y) * step(q.x, 0.95);
		for (float i = 0.35; i < 0.9; i += 0.22) l = max(l, smoothstep(0.04, 0.01, abs(q.y - (q.x - i) * 1.3)) * step(i, q.x) * step(q.y, 0.3 * (1.1 - i)));
		o = mix(c, vec3(1.0), 0.4) * l * 2.6 * fade * step(t, 1.2 - r); a = l * 0.9 * fade; o += c * exp(-r * 5.0) * fade;
	} else {
		float an = atan(p.y, p.x); float sw = na(vec2(an * 0.159 * 2.0 + r * 0.9 - t * 0.7, r * 0.35 + v_a.y)); float m = smoothstep(1.0 - t * 0.4, 0.3, r);
		float ho = smoothstep(0.34 * fade, 0.28 * fade, r); float g = smoothstep(0.45, 0.8, sw) * m; o = c * g * 3.0 * fade + heat_ramp(c, 0.9) * smoothstep(0.08, 0.0, abs(r - 0.34 * fade)) * fade; o *= 1.0 - ho; a = max(ho, m * 0.5 * fade);
	}
	float s = 1.0;
	if (soft && v_a.w > 0.0) {
		float z = texture(depth_tex, SCREEN_UV).r; vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0); s = clamp((VERTEX.z - q.z / q.w) / v_a.w + 0.35, 0.0, 1.0);
	}
	s *= v_col.a; ALBEDO = o * UV2.x * s; ALPHA = clamp(a * s, 0.0, 1.0);
}
