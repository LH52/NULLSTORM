shader_type canvas_item;
render_mode unshaded;
// The Null: light bends around it, the storm falls in. Real ray bending, one ray per pixel
uniform vec2 screen = vec2(1920.0, 1080.0);
uniform vec2 center = vec2(0.3, 0.0);      // where the hole is, in half heights
uniform float near = 1.0;                  // camera distance factor
uniform float clock = 0.0;
uniform float flashes = 1.0;
uniform float rage = 0.0;
uniform vec4 ca : source_color = vec4(0.1, 0.85, 1.0, 1.0);
uniform vec4 cb : source_color = vec4(1.0, 0.1, 0.6, 1.0);
uniform sampler2D grain : repeat_enable, filter_linear;
global uniform float beat;
float h1(float n) { return fract(sin(n) * 43758.5453); }
float h3(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
// 3D noise out of a 256 x 256 picture: g is r moved by (37, 17), so one read gives two layers
float n3(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); vec2 q = textureLod(grain, (i.xy + vec2(37.0, 17.0) * i.z + f.xy + 0.5) / 256.0, 0.0).yx; return mix(q.x, q.y, f.z); }
float fb(vec3 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += a * n3(p); p = p * 2.1 + 3.7; a *= 0.5; } return s; }
vec3 sky(vec3 d) {
	vec3 c = vec3(0.0); float n = fb(d * 2.3 + 5.0), m = fb(d * 4.5 - n * 2.0);
	c += ca.rgb * 0.16 * smoothstep(0.45, 0.85, n) + cb.rgb * 0.24 * smoothstep(0.45, 0.9, m) + vec3(0.25, 0.1, 0.7) * 0.18 * n * n;
	for (int k = 0; k < 2; k++) { float s = k == 0 ? 90.0 : 190.0; vec3 q = d * s; vec3 i = floor(q); float r = h3(i + 11.0); vec3 o = fract(q) - 0.5; c += step(0.985, r) * smoothstep(0.32, 0.0, length(o)) * mix(vec3(0.7, 0.85, 1.0), vec3(1.0, 0.6, 0.9), h1(r * 91.0)) * (k == 0 ? 1.5 : 0.8); }
	return c;
}
vec4 disk(vec3 p, vec3 v) {
	float r = length(p.xz); if (r < 2.3 || r > 11.0) return vec4(0.0);
	float a = atan(p.z, p.x); float w = 5.5 / pow(r, 1.5); float t = clock * 1.3;
	// two turning copies, mixed, so that the shear never winds up
	float d = 0.0; for (int k = 0; k < 2; k++) { float ph = fract(t * 0.07 + float(k) * 0.5); float q = a - w * (ph - 0.5) * 14.0; d += (1.0 - abs(ph * 2.0 - 1.0)) * fb(vec3(cos(q) * r * 0.9, r * 2.6, sin(q) * r * 0.9 + float(k) * 9.0)); }
	float ring = 0.6 + 0.4 * sin(r * 7.0 + d * 5.0);
	float den = smoothstep(2.3, 2.9, r) * smoothstep(11.0, 4.0, r) * smoothstep(0.22, 0.78, d) * ring;
	float heat = pow(3.0 / r, 1.7); vec3 c = mix(mix(cb.rgb, vec3(0.35, 0.1, 0.9), smoothstep(5.0, 9.5, r)), ca.rgb, smoothstep(5.2, 2.7, r + d * 1.5)); c = mix(c, vec3(1.0), smoothstep(3.4, 2.4, r) * 0.75);
	vec3 dir = normalize(vec3(-p.z, 0.0, p.x)); float dop = 1.0 + 0.75 * dot(dir, normalize(v)) * -1.0 * clamp(3.4 / r, 0.0, 1.0); dop = pow(max(dop, 0.05), 2.4);
	float arc = pow(max(0.0, sin(a * 3.0 + r * 1.9 - t * 2.0 + d * 6.0)), 40.0) * (0.35 + 0.65 * sin(clock * 2.3 + a * 2.0)) * 0.6 * flashes;     // lightning in the disk
	return vec4(c * (heat * 2.3 * dop * (1.0 + beat * 0.35 + rage) + arc * 3.0), clamp(den * 1.25 + arc * 0.5, 0.0, 1.0));
}
void fragment() {
	vec2 uv = (UV - 0.5) * screen / screen.y * 2.0; uv.y = -uv.y; uv -= center;
	float ya = 0.18 + 0.05 * sin(clock * 0.11), az = clock * 0.03; float dist = 15.0 * near;
	vec3 ro = vec3(sin(az) * cos(ya), sin(ya), cos(az) * cos(ya)) * dist; vec3 f = normalize(-ro); vec3 rr = normalize(cross(f, vec3(0.28, 1.0, 0.0))); vec3 up = cross(rr, f);
	vec3 v = normalize(f * 1.75 + rr * uv.x + up * uv.y); vec3 p = ro; vec3 L = cross(p, v); float h2 = dot(L, L); vec3 col = vec3(0.0); float tr = 1.0; bool fell = false; float mn = 100.0;
	p += v * (fract(sin(dot(FRAGCOORD.xy, vec2(12.9, 78.2))) * 43758.5) * 0.15);
	for (int i = 0; i < 110; i++) {
		float r2 = dot(p, p), r = sqrt(r2); mn = min(mn, r); if (r < 1.0) { fell = true; break; } if (r > 24.0 && dot(p, v) > 0.0) break;
		float dt = clamp(r * 0.085, 0.045, 1.4); vec3 o = p; v += -1.5 * h2 * p / (r2 * r2 * r) * dt; p += v * dt;
		if (o.y * p.y < 0.0) { vec3 q = mix(o, p, o.y / (o.y - p.y)); vec4 d = disk(q, v); col += tr * d.rgb * d.a; tr *= 1.0 - d.a * 0.85; if (tr < 0.02) break; }
	}
	if (!fell && tr > 0.02) col += tr * sky(normalize(v));
	col += mix(ca.rgb, vec3(1.0), 0.5) * 0.35 * exp(-abs(mn - 1.52) * 9.0) * (fell ? 0.0 : 1.0) * tr;         // photon ring
	if (!fell) col += cb.rgb * 0.05 / (0.25 + dot(uv, uv));
	// matter falling in from everywhere
	float a = atan(uv.y, uv.x), l = length(uv);
	for (int k = 0; k < 2; k++) { float n = k == 0 ? 90.0 : 160.0; float id = floor((a / 6.2831 + 0.5) * n + l * 1.5); float s = h1(id * 7.7 + float(k) * 31.0); float z = fract(s * 9.0 + clock * (0.10 + s * 0.16)); float rd = mix(2.6, 0.55, z * z); col += mix(ca.rgb, cb.rgb, s) * smoothstep(0.1 + z * 0.14, 0.0, abs(l - rd)) * smoothstep(0.5, 0.0, abs(fract((a / 6.2831 + 0.5) * n + l * 1.5) - 0.5) * 3.0) * step(0.55, s) * (1.0 - z) * 0.35; }
	col = 1.0 - exp(-col * 1.25); COLOR = vec4(pow(col, vec3(1.08)), 1.0);
}
