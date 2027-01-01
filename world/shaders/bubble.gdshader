shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
#include "res://world/shaders/common.gdshaderinc"
uniform vec4 col : source_color = vec4(0.3, 0.9, 1.0, 1.0);
varying vec3 lp;
void vertex(){ lp = VERTEX * 2.; }
void fragment(){ float f = 1. - abs(dot(normalize(NORMAL), normalize(VIEW))); float a = atan(lp.z, lp.x); float fw = fwidth(a) + .002; float tick = smoothstep(.06, .02, abs(fract(a / TAU * 24. + world_time * .02) - .5) ) * step(abs(lp.y), .07); float hand = smoothstep(.9, 1., sin(a * 1. - world_time * .7)) * smoothstep(.5, .0, abs(lp.y)); float l = smoothstep(.02, .005, abs(abs(lp.y) - .08)) + smoothstep(.012, .004, abs(fract(lp.y * 3. - world_time * .15) - .5)) * .35; ALBEDO = col.rgb * (pow(f, 3.) * 1.5 + l * .7 + tick * 1.2 + hand * .25 + .03); ALBEDO = clamp(ALBEDO, vec3(0.), vec3(14.)); }
