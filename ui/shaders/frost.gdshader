shader_type canvas_item;
render_mode unshaded;
// The game behind a menu: blurred, dark, tinted
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.1, 0.2, 0.5, 1.0);
uniform float dark = 0.62;
global uniform float world_time;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
void fragment() {
	vec2 uv = SCREEN_UV; vec3 c = vec3(0.0); vec2 px = SCREEN_PIXEL_SIZE * 10.0 * amount; float l = 4.0 * amount; float a0 = hash(FRAGCOORD.xy) * 6.28;
	for (int i = 0; i < 6; i++) { float a = a0 + float(i) * 1.047; c += textureLod(screen_texture, uv + vec2(cos(a), sin(a)) * px, l).rgb; }
	c /= 6.0; float g = dot(c, vec3(0.3, 0.6, 0.1)); vec2 v = UV - 0.5;
	c = mix(c, mix(vec3(g), tint.rgb * (g * 1.5 + 0.06), 0.6) * (1.0 - dark), amount);
	c *= 1.0 - amount * dot(v, v) * 1.5;
	c += tint.rgb * amount * 0.02 * step(0.97, fract(UV.y * 90.0 - world_time * 0.05));
	COLOR = vec4(c, smoothstep(0.0, 0.05, amount));
}
