shader_type spatial;
// A whale made of light. UV: x along the body 0 nose..1 tail, y around
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
#include "res://world/shaders/common.gdshaderinc"
uniform float phase = 0.0;
varying float fr; varying vec3 lp;
void vertex(){
	float t = world_time * .9 + phase; float k = smoothstep(.25, 1., UV.x); VERTEX.y += sin(t - UV.x * 3.6) * (.02 + k * k * .17); VERTEX.y += UV2.x * sin(t * .9 - 1.) * .16 * abs(VERTEX.x); lp = VERTEX; NORMAL = normalize(NORMAL);
}
void fragment(){
	float f = 1. - abs(dot(normalize(NORMAL), normalize(VIEW))); vec2 g = vec2(lp.z * 46., lp.x * 46. + lp.y * 60.); vec2 i = floor(g), q = fract(g) - .5; float h = h21(i); float av = clamp(fwidth(g.x) * .9, 0., 1.);
	float dot_ = smoothstep(.34, .05, length(q - (h22(i) - .5) * .4)) * step(.45, h) * (.4 + .6 * sin(world_time * 2. + h * 50.)); dot_ = mix(max(dot_, 0.), .12, av);
	float lines = smoothstep(.12, .0, abs(fract(lp.y * 26.) - .5)) * step(lp.y, -.01) * step(UV.x, .45); float wv = smoothstep(.7, 1., sin(UV.x * 9. - world_time * 2.)); vec3 c = mix(accent_a.rgb, accent_b.rgb, clamp(UV.x * 1.2 + lp.y * 3., 0., 1.));
	ALBEDO = (c * (pow(f, 2.2) * .75 + .035 + lines * .3 + wv * .10) + mix(c, vec3(1.), .5) * dot_ * .9) * (.75 + w_wake * .8) * (1. - w_dark * .5); ALBEDO = clamp(ALBEDO, vec3(0.), vec3(14.)); }
