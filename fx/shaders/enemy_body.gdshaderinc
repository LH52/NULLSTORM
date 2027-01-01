global uniform float beat; global uniform float world_time; global uniform float overdrive;
uniform vec4 color : source_color = vec4(1.0, 0.2, 0.5, 1.0);
uniform int style = 0;                 // 0 circuit, 1 metal, 2 ghost, 3 crystal, 4 flesh
uniform float density = 1.0;
uniform sampler2D noise_a : repeat_enable, filter_linear_mipmap; uniform sampler2D noise_b : repeat_enable, filter_linear_mipmap;
instance uniform float flash = 0.0; instance uniform float dissolve = 0.0; instance uniform float charge = 0.0;
varying vec3 o_p; varying vec3 o_n;
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec3 hue(vec3 c, float a) { const vec3 k = vec3(0.57735); return max(vec3(0.0), c * cos(a) + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - cos(a))); }
// circuit board: each cell has a straight, bent or ending wire. x = wire, y = energy running through it
vec2 circuit(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p) - 0.5; float h = h21(i); if (h > 0.5) f = vec2(f.y, -f.x); float k = fract(h * 7.0); float d; float s;
	if (k < 0.4) { d = abs(f.x); s = f.y; } else if (k < 0.8) { vec2 q = f.x + f.y > 0.0 ? f : -f; d = abs(q.x + q.y - 0.5) * 0.7071; s = q.x - q.y; } else { d = f.y > 0.0 ? abs(length(f) - 0.14) : abs(f.x); if (f.y <= 0.0 && length(f) < 0.14) d = abs(length(f) - 0.14); s = f.y; }
	float w = fwidth(p.x) + fwidth(p.y); float aa = clamp(w * 0.5, 0.0, 0.25); float l = smoothstep(0.055 + aa, 0.03, d) * smoothstep(0.9, 0.25, w); float e = pow(0.5 + 0.5 * sin(s * 3.14 + h * 6.28 + (i.x + i.y) * 1.7 - world_time * 5.0), 6.0); return vec2(l, l * e);
}
void body(vec3 n, vec3 v, out vec3 alb, out vec3 emi, out float met, out float rou, out float rim) {
	float nv = clamp(dot(n, v), 0.0, 1.0); rim = pow(1.0 - nv, 2.8); vec3 c = color.rgb; vec3 w = abs(normalize(o_n)); vec2 uv = w.x > w.y && w.x > w.z ? o_p.zy : (w.y > w.z ? o_p.xz : o_p.xy); uv *= density;
	vec3 iri = 0.5 + 0.5 * cos(6.28318 * (nv * 0.9 + o_p.y * 0.12 + vec3(0.0, 0.33, 0.67))); alb = mix(vec3(0.012, 0.008, 0.02), iri * mix(c, vec3(1.0), 0.3) * 0.16, 0.35 + rim * 0.65); met = 0.85; rou = 0.28; float pu = 0.55 + 0.9 * beat + overdrive * 0.3;
	if (style == 1) {
		vec2 g = uv * 1.6; vec2 q = abs(fract(g) - 0.5); float seam = smoothstep(0.455, 0.49, max(q.x, q.y)); float pan = h21(floor(g)); alb = mix(vec3(0.16, 0.17, 0.2), c * 0.25, 0.25) * (0.6 + pan * 0.6) * (1.0 - seam * 0.9); rou = 0.2 + pan * 0.25; met = 1.0;
		vec2 ci = circuit(uv * 3.2); float lit = step(0.72, pan); emi = c * (seam * (0.5 + pu * 0.7) + ci.y * lit * 3.0 + rim * 1.5);
	} else if (style == 2) {
		float n1 = texture(noise_a, uv * 0.35 + vec2(0.0, -world_time * 0.12)).r; float sc = 0.5 + 0.5 * sin(o_p.y * 55.0 - world_time * 9.0); emi = c * (rim * 2.6 + smoothstep(0.45, 0.75, n1) * 0.9 * pu + sc * 0.12) + hue(c, 0.8) * pow(rim, 2.0) * 1.5; alb = vec3(0.01); rou = 0.9; met = 0.0;
	} else if (style == 3) {
		float d1 = texture(noise_b, uv * 0.28 + v.xy * 0.10).r; float d2 = texture(noise_a, uv * 0.5 + v.xy * 0.22).r; float vein = smoothstep(0.62, 0.9, d1); alb = hue(c, 0.5) * 0.05 + iri * 0.05; rou = 0.06; met = 0.3; emi = c * (0.10 + d2 * d2 * 0.9 + vein * 1.5 * pu) + hue(c, 0.6) * rim * 2.2 + vec3(1.0) * pow(1.0 - abs(nv - 0.55), 40.0) * 0.5;
	} else if (style == 4) {
		float c1 = texture(noise_b, uv * 0.30 + texture(noise_a, uv * 0.2).r * 0.12).r; float vein = smoothstep(0.58, 0.86, c1); float beatw = 0.4 + 1.2 * pow(0.5 + 0.5 * sin(world_time * 4.0 - length(o_p) * 3.0), 4.0) + beat; alb = mix(hue(c, -0.3) * 0.09, vec3(0.02, 0.0, 0.01), vein); met = 0.1; rou = 0.16; emi = c * (vein * beatw * 1.5 + rim * 1.3 + 0.03);
	} else {
		vec2 a = circuit(uv * 2.3); vec2 b = circuit(uv * 5.1 + 7.3); emi = c * (a.x * (0.35 + pu * 0.55) + a.y * 3.2 + b.x * 0.10 + b.y * 0.9) + c * rim * 2.1 + hue(c, 0.9) * pow(rim, 3.0) * 1.2;
	}
	emi += mix(c, vec3(1.0), 0.5) * charge * (0.5 + rim * 3.0);
	if (dissolve > 0.001) { float q = texture(noise_a, uv * 0.6).r * 0.7 + texture(noise_b, uv * 0.5).r * 0.3; float e = q - dissolve * 1.05 + 0.02; if (e < 0.0) discard; emi += mix(c, vec3(1.0), 0.5) * 5.0 * smoothstep(0.07, 0.0, e); }
	emi = mix(emi, mix(c, vec3(1.0), 0.75) * 1.7, clamp(flash, 0.0, 1.0) * (0.55 + 0.45 * nv));
}
