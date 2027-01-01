shader_type spatial;
render_mode unshaded, cull_back;
#include "noise.gdshaderinc"
global uniform float beat; global uniform float world_time;
uniform vec4 col_a : source_color = vec4(0.0, 0.9, 1.0, 1.0);
uniform vec4 col_b : source_color = vec4(1.0, 0.0, 0.6, 1.0);
uniform float scale = 0.9; uniform float bright = 2.4;
instance uniform float flash = 0.0; instance uniform float charge = 0.0; instance uniform float phase = 0.0; instance uniform float dissolve = 0.0;
varying vec3 op;
void vertex(){ op = VERTEX; VERTEX += NORMAL * (beat * .05 + charge * .06 * sin(world_time * 40.0)) * length(VERTEX); }
void fragment(){
	vec3 p = op * scale + vec3(phase * 7.0, -world_time * .9, world_time * .3); float w = fbm2(p); float n = abs(fbm2(p * 1.4 + w * 2.2) - .5) * 2.0;
	float fr = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float v = pow(1.0 - n, 6.0);
	vec3 c = mix(col_b.rgb * .35, col_a.rgb, smoothstep(.2, .8, w)) * (.45 + fr * .7) + mix(col_a.rgb, vec3(1.0), .55) * v * 1.6; c += col_a.rgb * pow(1.0 - fr, 2.0) * 1.3;
	c *= bright * (1.0 + .4 * beat + charge * 1.3); if (dissolve > 0.0 && w < dissolve) discard;
	ALBEDO = mix(c, vec3(5.0), clamp(flash, 0.0, 1.0) * .5);
}
