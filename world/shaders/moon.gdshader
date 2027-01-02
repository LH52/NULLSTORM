shader_type spatial;
// The shattered moon. CUSTOM0 = middle of the piece, UV2.x = 1 on broken faces (0 at the crust .. 1 deep)
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#define SECTOR 1
#include "res://world/shaders/common.gdshaderinc"
#include "res://world/shaders/haze.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 key_dir = vec3(-0.75, 0.25, 0.1);
uniform vec3 blast = vec3(0.6, -0.1, 0.7);
varying vec3 op; varying vec3 wn; varying vec3 vd; varying flat float id;
void vertex(){
	vec3 c = CUSTOM0.xyz; id = CUSTOM0.w; float l = length(c); vec3 cd = c / max(l, .001); float open = smoothstep(.15, 1., dot(cd, normalize(blast))); float t = world_time * .05;
	vec3 v = VERTEX - c; float an = open * (id - .5) * (1.2 + sin(t + id * 30.) * .6); v.xy = rot(an) * v.xy; v.yz = rot(an * .7) * v.yz; vec3 n = NORMAL; n.xy = rot(an) * n.xy; n.yz = rot(an * .7) * n.yz;
	op = VERTEX; VERTEX = c + v + cd * (.03 + open * open * (.45 + id * .9) + .015 * sin(t * 6. + id * 40.) + .02 * beat * w_wake); wn = normalize(MODEL_NORMAL_MATRIX * n); vd = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz - CAMERA_POSITION_WORLD;
}
void fragment(){
	vec3 an = abs(normalize(op)); an = pow(an, vec3(4.)); an /= an.x + an.y + an.z; vec3 q = op * 1.1; vec4 a = texture(noise_tex, q.zy) * an.x + texture(noise_tex, q.xz) * an.y + texture(noise_tex, q.xy) * an.z; q *= 3.7; vec4 b = texture(noise_tex, q.zy) * an.x + texture(noise_tex, q.xz) * an.y + texture(noise_tex, q.xy) * an.z;
	vec3 n = normalize(wn); vec3 bump = vec3(dFdx(a.r + b.r * .4), dFdy(a.r + b.r * .4), 0.); vec3 k = normalize(key_dir); float lam = dot(n, k) + (a.b - .5) * .55 + (b.b - .5) * .25; lam = clamp(lam, 0., 1.); vec3 col;
	float mare = smoothstep(.42, .6, a.r); vec3 rock = mix(vec3(.42, .36, .40), vec3(.20, .16, .22), mare) * (.6 + b.r * .8);
	float crack = 1. - smoothstep(.0, .035, a.g); float hot = UV2.x;
	if (hot < .01) col = rock * (lam * vec3(1.5, 1.05, .62) + vec3(.030, .018, .060)) + vec3(1., .42, .08) * crack * (.5 + w_wake) * .9;
	else { float m = smoothstep(.05, .9, hot + (b.r - .5) * .9); vec3 lava = mix(vec3(.5, .10, .55), vec3(1.6, .75, .18), smoothstep(.25, .9, hot + (a.r - .5))); col = rock * .25 * (lam + .1) + lava * (m * 1.3 + (1. - smoothstep(0., .06, b.g)) * .9) * (.8 + beat * .25 + w_wake * .5); }
	col += vec3(.55, .30, .9) * pow(1. - abs(dot(n, normalize(-vd))), 4.) * .12;
	ALBEDO = back(mix(col, haze(normalize(vd)), .10)) * (1. - w_dark * .7);
}
