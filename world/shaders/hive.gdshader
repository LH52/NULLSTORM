shader_type spatial;
// The living walls of the hive: thousands of chrome hexagons which breathe in waves. custom: x random
render_mode unshaded, cull_back, fog_disabled, shadows_disabled, skip_vertex_transform;
#define SECTOR 2
#include "res://world/shaders/common.gdshaderinc"
#include "res://world/shaders/haze.gdshaderinc"
varying vec3 wp; varying vec3 wn; varying flat vec4 cu; varying float pu; varying flat vec3 mid;
void vertex(){
	cu = INSTANCE_CUSTOM; vec3 o = MODEL_MATRIX[3].xyz; vec3 up = normalize(MODEL_MATRIX[1].xyz); float a = atan(o.x, o.z); pu = .5 + .5 * sin(o.y * .035 + sin(a * 3.) * 2. - w_flow * .8 + cu.x * 1.5); float hit = exp(-sq(fract(w_flow * .07 + cu.x * .02) * 420. - 120. - o.y) * .0006);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz + up * (pu * 16. * (.5 + w_wake) + hit * 14. + beat * 4. * w_wake); mid = o; pu = max(pu * .7, hit); wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); VERTEX = (VIEW_MATRIX * vec4(wp, 1.)).xyz;
}
vec3 env(vec3 d){ vec3 c = haze(d) * 1.1; c += vec3(.85, 1., .78) * smoothstep(.72, .9, d.y) * 1.5; c += vec3(.8, 1., .8) * smoothstep(.80, .97, sin(atan(d.x, d.z) * 7. + d.y * 2.)) * smoothstep(-.3, .1, d.y) * .5; c += vec3(.25, .9, .05) * exp(-abs(d.y + .15) * 14.) * .45; return c; }
void fragment(){
	vec3 to = wp - CAMERA_POSITION_WORLD; float dist = length(to); vec3 d = to / dist; vec3 n = normalize(wn); float cap = step(UV2.x, 1.5); float e = cap > .5 ? UV.x : 1. - abs(UV.x);
	vec3 bn = n; if (cap > .5 && e < .12) bn = normalize(n + normalize(wp - mid + .001) * .5); vec3 r = reflect(d, bn); float f = pow(1. - clamp(dot(-d, bn), 0., 1.), 4.); vec3 col = env(r) * mix(vec3(.60, .64, .68), vec3(1.), f) * (.35 + .65 * cu.w);
	float fe = fwidth(e) + .01; col += accent_a.rgb * (1. - cap) * smoothstep(1., .2, length(wp - mid) / 90.) * (.02 + pu * pu * .8) * (.5 + w_wake * .8 + beat * .4); col += accent_a.rgb * cap * smoothstep(.34 + fe, .30, e) * smoothstep(.28 - fe, .30, e) * step(.80, cu.x) * (.3 + pu * 1.4); col += vec3(.9, 1., .8) * cap * step(.965, cu.x) * smoothstep(.5, .6, e) * (.4 + .8 * pu);
	float fog = 1. - exp(-sq(dist / 420.)); ALBEDO = back(mix(col, haze(d), fog)) * (1. - w_dark * .8);
}
