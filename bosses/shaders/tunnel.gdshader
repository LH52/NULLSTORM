shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "noise.gdshaderinc"
// the throat of the Null: light falls past you. UV.y 0 top, 1 bottom
global uniform float world_time; global uniform float beat; uniform float speed = 1.0; uniform float fall = 0.0; uniform float fade = 0.0; uniform float rage = 0.0;
varying vec3 op;
void vertex(){ op = VERTEX; float a = atan(op.z, op.x); VERTEX.xz *= 1.0 + .06 * sin(a * 3.0 + op.y * .05 + world_time) + .03 * beat; }
void fragment(){
	float a = atan(op.z, op.x) / TAU + op.y * .0016; float y = op.y * .03 + fall; vec3 c = vec3(.006, .0, .016); vec2 g = vec2(a * 46.0, y * 1.1); float id = h21(vec2(floor(g.x), 3.0)); float f = fract(g.y * (.25 + id * .5) + id * 17.0); float s = smoothstep(.42, .5, abs(fract(g.x) - .5)); float lane = 1.0 - smoothstep(.05, .32, abs(fract(g.x) - .5));
	vec3 v = mix(vec3(.5, .15, 1.0), vec3(1.0, .9, 1.0), id); v = mix(v, vec3(1.0, .05, .3), rage * step(.6, fract(id * 7.0))); c += v * pow(f, 9.0) * lane * 3.0 * step(.35, id) + vec3(.25, .08, .7) * s * .25;
	vec2 h = vec2(a * 18.0, y * 1.5); vec2 hi = floor(h); float pl = h21(hi); vec2 hf = abs(fract(h) - .5); float ln = smoothstep(.46, .49, max(hf.x, hf.y)); c += vec3(.35, .12, .9) * ln * (.25 + .9 * beat) * step(.45, pl) + vec3(.06, .01, .16) * pl; c += vec3(.5, .2, 1.0) * smoothstep(.9, 1.0, pl) * (.3 + beat) * (1.0 - ln);
	float end = smoothstep(.45, .0, UV.y); c += vec3(.55, .35, 1.0) * end * end * 1.6; if (fade > 0.0 && vnoise(op * .12) < fade) discard; ALBEDO = c;
}
