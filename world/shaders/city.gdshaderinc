// Towers of the endless city. custom: x random, y hangs from above (1), z hue, w brightness
render_mode unshaded, cull_back, fog_disabled, shadows_disabled;
#include "res://world/shaders/common.gdshaderinc"
#include "res://world/shaders/haze.gdshaderinc"
varying vec3 wp; varying vec3 lp; varying flat vec3 sz; varying flat vec4 cu; varying vec3 nn;
void vertex(){ sz = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); lp = VERTEX * sz; cu = INSTANCE_CUSTOM; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; nn = NORMAL; }
void fragment(){
	vec3 a = abs(nn); vec3 to = wp - CAMERA_POSITION_WORLD; float dist = length(to); vec3 d = to / dist; vec3 hz = haze(d); vec3 col = vec3(.006, .007, .018); vec3 hue = mix(accent_a.rgb, accent_b.rgb, step(.5, cu.z));
	float tip = cu.y > .5 ? lp.y + sz.y * .5 : sz.y * .5 - lp.y;       // metres from the free end
	if (a.y < .5){
		float u = a.x > .5 ? lp.z : lp.x; float hw = (a.x > .5 ? sz.z : sz.x) * .5; float style = fract(cu.x * 7.3);
		vec2 cell = style < .4 ? vec2(2.4, 3.6) : style < .7 ? vec2(1.5, 7.) : vec2(6., 2.6); vec2 q = vec2(u, lp.y) / cell; vec2 id = floor(q), f = fract(q); vec2 fw = fwidth(q); float av = clamp(max(fw.x, fw.y) * 1.6 - .5, 0., 1.);
		float eq = .5 + .5 * sin(cu.x * 60. + world_time * (2. + 3. * fract(cu.x * 17.))); float lev = tip / (sz.y * (.18 + .55 * eq * w_wake + .2 * beat));    // equalizer: lights climb with the music
		float on = .30 + w_wake * .30 * step(lev, 1.); float lit = step(1. - on, h21(id + cu.x * 91.)) * step(.16, f.x) * step(f.x, .84) * step(.25, f.y) * step(f.y, .78);
		float blk = step(.35, h21(floor(id / vec2(5., 7.)) + cu.x * 13.)); lit = mix(lit, on * .36, av) * blk;
		vec3 wc = mix(hue, vec3(1., .78, .58), step(.80, h21(id * 1.3 + 5.)) * (1. - av)); col += wc * lit * (.35 + cu.w * .9) * (.6 + .7 * h21(id + 9.));
		float e = hw - abs(u); float fe = fwidth(u) + .01; col += hue * smoothstep(.35 + fe, .1, e) * .9 * step(.45, fract(cu.x * 3.7)) * min(1., .5 / fe);
		float band = abs(fract(lp.y / 42. + cu.x) - .5) * 42.; col += hue * smoothstep(.5 + fe, .1, band) * step(.6, fract(cu.x * 5.1)) * 1.3 * min(1., .6 / fe);
		col += hue * exp(-tip * .25) * .12; col += accent_b.rgb * smoothstep(1., .96, lev) * smoothstep(.9, .96, lev) * w_wake * 1.5;
	} else { float e = min(sz.x * .5 - abs(lp.x), sz.z * .5 - abs(lp.z)); col += hue * smoothstep(.8, .2, e) * 1.1 + hue * .03; }
	float deep = cu.y > .5 ? 0. : smoothstep(-90., -330., wp.y); float fog = 1. - exp(-pow(dist / 430., 1.35)); col = mix(col, hz * 1.05, clamp(max(fog, deep * .92), 0., 1.));
	ALBEDO = back(col) * (1. - w_dark * .8); ALBEDO = clamp(ALBEDO, vec3(0.), vec3(14.)); }
