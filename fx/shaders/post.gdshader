shader_type canvas_item;
render_mode unshaded;
// The last look of the 3D picture, below the UI. Everything here runs in real time
global uniform vec4 accent_a : source_color; global uniform vec4 accent_b : source_color; global uniform float beat; global uniform float intensity;
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D noise_a : repeat_enable, filter_linear_mipmap;
uniform vec4 waves[8]; uniform int wave_n = 0;              // center uv, radius (in screen heights), strength
uniform vec4 flash = vec4(0.0);
uniform vec4 hurt = vec4(0.0);                              // direction xy on the screen, strength, overall red
uniform float t = 0.0; uniform float aspect = 1.78; uniform float chroma = 0.0; uniform float blur = 0.0; uniform float punch = 0.0; uniform float speed = 0.0; uniform float focus = 0.0; uniform float ripple = -1.0;
uniform float od = 0.0; uniform float od_start = 0.0; uniform float glitch = 0.0; uniform float low_hp = 0.0; uniform float sat = 1.0; uniform float heat = 0.0; uniform float hit_tint = 0.0; uniform vec3 tint = vec3(1.0);
uniform int taps = 7; uniform float calm = 0.0;            // calm 1: flash setting is 0
float h1(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void fragment() {
	vec2 uv = UV; vec2 c = (uv - 0.5) * vec2(aspect, 1.0); float r = length(c); vec2 dir = c / max(r, 0.0001); float chr = chroma; vec2 inv = vec2(1.0 / aspect, 1.0);
	for (int i = 0; i < wave_n; i++) {
		vec4 w = waves[i]; vec2 d = (uv - w.xy) * vec2(aspect, 1.0); float l = length(d); float wd = w.z * 0.35 + 0.015; float x = (l - w.z) / wd; float k = exp(-x * x * 3.0) * w.w; uv -= d / max(l, 0.001) * inv * k * sign(x) * 0.5 * min(1.0, abs(x) * 3.0) * 0.8; chr += abs(k) * 0.35;
	}
	if (ripple >= 0.0) { float R = ripple * 1.7; float x = (r - R) * 9.0; float k = exp(-x * x) * (1.0 - ripple); uv -= dir * inv * k * 0.035 * sin(x * 2.5); chr += k * 0.02; }
	if (heat > 0.001) { float hz = heat * smoothstep(0.25, 0.9, r); uv += (vec2(texture(noise_a, UV * vec2(1.6, 0.9) + vec2(0.0, t * 0.22)).r, texture(noise_a, UV * vec2(1.3, 1.1) + vec2(0.4, t * 0.27)).r) - 0.5) * hz * 0.02; }
	float gl_line = 0.0;
	if (glitch > 0.001) {
		float tk = floor(t * 18.0); float row = floor(uv.y * mix(9.0, 34.0, h1(tk))); float g = h2(vec2(row, tk)); float on = step(1.0 - glitch * 0.45, g); uv.x += on * (h2(vec2(row, tk + 7.0)) - 0.5) * 0.14 * glitch; chr += on * 0.035 * glitch;
		vec2 blk = floor(UV * vec2(14.0, 9.0)); float bo = step(1.0 - glitch * 0.06, h2(blk + tk)); uv += bo * (vec2(h2(blk + tk + 3.0), h2(blk + tk + 5.0)) - 0.5) * 0.10; gl_line = on * step(0.93, h1(floor(UV.y * 240.0) + tk * 3.0)) * step(0.5, h2(vec2(floor(UV.x * 24.0), floor(UV.y * 240.0) + tk))) * glitch;
	}
	uv = (uv - 0.5) * (1.0 - punch * 0.06) + 0.5;
	// one loop makes both the motion streaks and the split of colors
	vec3 col; float edge = smoothstep(0.12, 0.8, r); float am = (blur * 0.075 + punch * 0.12) * edge + chr * (0.25 + r * 0.9);
	if (am < 0.0008) col = textureLod(scr, uv, 0.0).rgb;
	else {
		vec3 sum = vec3(0.0); vec3 ws = vec3(0.0); float j = fract(52.98 * fract(dot(FRAGCOORD.xy, vec2(0.0671, 0.00584)))) - 0.5; float cs = clamp(chr * (0.25 + r * 0.9) / am, 0.0, 1.0);
		for (int i = 0; i < taps; i++) { float x = (float(i) + 0.5 + j * 0.9) / float(taps); vec3 sp = mix(vec3(1.0), clamp(vec3(1.5 - abs(x - 0.0) * 3.0, 1.5 - abs(x - 0.5) * 4.0, 1.5 - abs(x - 1.0) * 3.0), 0.0, 1.0), cs); sum += textureLod(scr, uv - dir * inv * am * (x - 0.5), 0.0).rgb * sp; ws += sp; }
		col = sum / max(ws, vec3(0.001));
	}
	// the eye closes when most of the picture is bright, so that enemies stay readable in any fireworks
	vec3 m9 = vec3(0.0); for (int i = 0; i < 5; i++) m9 += textureLod(scr, vec2(0.5) + vec2(float(i % 2) - 0.5, float(i / 2 % 2) - 0.5) * (i == 4 ? 0.0 : 0.5), 7.0).rgb;
	float av = dot(m9 * 0.2, vec3(0.2126, 0.7152, 0.0722)); float shut = smoothstep(0.26, 0.8, av); col = pow(max(col, vec3(0.0)), vec3(1.0 + shut * 1.1)) * (1.0 - shut * 0.28);
	float l = dot(col, vec3(0.2126, 0.7152, 0.0722)); float mx = max(col.r, max(col.g, col.b)); float cs2 = mx - min(col.r, min(col.g, col.b));
	col = mix(vec3(l), col, sat);
	if (focus > 0.001) { float keep = max(smoothstep(0.22, 0.6, cs2), smoothstep(0.6, 0.9, l)); vec3 cold = mix(vec3(l), vec3(0.32, 0.62, 1.0) * l * 1.25, 0.65) * 0.72; vec3 f = mix(cold, col * 1.18, keep); f *= 1.0 - smoothstep(0.35, 1.05, r) * 0.55; col = mix(col, f, focus); }
	float an = atan(c.y, c.x);
	if (speed > 0.01) {
		float id = floor(an * 38.0); float h = h1(id + 100.0); float ph = fract(h * 7.0 + t * (1.5 + h * 2.2)); float st = smoothstep(0.42, 0.0, abs(fract(an * 38.0) - 0.5)) * step(0.66, h); float s0 = mix(0.42, 1.0, ph); float len = 0.28; float m = smoothstep(s0 - 0.02, s0 + len * 0.5, r) * smoothstep(s0 + len, s0 + len * 0.5, r) * smoothstep(0.42, 0.75, r);
		col += mix(accent_a.rgb, vec3(1.0), 0.55) * st * m * speed * speed * 0.55;
	}
	if (od > 0.001) {
		vec3 b = accent_b.rgb; float e = smoothstep(0.62, 1.06, max(abs(UV.x - 0.5) * 1.9, abs(UV.y - 0.5) * 1.9)) * 0.9; float n = textureLod(noise_a, vec2(an * 0.6366, r * 0.7 - t * 0.55), 0.0).r * 0.6 + textureLod(noise_a, vec2(an * 1.5915, r * 1.4 - t * 0.95), 0.0).r * 0.4;
		col = mix(col, clamp((col - 0.5) * 1.12 + 0.5, 0.0, 1.0) * mix(vec3(1.0), mix(b, vec3(1.0), 0.72) * 1.1, 0.7), od); float g = smoothstep(0.0, 0.75, e * 1.15 + n * 0.9 - 1.0); col *= 1.0 - g * 0.6 * od; col += (mix(b * vec3(1.0, 0.8, 1.0), vec3(1.0, 0.72, 0.3), smoothstep(0.35, 0.95, g)) * g * 1.15 + b * smoothstep(0.1, 0.0, abs(g - 0.1)) * step(0.001, g) * 0.35) * od * (0.8 + 0.25 * beat * (1.0 - calm));
	}
	if (od_start > 0.001) { float R = (1.0 - od_start) * 1.5; float in_r = smoothstep(R - 0.02, R + 0.02, r); vec3 iv = 1.0 - col; iv = mix(vec3(dot(iv, vec3(0.33))), iv, 1.4) * mix(accent_b.rgb, vec3(1.0), 0.4); col = mix(col, iv, in_r * smoothstep(0.0, 0.2, od_start) * (1.0 - calm)); col += accent_b.rgb * exp(-abs(r - R) * 26.0) * od_start * mix(1.5, 0.5, calm); }
	float vg = smoothstep(0.45, 1.15, r); col *= 1.0 - vg * 0.42;
	if (hurt.w > 0.001) { float a = pow(max(0.0, dot(dir, hurt.xy)), 3.0) * hurt.z; float band = smoothstep(0.25, 0.72, r); float cr = 0.7 + 0.6 * textureLod(noise_a, vec2(an * 1.27, r * 0.6), 0.0).r; col = mix(col, vec3(1.0, 0.04, 0.12), clamp((a * 0.95 + 0.16) * band * hurt.w * cr, 0.0, 0.68)); }
	if (low_hp > 0.001) { float hb = fract(t * 1.25); float pu = mix(exp(-hb * 7.0) + 0.6 * exp(-abs(hb - 0.22) * 14.0), 0.4, calm); float e = smoothstep(0.38, 1.0, r + (texture(noise_a, c * 0.5 + 0.1).r - 0.5) * 0.25); col = mix(vec3(l), col, 1.0 - low_hp * 0.35); col = mix(col, vec3(0.75, 0.0, 0.08), e * low_hp * (0.35 + 0.4 * pu)); }
	col += accent_a.rgb * gl_line * 0.6; col *= tint; col = mix(col, flash.rgb, flash.a * (0.55 + 0.45 * smoothstep(0.0, 0.8, r)));
	col += (h2(FRAGCOORD.xy + fract(t) * 61.0) - 0.5) * 0.014; COLOR = vec4(col, 1.0);
}
