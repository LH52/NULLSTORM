shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// A card in space: tilts with perspective, the art window is alive, the foil depends on the rarity
uniform vec3 tilt = vec3(0.0);          // radians: x up/down, y left/right, z roll
uniform float depth = 0.0;              // the icon floats above the card
uniform float zoom = 1.0;
uniform vec2 card = vec2(410.0, 600.0);
uniform int layer = 0;                  // 0 card, 1 floating parts
uniform int rarity = 0;
uniform vec4 col : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform vec4 art = vec4(0.05, 0.115, 0.95, 0.475);   // window in uv
uniform float hover = 0.0;
uniform float flash = 0.0;
uniform float fade = 1.0;
uniform float gone = 0.0;               // falls apart
uniform float age = 0.0;
uniform float strobe = 1.0;             // the flash setting
varying vec2 cuv; varying float face;
global uniform float beat;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += a * noise(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }
vec3 hue(float h) { return 0.5 + 0.5 * cos(6.2831 * (h + vec3(0.0, 0.33, 0.67))); }
void vertex() {
	vec3 p = vec3(VERTEX, depth); cuv = UV;
	float cx = cos(tilt.x), sx = sin(tilt.x), cy = cos(tilt.y), sy = sin(tilt.y), cz = cos(tilt.z), sz = sin(tilt.z);
	p = vec3(p.x * cz - p.y * sz, p.x * sz + p.y * cz, p.z);
	p = vec3(p.x, p.y * cx - p.z * sx, p.y * sx + p.z * cx);
	p = vec3(p.x * cy + p.z * sy, p.y, -p.x * sy + p.z * cy);
	face = cx * cy; VERTEX = p.xy * zoom * 1500.0 / (1500.0 - p.z);
}
#define TEX(q) texture(TEXTURE, vec2((clamp((q).x, 0.0, 1.0) + float(layer)) * 0.5, (q).y))
void fragment() {
	vec2 uv = cuv; bool rear = face < 0.0; if (rear) uv.x = 1.0 - uv.x;
	float gl = 0.0;
	if (rarity == 4) { float tt = floor(TIME * 14.0); float row = floor(uv.y * 34.0); gl = step(0.94 - hover * 0.05, hash(vec2(row, tt))) * strobe; uv.x += gl * (hash(vec2(tt, row)) - 0.5) * 0.12; }
	vec2 px = uv * card; float cut = 26.0;
	// the cut corner shape: distance to the edge, inside positive
	float e = min(min(px.x, px.y), min(card.x - px.x, card.y - px.y));
	e = min(e, (px.y + card.x - px.x - cut) * 0.7071); e = min(e, (px.x + card.y - px.y - cut) * 0.7071);
	float aa = fwidth(px.x) + 0.3; float inside = smoothstep(0.0, aa, e);
	vec4 c = vec4(0.0);
	if (layer == 1) {
		if (!rear) { c = TEX(uv); if (rarity == 4) { vec4 r = TEX(uv + vec2(0.008 + gl * 0.03, 0.0)); c = vec4(r.r, c.g, c.b, max(c.a, r.a * 0.8)); } }
	} else if (rear) {
		vec2 q = (uv - 0.5) * card / 60.0; float r = length(q); float a = atan(q.y, q.x); float sp = sin(a * 6.0 + r * 2.0 - TIME * 2.0);
		vec3 k = col.rgb * (0.10 + 0.5 * smoothstep(0.6, 1.0, sp) * exp(-r * 0.35) + 0.9 * smoothstep(0.08, 0.0, abs(r - 1.3)) + smoothstep(3.0, 0.0, e));
		c = vec4(k, 1.0) * inside;
	} else {
		vec3 b = mix(vec3(0.045, 0.03, 0.11), vec3(0.012, 0.008, 0.035), uv.y) + col.rgb * 0.05;
		vec2 w = (uv - art.xy) / (art.zw - art.xy); vec2 look = vec2(tilt.y, -tilt.x);
		if (all(greaterThan(w, vec2(0.0))) && all(lessThan(w, vec2(1.0)))) {
			vec2 q = (w - 0.5) * vec2(1.66, 1.0) + look * 0.7; float r = length(q); float a = atan(q.y, q.x); float t = age * 0.5; vec3 v;
			if (rarity == 0) { float g = smoothstep(0.03, 0.0, abs(fract(q.x * 7.0 + look.x * 2.0) - 0.5) * 0.14) + smoothstep(0.03, 0.0, abs(fract(q.y * 7.0 - t * 0.6) - 0.5) * 0.14); v = col.rgb * (0.16 + 0.35 * g * smoothstep(0.1, 0.8, r)); }
			else if (rarity == 1) { float ring = smoothstep(0.85, 1.0, sin(r * 26.0 - t * 9.0)); v = col.rgb * (0.2 + 0.75 * ring * smoothstep(0.95, 0.2, r)) + vec3(0.0, 0.25, 0.4) * fbm(q * 4.0 + t); }
			else if (rarity == 2) { float n = fbm(q * 3.0 + vec2(t, -t * 0.7)); float m = fbm(q * 5.0 + n * 3.0 - t); v = mix(vec3(0.16, 0.0, 0.3), col.rgb, smoothstep(0.35, 0.75, m)) * 0.95 + vec3(0.1, 0.5, 1.0) * smoothstep(0.55, 0.9, n); }
			else if (rarity == 3) { float rays = pow(0.5 + 0.5 * sin(a * 14.0 + t * 1.3), 3.0) + 0.6 * pow(0.5 + 0.5 * sin(a * 9.0 - t * 2.1), 6.0); v = vec3(0.35, 0.12, 0.0) + vec3(1.0, 0.6, 0.12) * rays * smoothstep(0.05, 0.9, r) + vec3(1.0, 0.85, 0.5) * 0.28 / (0.25 + r * 3.0); }
			else { float n = fbm(vec2(a * 1.3, log(r + 0.05) * 2.0 + t * 1.6) * 2.0); float s = step(0.5, hash(floor(vec2(w.x * 26.0, w.y * 18.0)) + floor(TIME * 5.0 * strobe))); v = vec3(1.0, 0.02, 0.18) * smoothstep(0.35, 0.8, n) + vec3(0.25, 0.0, 0.1) + 0.12 * s * vec3(1.0, 0.1, 0.3); v *= smoothstep(0.1, 0.35, r) * 0.85 + 0.15; }
			float we = min(min(w.x, 1.0 - w.x) * 1.66, min(w.y, 1.0 - w.y)); v *= 0.45 + 0.55 * smoothstep(0.0, 0.22, we); v *= 0.9 + 0.1 * sin(px.y * 2.1);
			b = v; b += col.rgb * smoothstep(0.012, 0.0, we);
		}
		vec4 k = TEX(uv); b = b * (1.0 - k.a) + k.rgb;
		// foil: a band of light that runs with the tilt
		float s = dot(uv - 0.5, vec2(0.85, 0.5)) + look.x * 2.2 - look.y * 1.4 + 0.15 * sin(age * 0.7); float band = exp(-pow(s * 5.0, 2.0)) * (0.35 + hover * 0.65);
		vec3 foil = col.rgb * band * 0.28;
		if (rarity >= 2 && rarity != 4) { vec3 hu = hue(s * 1.6 + uv.y * 0.6 + age * 0.05); foil = mix(foil, hu * 0.34, 0.6) * (0.25 + band); float gr = hash(floor(px / 3.0)); foil += hu * step(0.985, gr) * pow(0.5 + 0.5 * sin(gr * 900.0 + s * 30.0 + age * 2.0), 6.0) * 0.9; }
		b += foil;
		if (rarity == 4) b = mix(b, b.gbr * vec3(1.6, 0.4, 0.8), gl);
		b *= 0.96 + 0.04 * sin(px.y * 1.5 - age * 5.0);
		// frame
		float pulse = 0.75 + 0.25 * beat; float line = smoothstep(3.4 + hover * 1.6, 2.0, e); float run = pow(0.5 + 0.5 * sin(atan(px.y - card.y * 0.5, px.x - card.x * 0.5) * (rarity == 3 ? 3.0 : 2.0) - age * 2.5), 4.0);
		b += col.rgb * line * (0.5 + hover * 0.6 * pulse + run * (rarity >= 2 ? 1.2 : 0.5)) + col.rgb * exp(-e * 0.09) * (0.10 + 0.22 * hover);
		c = vec4(b, 1.0) * inside;
	}
	if (gone > 0.0) { float n = noise(cuv * vec2(14.0, 20.0)) * 0.7 + hash(floor(cuv * vec2(40.0, 60.0))) * 0.3; float k = smoothstep(gone * 1.25, gone * 1.25 - 0.06, n); float ed = smoothstep(0.12, 0.0, abs(n - gone * 1.25)); c = c * (1.0 - k) + vec4(col.rgb * ed * 1.5, ed) * c.a * step(0.01, gone); }
	c.rgb += vec3(flash) * c.a; COLOR = c * fade;
}
