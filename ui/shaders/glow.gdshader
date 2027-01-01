shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// The whole interface is one picture: soft light around everything bright, a little color split
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float glow = 0.55;
uniform float split = 0.0;
uniform float alpha = 1.0;
void fragment() {
	vec2 uv = SCREEN_UV;
	vec4 c = textureLod(screen_texture, uv, 0.0);
	if (split > 0.0001) {
		vec2 d = (uv - 0.5) * split; vec4 a = textureLod(screen_texture, uv + d, 0.0); vec4 b = textureLod(screen_texture, uv - d, 0.0);
		c = vec4(a.r, c.g, b.b, max(c.a, max(a.a, b.a) * 0.6));
	}
	vec3 g = vec3(0.0); vec2 px = SCREEN_PIXEL_SIZE;
	for (int i = 0; i < 4; i++) {
		vec2 o = vec2(i % 2 == 0 ? -1.0 : 1.0, i < 2 ? -1.0 : 1.0);
		g += textureLod(screen_texture, uv + o * px * 2.0, 2.0).rgb * 0.5 + textureLod(screen_texture, uv + o * px * 5.0, 3.3).rgb * 0.45 + textureLod(screen_texture, uv + o * px * 14.0, 4.6).rgb * 0.5;
	}
	COLOR = vec4(c.rgb + g * 0.25 * glow * (1.0 - c.a * 0.75), c.a) * alpha;
}
