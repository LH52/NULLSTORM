shader_type spatial;
// A small black hole in the arena: bends the picture behind it, with a burning ring. Drawn on a sphere
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never, fog_disabled;
#define VOL
#include "res://world/shaders/common.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec4 col : source_color = vec4(0.6, 0.3, 1.0, 1.0);
uniform float power = 1.0;
void fragment(){
	float c = max(dot(normalize(NORMAL), normalize(VIEW)), 0.); float r = sqrt(max(1. - c * c, 0.)); vec2 dir = normalize(NORMAL.xy + 1e-5); float fade = smoothstep(1., .55, r);
	float bend = .14 * fade * power / max(r, .28); vec3 bg = texture(screen, SCREEN_UV - dir * vec2(1., -1.) * bend * vec2(.6, 1.)).rgb; float a = atan(NORMAL.y, NORMAL.x); float core = smoothstep(.36, .33, r);
	float n = vnoise(vec3(cos(a + world_time * 3. + r * 9.) * 3., sin(a + world_time * 3. + r * 9.) * 3., r * 14.)); float ring = exp(-sq((r - .41) * 16.)) * 3.5 + smoothstep(.95, .4, r) * n * n * 1.1 * step(.34, r);
	float line = exp(-abs(NORMAL.y * 1.8 + NORMAL.x * .5) * 16.) * smoothstep(1., .2, r) * 1.8; ALBEDO = bg * (1. - core) + mix(col.rgb, vec3(1.), .35) * ring + mix(col.rgb, vec3(1., .8, .9), .5) * line * n * 1.6; ALPHA = clamp(fade * 3., 0., 1.) * clamp(power * 2., 0., 1.); ALBEDO = clamp(ALBEDO, vec3(0.), vec3(14.)); }
