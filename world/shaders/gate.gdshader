shader_type spatial;
// The window of a portal: looks deep into another space. The sign of the room floats in the middle
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#define VOL
#include "res://world/shaders/common.gdshaderinc"
uniform vec4 col : source_color = vec4(0.0, 1.0, 1.0, 1.0);
uniform float open = 1.0;
uniform int icon = 0;          // 0 fight 1 elite 2 horde 3 trial 4 weapon 5 shop 6 boss
uniform float near = 0.0;      // player is close
varying vec3 vd;
void vertex(){ vec3 c = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.)).xyz; vd = VERTEX - c; }
float seg(vec2 p, vec2 a, vec2 b){ vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0., 1.)); }
float ngon(vec2 p, float n, float r){ float a = atan(p.x, p.y), k = TAU / n; return cos(floor(.5 + a / k) * k - a) * length(p) - r; }
float sign_(vec2 p){           // distance to the symbol
	if (icon == 0) return min(min(seg(p, vec2(-.6, -.6), vec2(.6, .6)), seg(p, vec2(.6, -.6), vec2(-.6, .6))) - .07, min(seg(p, vec2(-.62, -.28), vec2(-.28, -.62)), seg(p, vec2(.62, -.28), vec2(.28, -.62))) - .06);
	if (icon == 1){ float d = seg(p, vec2(-.6, -.45), vec2(.6, -.45)); d = min(d, seg(p, vec2(-.6, -.45), vec2(-.68, .4))); d = min(d, seg(p, vec2(-.68, .4), vec2(-.3, -.02))); d = min(d, seg(p, vec2(-.3, -.02), vec2(0., .62))); d = min(d, seg(p, vec2(0., .62), vec2(.3, -.02))); d = min(d, seg(p, vec2(.3, -.02), vec2(.68, .4))); return min(d, seg(p, vec2(.68, .4), vec2(.6, -.45))) - .065; }
	if (icon == 2){ vec2 q = p * 3.2; vec2 i = floor(q + .5); float k = step(length(i), 2.3); return mix(.5, (length(q - i) - .28 - .12 * sin(world_time * 6. + h21(i) * 20.)) / 3.2, k); }
	if (icon == 3){ float t = abs(ngon(p * vec2(1., -1.), 3., .36)) - .06; p.x += step(0., sin(p.y * 21. + floor(world_time * 8.))) * .08; return min(t, min(seg(p, vec2(0., .28), vec2(0., -.08)) - .06, length(p - vec2(0., -.24)) - .07)); }
	if (icon == 4){ float d = abs(length(p) - .48) - .06; vec2 a = abs(p); d = min(d, min(seg(a, vec2(.3, 0.), vec2(.75, 0.)), seg(a, vec2(0., .3), vec2(0., .75))) - .055); return min(d, length(p) - .09); }
	if (icon == 5){ float d = abs(ngon(p * vec2(1., .8), 4., .45)) - .06; return min(d, seg(p, vec2(-.3, .0), vec2(.3, .0)) - .05); }
	float d = max(length(p * vec2(1., 1.1) - vec2(0., .1)) - .62, -(p.y + .42)); d = min(d, max(abs(p.x) - .32, abs(p.y + .45) - .2)); d = max(d, -(length((vec2(abs(p.x), p.y) - vec2(.25, .05)) * vec2(1., 1.1)) - .17)); d = max(d, -(abs(abs(p.x) - .11) - .03 + step(-.38, p.y))); return d;
}
void fragment(){
	vec2 p = UV * 2. - 1.; p.y = -p.y; if (!FRONT_FACING) p.x = -p.x; float r = length(p); float edge_ = open * (1. + .02 * sin(atan(p.y, p.x) * 9. + world_time * 6.)); if (r > edge_) discard; vec3 d = normalize(vd); d.z = abs(d.z) + .15; vec3 c = vec3(0.);
	for (int i = 1; i < 6; i++){              // layers behind each other, each turned a little: a tunnel
		float z = float(i) * .55; vec2 q = p + d.xy / d.z * z * .8; q = rot(world_time * .25 + z * .9 + 1.5 / (length(q) + .4)) * q; float l = length(q); float a = atan(q.y, q.x); float arm = .5 + .5 * sin(a * 3. + l * 5. - world_time * 2.); float n = vnoise(vec3(q * 3., z * 3. - world_time * .6)); c += mix(col.rgb, vec3(1.), .25 * n) * sq(arm * n) * (1.5 / z) * .9; c += step(.985, h21(floor(q * 22.) + z)) * .8 / z;
	}
	c *= .30 + .5 * smoothstep(.2, 1., r); float e = edge_ - r; c += col.rgb * (exp(-e * 9.) * 1.8 + exp(-e * 40.) * 4.); c += col.rgb * exp(-sq(fract(world_time * .5) * 1.3 - (1. - r)) * 90.) * .6;
	vec2 ip = p * 1.9 + d.xy / d.z * -.06; float s = sign_(ip); float fw = fwidth(ip.y) + .006; c *= mix(1., .25, smoothstep(.35, .0, s)); c += mix(col.rgb, vec3(1.), .8) * smoothstep(fw, -fw, s) * 2.2 + col.rgb * exp(-max(s, 0.) * 11.) * .8; c *= 1. + near * .8; ALBEDO = c; ALBEDO = clamp(ALBEDO, vec3(0.), vec3(14.)); }
