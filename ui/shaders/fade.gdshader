shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// A storm front of hexagons: cells light up, then turn black
uniform float cover : hint_range(0.0, 1.0) = 0.0;
uniform float side = 1.0;
uniform vec2 screen = vec2(1920.0, 1080.0);
global uniform vec4 accent_a : source_color;
global uniform vec4 accent_b : source_color;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
vec4 hexa(vec2 p) {
	const vec2 s = vec2(1.0, 1.7320508);
	vec4 hc = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5; vec4 o = vec4(p - hc.xy * s, p - (hc.zw + 0.5) * s);
	return dot(o.xy, o.xy) < dot(o.zw, o.zw) ? vec4(o.xy, hc.xy) : vec4(o.zw, hc.zw + 0.5);
}
void fragment() {
	vec2 p = (UV - 0.5) * screen; vec4 h = hexa(p / 92.0); float r = hash(h.zw); vec2 c = (p - h.xy * 92.0) / screen;
	float front = 0.5 + side * (c.x * 0.8 + c.y * 0.25);                // runs across the screen
	float k = clamp((cover * 1.75 - front * 0.55 - r * 0.2) / 0.28, 0.0, 1.0);
	vec2 q = abs(h.xy); float d = max(q.x, dot(q, vec2(0.5, 0.8660254))) * 2.0;
	float inside = smoothstep(k * 1.04 + 0.02, k * 1.04 - 0.02, d) * step(0.001, k);
	float hot = inside * (1.0 - smoothstep(0.55, 1.0, k)); float edge = inside * smoothstep(0.12, 0.0, abs(d - k * 1.02)) * (1.0 - smoothstep(0.9, 1.0, k));
	vec3 col = mix(accent_a.rgb, accent_b.rgb, r) * (hot * 0.45 + edge * 1.2);
	float full = smoothstep(0.9, 1.0, cover);
	COLOR = vec4(col * (1.0 - full), max(inside, full));
}
