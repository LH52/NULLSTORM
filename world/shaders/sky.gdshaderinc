// The skies. Heavy parts run in the half or quarter resolution pass (PASS_LOW), sharp things (stars, skylines) at full size.
// AT_CUBEMAP_PASS paints a cheap bright version: it only feeds reflections and ambient light, and is made once per room.
#define VOL
#include "res://world/shaders/common.gdshaderinc"
#include "res://world/shaders/haze.gdshaderinc"
uniform float cube_gain = 1.0;
float stars(vec3 d, float n, float keep){
	vec3 p = d * n; vec3 i = floor(p), f = fract(p) - .5; vec3 h = h33(i); float s = step(keep, h.x); vec3 o = (h33(i + 31.) - .5) * .6;
	float r = length(f - o); return s * smoothstep(.13, .0, r) * (.25 + 2.2 * pow(h.y, 7.)) * (.75 + .25 * sin(world_time * (1. + h.z * 4.) + h.y * 40.));
}
#if SECTOR == 0
vec3 heavy(vec3 d){                    // drifting smog lit by the city
	float n = fbm3(vec3(d.xz / (abs(d.y) + .22) * 1.3 + w_flow * .012, w_flow * .02 + sign(d.y) * 5.), Q >= 2 ? 5 : 3);
	float m = smoothstep(.35, .8, n) * smoothstep(.0, .25, abs(d.y)); vec3 c = haze(d);
	return c * (.75 + m * .9) + mix(vec3(.03, .20, .30), vec3(.36, .03, .30), n) * m * .16 * (1. + w_wake);
}
vec3 sharp(vec3 d, vec3 low){          // endless skylines, standing below and hanging above
	vec3 c = low; float a = atan(d.x, -d.z) / TAU;
	for (int i = 3; i >= 0; i--){
		float fi = float(i); float N = 90. + fi * 70.; float u = a * N + fi * 13.7; float id = floor(u); float f = fract(u);
		float h = .018 + .15 * pow(h11(id + fi * 57.), 2.5) * (1. - fi * .16); h += .09 * step(.94, h11(id * 1.7 + fi)); float h2 = .02 + .13 * pow(h11(id * 2.3 + fi * 31. + 9.), 2.5); float base = .035;
		float up = step(d.y, h - base) * step(-.5, d.y); float gapw = step(.06, f) * step(f, .94); float dn = step(.30 - h2, d.y);
		float body = max(up, 0.) * gapw; vec3 hz = haze(vec3(d.x, d.y * .6, d.z)) * (.38 + fi * .17);
		vec2 wn = vec2(f * (7. + floor(h11(id) * 5.)), d.y * (430. - fi * 40.)); float lit = step(.66 - w_wake * .12, h21(floor(wn) + id * 7.)) * step(.25, fract(wn.x)) * step(.35, fract(wn.y));
		vec3 wc = mix(mix(accent_a.rgb, accent_b.rgb, step(.5, h11(id * 3.1 + fi))), vec3(1., .8, .6), step(.7, h21(floor(wn) + 3.)));
		float av = clamp(fwidth(wn.y) * 1.2 - .35, 0., 1.); lit = mix(lit, .16, av);
		c = mix(c, hz + wc * lit * (.50 - fi * .09) * smoothstep(-.30, .0, d.y + .12), body * smoothstep(-.45, -.12, d.y));
	}
	return c;
}
#elif SECTOR == 1
vec3 heavy(vec3 d){
	vec3 p = d * 2.2 + vec3(0., 0., w_flow * .004); int o = Q >= 2 ? 5 : 3; float w = fbm3(p * 1.3 + 4., o); float w2 = fbm3(p * 1.1 - w * 1.7 + 11., o); float n = fbm3(p * 1.5 + vec3(w, w2, w) * 2.3, o);
	float band = exp(-pow(dot(d, normalize(vec3(.35, .8, .5))) * 1.9, 2.)); float dens = smoothstep(.36, .78, n) * (.25 + band);
	vec3 col = mix(vec3(.16, .04, .42), vec3(.95, .42, .10), smoothstep(.35, .68, w2 + d.x * -.12)); col = mix(col, vec3(1., .82, .5), pow(smoothstep(.55, .85, n), 3.));
	float dust = smoothstep(.42, .62, fbm3(p * 2.1 + 31., o)); return haze(d) + col * dens * .80 * (1. - dust * .72 * band) * (1. + w_wake * .5);
}
vec3 sharp(vec3 d, vec3 low){
	float s = stars(d, 75., .72) + stars(d, 160., .80) * .55; vec3 sd = normalize(vec3(-.75, .12, -.65)); float m = dot(d, sd);
	vec3 c = low + mix(vec3(1., .85, .65), vec3(.75, .75, 1.), h31(floor(d * 75.))) * s * (1.5 - clamp(length(low) * 1.2, 0., 1.2));
	float ang = acos(clamp(m, -1., 1.)); c += vec3(1., .78, .45) * (smoothstep(.036, .030, ang) * 9. + exp(-ang * 16.) * 1.5 + exp(-ang * 4.) * .25);
	vec3 r = d - sd * m; c += vec3(1., .6, .25) * exp(-abs(r.y) * 160.) * exp(-ang * 3.5) * .9;   // lens streak
	return c;
}
#elif SECTOR == 2
vec3 heavy(vec3 d){
	float n = fbm3(d * 3. + vec3(0., w_flow * .04, 0.), 3); return haze(d) * (.7 + n * .7);
}
vec3 sharp(vec3 d, vec3 low){           // the hive sun: a hexagon of light in the roof
	vec3 c = low; vec2 p = d.xz / max(d.y, .02); vec2 a = abs(p); float h = max(a.x * .8660254 + a.y * .5, a.y);
	float b = d.y > 0. ? 1. : 0.; float ring = abs(fract(h * 3. - w_flow * .15) - .5); c += vec3(.75, 1., .62) * b * (smoothstep(.34, .31, h) * 1.5 + exp(-h * 3.) * .5 + smoothstep(.06, .0, ring) * exp(-h * 1.6) * .35);
	return c;
}
#elif SECTOR == 3
const vec3 SD = vec3(.2389, .2102, -.9480);   // where the star stands
vec3 heavy(vec3 d){
	float cosR = .682; float m = dot(d, SD); float ang = acos(clamp(m, -1., 1.)); float R = acos(cosR); vec3 c = haze(d); int o = Q >= 2 ? 5 : 3;
	vec3 tx = normalize(cross(SD, vec3(0., 1., 0.))), ty = cross(tx, SD); float pa = atan(dot(d, ty), dot(d, tx));
	if (ang < R){                        // boiling surface on a real sphere
		float sr = ang / R; float z = sqrt(max(1. - sr * sr, 0.)); vec3 q = vec3(cos(pa) * sr, sin(pa) * sr, z); q.xz = rot(w_flow * .008) * q.xz;
		float t = w_flow * .05; vec3 w = vec3(fbm3(q * 3. + t, o), fbm3(q * 3. + 7. - t, o), fbm3(q * 3. + 13., 3)); float n = fbm3(q * 5. + w * 3.4 + vec3(0., t, 0.), o); float cells = fbm3(q * 24. + w * 5., 3);
		float heat = smoothstep(.22, .80, n * .8 + cells * .25); float spot = smoothstep(.56, .68, fbm3(q * 2.3 + 40., 3));
		heat *= 1. - spot * .85; heat = clamp(heat + w_wake * .12 + beat * .05 * w_wake, 0., 1.3);
		vec3 s = mix(vec3(.10, .004, .0), vec3(.95, .13, .01), smoothstep(.1, .5, heat)); s = mix(s, vec3(1.5, .62, .12), smoothstep(.45, .8, heat)); s = mix(s, vec3(2.1, 1.5, .8), smoothstep(.80, 1.05, heat));
		c = s * (.35 + .55 * z) + vec3(1., .22, .03) * pow(1. - z, 3.) * 1.1;
	}
	float e = (ang - R) / R;             // corona and flares
	float n2 = fbm3(vec3(cos(pa) * 4., sin(pa) * 4., e * 2.5 - w_flow * .12), o); float n3 = fbm3(vec3(cos(pa) * 11., sin(pa) * 11., e * 5. - w_flow * .25), 3);
	float out_ = step(0., e); c += out_ * (vec3(1.4, .42, .07) * exp(-e * (18. - n3 * 10.)) * 1.2 + vec3(.9, .16, .03) * exp(-e * 3.4) * smoothstep(.25, .75, n2) * .9);
	float arc = exp(-pow((length(vec2(e * 1.1 + .02, sin(pa * 3. + 1.) * .16)) - .15 - .02 * sin(w_flow * .3)) * 60. * (.6 + n3), 2.)); c += out_ * vec3(1.8, .5, .1) * arc * .9;
	return c * (1. - w_dark * .6);
}
vec3 sharp(vec3 d, vec3 low){ return low + vec3(1., .7, .5) * stars(d, 90., .8) * smoothstep(.12, .0, length(low)) * .8; }
#else
const vec3 BH = vec3(0., .3240, -.9461);      // where the hole stands
vec3 space(vec3 d){ float n = fbm3(d * 2.4 + 3., 3); return haze(d) + vec3(.20, .10, .55) * smoothstep(.45, .8, n) * .30; }
vec3 disk(vec3 p, float r, vec3 rd){          // plasma: hot and white inside, violet outside, one side brighter (it races towards you)
	float a = atan(p.z, p.x); float sp = 5. / pow(r, 1.5); float t = w_flow * .35;
	float n = 0.; float amp = .6; for (int i = 0; i < 2; i++){ float ph = float(i) * .5; float k = fract(t * .08 + ph); float ww = 1. - abs(k * 2. - 1.); float ang = a + sp * (k - .5) * 14.; n += ww * vnoise(vec3(cos(ang) * r * .9, sin(ang) * r * .9, r * 3.6 + ph * 20.)) * .6 + ww * vnoise(vec3(cos(ang) * r * 2.3, sin(ang) * r * 2.3, r * 9.)) * .4; }
	float inr = smoothstep(2.6, 3.3, r), outr = smoothstep(9.5, 5., r); vec3 v = normalize(vec3(-p.z, 0., p.x)); float dop = 1. + .62 * dot(v, -rd); 
	float heat = pow(3. / r, 1.6); vec3 c = mix(vec3(.38, .12, 1.), vec3(1., .86, .95), clamp(heat * 1.15, 0., 1.)); c = mix(c, vec3(1., .35, .62), smoothstep(4.5, 7.5, r) * .5);
	return c * (heat * 2.6 + .22) * inr * outr * (.18 + 1.35 * n * n * 1.5) * dop * dop * dop;
}
vec3 heavy(vec3 d){
	// the camera looks at a black hole with radius 1 from 15 away; the disk is tilted
	vec3 z = BH, x = normalize(cross(z, vec3(0., 1., 0.))), y = cross(x, z); mat2 tl = rot(-.20), rl = rot(.30);
	vec3 rd = vec3(dot(d, x), dot(d, y), dot(d, z)); rd.xy = rl * rd.xy; vec3 ro = vec3(0., 0., -13.5); ro.yz = tl * ro.yz; rd.yz = tl * rd.yz;
	float b = length(cross(ro, rd)); float fac = dot(rd, -ro);
	if (fac < 0.) return space(d);
	vec3 p = ro + rd * max(0., fac - 11.5), v = rd; vec3 h = cross(p, v); float h2 = dot(h, h); vec3 col = vec3(0.); float tr = 1.; bool inside = false; int N = Q >= 3 ? 90 : Q == 2 ? 64 : 40; float gl = 0.;
	for (int i = 0; i < N; i++){
		float r = length(p); if (r < 1.){ inside = true; break; } if (r > 13. && dot(p, v) > 0.) break;
		float dt = clamp(r * .16, .06, .8) * (64. / float(N)); vec3 q = p; v += -1.5 * h2 * p / pow(r, 5.) * dt; p += v * dt;
		if (q.y * p.y < 0.){ vec3 c = mix(q, p, q.y / (q.y - p.y)); float cr = length(c); if (cr > 2.5 && cr < 9.6){ vec3 e = disk(c, cr, normalize(v)); col += e * tr; tr *= 1. - clamp(dot(e, vec3(.4)), 0., .75); } }
		gl += dt * exp(-abs(r - 1.55) * 7.) * .05;
	}
	col += vec3(.75, .6, 1.) * gl * tr * .6;
	if (!inside){                         // bent light: the stars swim around it
		vec3 o = normalize(v); o.yz = transpose(tl) * o.yz; o.xy = transpose(rl) * o.xy; vec3 w = x * o.x + y * o.y + z * o.z; col += space(w) * tr; float s = stars(w, 60., .74) + stars(w, 110., .8) * .6; col += vec3(.85, .85, 1.) * s * tr;
	}
	return col * (1. + w_wake * .25) * (1. - w_dark * .7);
}
vec3 sharp(vec3 d, vec3 low){ float away = smoothstep(.86, .70, dot(d, BH)); return low + vec3(.85, .85, 1.) * (stars(d, 110., .8)) * away * .8; }
#endif
vec3 cube(vec3 d){                       // soft studio light for reflections
	vec3 c = haze(d);
#if SECTOR == 0
	c *= 1.3; c += accent_a.rgb * smoothstep(.86, 1., sin(atan(d.x, d.z) * 5.)) * exp(-abs(d.y - .25) * 5.) * 1.2 + accent_b.rgb * smoothstep(.86, 1., sin(atan(d.x, d.z) * 4. + 1.)) * exp(-abs(d.y - .35) * 5.) * 1.2;
#elif SECTOR == 1
	c += vec3(1., .7, .35) * pow(max(dot(d, normalize(vec3(-.75, .12, -.65))), 0.), 20.) * 3. + vec3(.25, .1, .5) * smoothstep(.0, 1., d.y) * .4;
#elif SECTOR == 2
	c += vec3(.8, 1., .7) * (smoothstep(.75, .95, d.y) * 2.2 + smoothstep(.90, 1., sin(atan(d.x, d.z) * 6.)) * smoothstep(-.1, .2, d.y) * smoothstep(.75, .4, d.y) * 1.4) + vec3(.25, 1., .05) * exp(-abs(d.y + .1) * 12.) * .9;
#elif SECTOR == 3
	c += vec3(1.4, .42, .08) * smoothstep(.62, .76, dot(d, vec3(.2389, .2102, -.9480))) * 1.3;
#else
	c += vec3(.8, .7, 1.) * smoothstep(.90, .97, dot(d, BH)) * 2.5 + vec3(.5, .35, 1.) * smoothstep(.93, 1., sin(atan(d.x, d.z) * 3.)) * exp(-abs(d.y - .4) * 4.) * .7;
#endif
	return c * cube_gain;
}
void sky(){
	if (AT_CUBEMAP_PASS) COLOR = cube(EYEDIR);
	else if (PASS_LOW) COLOR = heavy(EYEDIR);
	else COLOR = sharp(EYEDIR, LOW_COLOR.rgb);
}
