shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "noise.gdshaderinc"
// a star with an eye that looks along +Z
global uniform float world_time; global uniform float beat;
uniform float eye = 0.0; uniform float anger = 0.0; uniform float dwarf = 0.0; uniform float see = 0.0; uniform float pupil = .5; uniform float scale = 5.0;
instance uniform float flash = 0.0; instance uniform float dissolve = 0.0; instance uniform float charge = 0.0;
varying vec3 op;
void vertex(){ op = normalize(VERTEX); VERTEX += op * (vnoise(op * 4.0 + world_time * .7) - .5) * .09 * length(VERTEX) * (1.0 - eye * smoothstep(.5, .9, op.z)); }
void fragment(){
	vec3 q = op * scale; float w = vnoise(q + vec3(0, world_time * .25, 0)); float n = vnoise(q * 2.1 + w * 2.6 - vec3(world_time * .3)); float cell = vnoise(q * 5.5 + n);
	float fr = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float h = smoothstep(.15, .85, n * .65 + cell * .35);
	vec3 c = mix(vec3(.45, .02, .0), vec3(1.0, .28, .02), h) + vec3(1.0, .75, .25) * pow(h, 3.0) * 1.7; c = mix(c, vec3(.16, .0, .02) + vec3(1.0, .1, .03) * pow(h, 4.0) * 3.0, anger * smoothstep(.42, .55, w)); c *= 1.15 + beat * .15 + charge; c += vec3(1.0, .35, .05) * pow(1.0 - fr, 2.5) * 2.2;
	vec3 d = vec3(.01, .0, .02) + vec3(.55, .8, 1.0) * (pow(1.0 - fr, 3.0) * 5.0 + pow(1.0 - abs(n - .5) * 2.0, 9.0) * 1.8); c = mix(c, d, dwarf);
	if (eye > 0.0 && op.z > 0.0){                       // lids, iris, slit
		vec2 e = op.xy / .62; float lid = eye * sqrt(max(0.0, 1.0 - e.x * e.x)) * .62; float open = smoothstep(.0, .05, lid - abs(e.y)) * step(abs(e.x), 1.0); float r = length(e); float a = atan(e.y, e.x);
		float fib = vnoise(vec3(cos(a) * 9.0, sin(a) * 9.0, r * 3.0 - world_time * .6)); vec3 iris = mix(vec3(1.0, .85, .3), vec3(1.0, .12, .0), smoothstep(.1, .5, r)) * (.5 + fib * 2.6) * smoothstep(.56, .46, r); vec3 white = vec3(.07, .0, .0) + vec3(.9, .1, .02) * pow(fib, 4.0) * 2.0;
		float slit = smoothstep(.0, .035, length(e / vec2(mix(.07, .4, pupil), 1.05)) - .42); vec3 ey = mix(white, iris, step(r, .55)) * slit + vec3(1.0, .9, .6) * (1.0 - smoothstep(.0, .05, abs(r - .53))) * 2.5;
		float rim = (1.0 - smoothstep(.0, .09, abs(lid - abs(e.y)))) * step(abs(e.x), 1.0) * eye; c = mix(c, ey, open) + vec3(1.0, .7, .2) * rim * 3.0;
	}
	if (w < dissolve) discard;
	if (see > 0.0 && fr > 1.0 - see * .9 && h31(floor(vec3(FRAGCOORD.xy, 1.0))) < see) discard;       // the shell opens while it goes supernova
	ALBEDO = mix(c, vec3(4.0, 3.0, 2.0), flash * .3);
}
