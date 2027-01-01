shader_type spatial;
// Jump pad: rings which run to the middle and arrows that say: up!
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
#include "res://world/shaders/common.gdshaderinc"
uniform vec4 col : source_color = vec4(0.3, 1.0, 0.6, 1.0);
uniform float hit = 0.0;
uniform float kind = 0.0;      // 0 pad, 1 boost ring film, 2 halo of a grapple point
void vertex(){ if (kind > 1.5){ vec3 o = MODEL_MATRIX[3].xyz; float d = length(o - CAMERA_POSITION_WORLD); float s = 1. + d * .012; VERTEX = (inverse(MODEL_MATRIX) * vec4(o + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * 3.2 * s, 1.)).xyz; } }
void fragment(){
	vec2 p = UV * 2. - 1.; float r = length(p), a = atan(p.y, p.x); float fw = fwidth(r) + .01; vec3 c = vec3(0.);
	if (kind < .5){ float run = fract(r * 2.2 + world_time * 1.6); c = col.rgb * (smoothstep(.0, .25, run) * smoothstep(.5, .25, run) * step(r, .86) * (1.2 - r) + smoothstep(.07 + fw, .03, abs(r - .9)) * 2.2 + exp(-r * 3.) * .8) * (1. + hit * 5. + beat * .5); }
	else if (kind < 1.5){ float sw = fract(a / TAU * 3. + r * 1.4 - world_time * 1.8); c = col.rgb * step(r, 1.) * (smoothstep(.5, 1., sw) * .35 * r + smoothstep(.75, 1., r) * .5) * (1. + hit * 6. + beat * .4); }
	else { float seg = step(.35, fract(a / TAU * 4. + world_time * .25)); c = col.rgb * (smoothstep(.06 + fw, .02, abs(r - .8)) * seg * 1.6 + smoothstep(.04 + fw, .01, abs(r - .52)) * .8 + exp(-r * 7.) * 1.2) * (1. + beat * .5); }
	ALBEDO = c; ALBEDO = clamp(ALBEDO, vec3(0.), vec3(14.)); }
