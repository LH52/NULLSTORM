shader_type canvas_item;
render_mode skip_vertex_transform, unshaded;
// Bends the HUD like the inside of a visor and lets it lag behind the head
uniform vec2 screen = vec2(1920.0, 1080.0);
uniform vec2 sway = vec2(0.0);
uniform float roll = 0.0;
uniform float curve = 0.11;
uniform float glitch = 0.0;
global uniform float world_time;
float h(float n) { return fract(sin(n * 127.1) * 43758.5); }
void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; vec2 c = screen * 0.5; vec2 d = p - c; vec2 n = d / c;
	d.y *= 1.0 + curve * (n.x * n.x - 0.75); d.x *= 1.0 + curve * 0.35 * (n.y * n.y - 0.9);
	d = mat2(vec2(cos(roll), sin(roll)), vec2(-sin(roll), cos(roll))) * d;
	p = c + d + sway * (0.5 + 0.7 * dot(n, n));
	if (glitch > 0.01) { float row = floor(p.y / 18.0); p.x += (h(row + floor(world_time * 24.0) * 7.0) - 0.5) * 60.0 * glitch * step(0.6, h(row * 3.1 + floor(world_time * 24.0))); }
	VERTEX = p;
}
void fragment() { COLOR.rgb *= 0.95 + 0.05 * sin(FRAGCOORD.y * 2.2); }
