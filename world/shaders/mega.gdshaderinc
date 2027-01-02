// Big moving scenery: rings, trains, rocks, monoliths, falling slabs. custom: x random, y turn speed around the axis, z glow, w bob size
// LOOK 0 machine, 1 rock, 2 burning slab, 3 pale ruin
render_mode unshaded, cull_back, fog_disabled, shadows_disabled, skip_vertex_transform;
#include "res://world/shaders/common.gdshaderinc"
#include "res://world/shaders/haze.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 pivot = vec3(0.0);
uniform vec3 axis = vec3(0.0, 1.0, 0.0);
uniform vec3 key_dir = vec3(0.0, 0.5, -1.0);
uniform vec3 key_col = vec3(1.0, 0.5, 0.2);
uniform float fall = 0.0;        // >0: falls along fall_dir for this many metres, then again
uniform vec3 fall_dir = vec3(0.0, -1.0, 0.0);
uniform float fade = 900.0;
uniform float gain = 1.0;
varying vec3 wp; varying vec3 lp; varying flat vec3 sz; varying flat vec4 cu; varying vec3 wn; varying vec3 ln;
mat3 turn(vec3 a, float t){ float s = sin(t), c = cos(t), o = 1. - c; return mat3(vec3(o*a.x*a.x+c, o*a.x*a.y+a.z*s, o*a.z*a.x-a.y*s), vec3(o*a.x*a.y-a.z*s, o*a.y*a.y+c, o*a.y*a.z+a.x*s), vec3(o*a.z*a.x+a.y*s, o*a.y*a.z-a.x*s, o*a.z*a.z+c)); }
void vertex(){
	sz = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); lp = VERTEX * sz; ln = NORMAL; cu = INSTANCE_CUSTOM;
	vec3 o = MODEL_MATRIX[3].xyz; vec3 v = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz - o; vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	if (cu.w > 0.){ mat3 s = turn(normalize(vec3(cu.x - .5, .6, fract(cu.x * 7.) - .5)), world_time * .25 * (cu.x - .3) * min(cu.w, 1.)); v = s * v; n = s * n; o.y += sin(world_time * .4 + cu.x * 50.) * cu.w; }
	if (fall > 0.){ float t = fract(cu.x + w_flow * cu.y / fall); o += fall_dir * (t - .5) * fall; v *= smoothstep(0., .08, t) * smoothstep(1., .92, t); }
	else if (cu.y != 0.){ mat3 r = turn(normalize(axis), cu.y * w_flow); o = pivot + r * (o - pivot); v = r * v; n = r * n; }
	wp = o + v; wn = n; VERTEX = (VIEW_MATRIX * vec4(wp, 1.)).xyz;
}
float edge(vec2 UV_, vec2 UV2_){ if (UV2_.x < .5){ vec3 d = sz * .5 - abs(lp); vec3 n = abs(ln); return n.x > .5 ? min(d.y, d.z) : n.y > .5 ? min(d.x, d.z) : min(d.x, d.y); } if (UV2_.x < 1.5) return UV_.x * sz.x * .5 * UV2_.y; return min((1. - abs(UV_.x)) * sz.x * .5 * UV2_.y, sz.y * .5 - abs(lp.y)); }
void fragment(){
	vec3 to = wp - CAMERA_POSITION_WORLD; float dist = length(to); vec3 d = to / dist; vec3 n = normalize(wn); float ed = edge(UV, UV2); float fw = fwidth(ed) + dist * .0006; vec3 hue = mix(accent_a.rgb, accent_b.rgb, step(.5, fract(cu.x * 13.)));
	float key = max(dot(n, normalize(key_dir)), 0.); float fres = pow(1. - clamp(dot(n, -d), 0., 1.), 3.); vec3 col;
#if LOOK == 0
	vec2 q = abs(ln.y) > .5 ? lp.xz : abs(ln.x) > .5 ? lp.zy : lp.xy; vec2 pl = floor(q / 5.); float pn = h21(pl + cu.x * 9.); vec2 pf = abs(fract(q / 5.) - .5);
	col = vec3(.016, .018, .035) * (.6 + pn * .9) + key_col * key * .10 * (.4 + pn) + haze(reflect(d, n)) * (.25 + fres) * .8; col *= 1. - smoothstep(.47, .5, max(pf.x, pf.y)) * .6 * clamp(3. / (fw * 8. + 1.), 0., 1.);
	float w = step(.80 - w_wake * .1, h21(floor(q * vec2(.7, .45)) + 3.)) * step(.3, fract(q.x * .7)) * step(.45, fract(q.y * .45)); col += mix(hue, vec3(1., .85, .7), .5) * mix(w, .1, clamp(fw * 1.5, 0., 1.)) * .5 * step(.5, pn);
	col += hue * (smoothstep(.35 + fw, .1, ed) * 2.2 + exp(-ed * .8) * .22) * cu.z * (1. + beat * w_wake * 1.5);
#elif LOOK == 1
	vec3 an = abs(n); vec3 tp = lp * .05 + cu.x * 9.; float t = texture(noise_tex, tp.xz).r * an.y + texture(noise_tex, tp.zy).r * an.x + texture(noise_tex, tp.xy).r * an.z;
	col = (vec3(.10, .085, .10) * (key_col * key * 1.5 + vec3(.05, .03, .11))) * (.35 + t * 1.3) + key_col * fres * .16 * (key + .15); float cr = texture(noise_tex, tp.xy + tp.z).g; col += hue * (1. - smoothstep(.0, .05, cr)) * cu.z * (.5 + w_wake + beat * .4);
#elif LOOK == 2
	float c = texture(noise_tex, (abs(ln.y) > .5 ? lp.xz : abs(ln.x) > .5 ? lp.zy : lp.xy) * .012 + cu.x).g; col = vec3(.010, .005, .005) + key_col * (key * .10 + fres * .45 * (.2 + key)); col += vec3(1.4, .32, .04) * ((1. - smoothstep(.0, .04, c)) * .8 + exp(-c * 12.) * .12 + smoothstep(.5 + fw, .1, ed) * .8) * cu.z * (.6 + w_wake * .7 + beat * .3);
#else
	float c = texture(noise_tex, (abs(ln.y) > .5 ? lp.xz : abs(ln.x) > .5 ? lp.zy : lp.xy) * .01 + cu.x).r; col = vec3(.30, .28, .40) * (key * key_col * .9 + .07) * (.5 + c) + key_col * fres * .25; col += hue * (smoothstep(.3 + fw, .05, ed) * 1.6 + smoothstep(.012, 0., abs(c - .5)) * .7) * cu.z * (.7 + beat * .4 + w_wake * .5);
#endif
	float fog = 1. - exp(-pow(dist / fade, 1.5)); ALBEDO = back(mix(col * gain, haze(d), clamp(fog, 0., 1.))) * (1. - w_dark * .75); ALBEDO = clamp(ALBEDO, vec3(0.), vec3(14.)); }
