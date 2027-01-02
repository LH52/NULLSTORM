// The material of everything you can stand on. One MultiMesh per shape; the look comes from SECTOR (0..4), Q (quality) and INSTANCE_CUSTOM:
// x kind: 0 floor 1 wall-run wall 2 solid 3 underside 4 light strip 5 energy bridge   y random phase   z edge strength   w 1 = warns (about to fall)
render_mode diffuse_burley, specular_schlick_ggx, cull_back, skip_vertex_transform;
#include "res://world/shaders/common.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float assemble = 1.0;    // 0..1 the arena flies together
uniform float tear = 0.0;        // 0..1 and is torn apart
uniform vec3 tear_to = vec3(0.0, 60.0, -400.0);
uniform vec4 glitch_col : source_color = vec4(0.0);   // trial rooms: a = how corrupted
uniform vec3 wave_from = vec3(0.0);
uniform float wave_r = -100.0;   // ring of light which runs over the arena (room cleared, portals, landings)
varying vec3 wpos;
varying vec3 lpos;
varying vec3 ln;
varying flat vec3 hs;
varying flat vec4 cu;
varying flat vec4 tint;
varying flat vec3 rnd;

void vertex(){
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	hs = s * .5; lpos = VERTEX * s; ln = NORMAL; cu = INSTANCE_CUSTOM; tint = COLOR;
	vec3 o = MODEL_MATRIX[3].xyz; rnd = h33(floor(o * 3.) + cu.y * 91.);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	vec3 moved = wpos;
	float a = clamp(assemble * 1.9 - .9 * clamp(length(o.xz) / 75., 0., 1.), 0., 1.);
	if (a < 1.){
		float e = 1. - a; e = e * e * e;
		mat2 r = rot(e * (rnd.x - .5) * 7.);
		vec3 q = moved - o; q.xy = r * q.xy; moved = o + q * (1. - e * .6) + vec3((rnd.y - .5) * 90., (rnd.z > .5 ? 1. : -1.) * (60. + 90. * rnd.x), (rnd.x - .5) * 90.) * e;
	}
	if (tear > 0.){
		float t = clamp(tear * 2.2 - rnd.x * .7 - clamp(length(o.xz) / 75., 0., 1.) * .5, 0., 1.);
		float e = t * t * t; vec3 q = moved - o; q.yz = rot(t * t * (rnd.y - .5) * 14.) * q.yz; q.xz = rot(t * t * (rnd.z - .5) * 9.) * q.xz;
		vec3 c = mix(o + vec3(0., t * t * 30. * (rnd.x - .2), 0.), tear_to, e); c.xz = rot(t * t * 1.5) * c.xz; moved = c + q * (1. - e * .97);
	}
	if (glitch_col.a > 0.){ float g = step(.985, h31(vec3(floor(o.xz), floor(world_time * 9.)))); moved.x += g * (rnd.x - .5) * 1.2; }
	VERTEX = (VIEW_MATRIX * vec4(moved, 1.)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * NORMAL, 0.)).xyz);
}
#if SECTOR == 0
const vec3 PLATE = vec3(.62, .66, .74); const vec3 LIP = vec3(1., .93, .80);      // pale steel against the cyan and pink city
#elif SECTOR == 1
const vec3 PLATE = vec3(.40, .64, .74); const vec3 LIP = vec3(.55, .93, 1.);      // ice against brown rock
#elif SECTOR == 2
const vec3 PLATE = vec3(.78, .68, .60); const vec3 LIP = vec3(1., .86, .70);      // warm clay against the green hive
#elif SECTOR == 3
const vec3 PLATE = vec3(.52, .62, .72); const vec3 LIP = vec3(.72, .92, 1.);      // cold ash against the fire
#else
const vec3 PLATE = vec3(.44, .70, .66); const vec3 LIP = vec3(.60, 1., .90);      // jade against the violet void
#endif
float ln_(float x, float w, float fw){ return smoothstep(w + fw, max(w - fw, 0.), abs(x)) * min(1., w / fw + .25); }
float edge(vec2 UV_, vec2 UV2_){                      // metres to the nearest edge of this face
	if (UV2_.x < .5){
		vec3 d = hs - abs(lpos); vec3 n = abs(ln);
		return n.x > .5 ? min(d.y, d.z) : n.y > .5 ? min(d.x, d.z) : min(d.x, d.y);
	}
	if (UV2_.x < 1.5) return UV_.x * hs.x * UV2_.y;
	return min((1. - abs(UV_.x)) * hs.x * UV2_.y, hs.y - abs(lpos.y));
}
vec2 face_uv(vec3 n){ vec3 a = abs(n); return a.y > .6 ? wpos.xz : a.x > a.z ? wpos.zy : wpos.xy; }

// every pattern gives: x bright lines, y dark relief 0..1 (1 = high), z second color amount, w extra roughness
#if SECTOR == 0
vec4 pattern(vec2 p, float fw, bool top){
	vec2 g = abs(fract(p / 6.) - .5) * 6.; float grid = ln_(min(3. - g.x, 3. - g.y), .03, fw);
	vec2 c = floor(p / 1.5), f = fract(p / 1.5) - .5; float h = h21(c); float big = h21(floor(p / 12.));
	float d = h < .35 ? abs(f.x) : h < .7 ? abs(f.y) : h < .8 ? abs(abs(f.x + f.y) - .5) * .7 : 1.;
	float tr = ln_(d * 1.5, .035, fw) * step(.42, big); float node = h > .8 && h < .87 ? ln_(length(f) * 1.5 - .25, .05, fw) * step(.42, big) : 0.;
	float run = smoothstep(.75, 1., sin((h < .35 ? p.y : p.x) * .35 - w_flow * 3. + big * 40.));
	float plate = smoothstep(0., .1, min(3. - g.x, 3. - g.y));
	return vec4(grid * .45 + (tr + node) * (.18 + run * 1.8), plate * (.75 + .25 * step(.5, h21(floor(p / 3.)))), run * .8 + step(.75, big) * .5, h21(floor(p / 3.)) * .25);
}
#elif SECTOR == 1
vec4 pattern(vec2 p, float fw, bool top){
	float n = texture(noise_tex, p * .035).r; float cr = texture(noise_tex, p * .05).g;
	float l = 0.; float z = 0.;
	if (top){
		float r = length(p), a = atan(p.y, p.x); float R = r / 9.; float ring = abs(fract(R) - .5) * 9.;
		l = ln_(4.5 - ring, .05, fw) + ln_(4.1 - ring, .02, fw) * .6;
		float k = floor(R + .5); float seg = 24. + k * 12.; float aa = abs(fract(a / TAU * seg + w_flow * .01 * (mod(k, 2.) * 2. - 1.)) - .5) / seg * TAU * r;
		l += ln_(aa, .03, fw) * step(3.7, ring) * step(ring, 4.5) * 1.2;
		vec2 c = floor(p / 5.), f = fract(p / 5.) - .5; vec2 o = (h22(c) - .5) * .6; float s = length(f - o) * 5.;
		float st = step(.55, h21(c + 7.)); l += st * (ln_(s, .1, fw) * 2. + ln_(s - .35, .02, fw)); z = st * step(s, .6);
	} else l = ln_(abs(fract(p.y / 5.) - .5) * 5., .03, fw) * .5;
	float crack = 1. - smoothstep(.0, .05, cr);
	return vec4(l * .6 + crack * .25, n * (1. - crack * .7), max(z, crack), .35 * n);
}
#elif SECTOR == 2
vec4 pattern(vec2 p, float fw, bool top){
	vec2 q = p / 2.2; const vec2 s = vec2(1., 1.7320508); vec2 h = s * .5; vec2 a = mod(q, s) - h, b = mod(q - h, s) - h; vec2 g = dot(a, a) < dot(b, b) ? a : b; vec2 id = q - g;
	vec2 ag = abs(g); float d = (.5 - max(dot(ag, s * .5), ag.x)) * 2.2;
	float r = h21(floor(id * 2. + .5)); float w = .5 + .5 * sin(length(id) * .55 - w_flow * 2. + r * 2.);
	float lit = smoothstep(.93, 1., r * .55 + w * .5);
	return vec4(ln_(d, .035, fw) * .5 + lit * smoothstep(.1, .5, d) * .35 + ln_(d - .22, .015, fw) * .25 * step(.6, r), smoothstep(.0, .14, d) * (.7 + .3 * r), step(.8, r) * .6, r * .2);
}
#elif SECTOR == 3
vec4 pattern(vec2 p, float fw, bool top){
	float w = texture(noise_tex, p * .012).r; vec2 q = p * .028 + w * .12; float c = texture(noise_tex, q).g; float c2 = texture(noise_tex, q * 3.1 + .3).g; float n = texture(noise_tex, p * .09).r;
	float open = smoothstep(.42, .7, w + .12 * sin(w_flow * .5 + w * 20.)); float cw = mix(.012, .06, open);
	float core = 1. - smoothstep(cw * .25, cw, c); float halo = exp(-c * 14.) * open; float fine = (1. - smoothstep(.0, .05, c2)) * open;
	return vec4(core * (.25 + open * 1.5) + fine * .25 + halo * .22, n * smoothstep(0., .09, c) * .9 + .1, 1. - core * .8, .3 * n);
}
#else
vec4 pattern(vec2 p, float fw, bool top){
	float n = texture(noise_tex, p * .02).r; float l = 0.; float z = 0.;
	if (top){
		float r = length(p) + .001, a = atan(p.y, p.x); float lr = log(r) * 4.; float fr = fwidth(lr); float sp = a / TAU * 48.; float tw = sp + log(r) * 3.;
		float w1 = abs(fract(lr - w_flow * .12) - .5), w2 = abs(fract(tw) - .5); float m = r / 7.6;
		l = ln_((.5 - w1) * r / 4., .03, fw) * .8 + ln_((.5 - w2) * m, .025, fw) * .5;
		z = smoothstep(.6, 1., sin(lr * 1.5 - w_flow * 1.5));
	} else l = ln_(abs(fract(p.x / 3.) - .5) * 3., .02, fw) * .5 * step(.5, h11(floor(p.x / 3.)));
	float v = abs(texture(noise_tex, p * .011 + .2).r - .5); float vein = smoothstep(.012, .0, v);
	return vec4(l * .55 + vein * .3, .6 + .4 * n, max(z, vein), n * .1);
}
#endif

void fragment(){
#ifdef T1
	ALBEDO = vec3(.1); METALLIC = .5; ROUGHNESS = .2; EMISSION = vec3(edge(UV, UV2));
#else
	int kind = int(cu.x + .5); vec3 n = normalize(MODEL_NORMAL_MATRIX * ln); bool top = abs(n.y) > .6; vec2 p = face_uv(n);
	float fw = max(length(fwidth(p)) * .75, .002); float ed = edge(UV, UV2); vec3 ca = accent_a.rgb, cb = accent_b.rgb;
	float dist = length(wpos - w_cam); float pd = length(wpos - player_pos); float R = length(wpos.xz);
#ifdef T2
	vec4 pt = vec4(.1);
#else
	vec4 pt = pattern(p, fw, top);
#endif
 float far = exp(-dist * .012);
	// what wakes the lines up: the beat rolling outwards, the player's steps, the style rank
	float roll = exp(-sq((R - (1. - beat) * 70.) * .16)) * beat; float ripple = exp(-pd * .16) * (.55 + .45 * sin(pd * 1.7 - world_time * 9.)); float ring = exp(-sq((length(wpos - wave_from) - wave_r) * .35));
	float live = .30 + w_wake * .5 + roll * (.5 + w_wake) + ripple * .9 + ring * 4. + overdrive * .6 + w_mad * (.6 + .6 * sin(R * .6 - world_time * 8.));
	vec3 lc = mix(ca, cb, clamp(pt.z + w_mad * .5 * sin(world_time * 3. + R * .2), 0., 1.)); vec3 em = vec3(0.);
	float aa = length(vec2(dFdx(ed), dFdy(ed))) + .002; float e1 = ln_(ed, .07, aa), e2 = exp(-ed * 3.5), e3 = exp(-ed * .9);
	vec3 ec = LIP; ec = mix(ec, tint.rgb, step(.01, tint.r + tint.g + tint.b));
	vec3 base; float metal, rough;
	// Platforms are pale, matt and solid, in a color the background of that world does not have: you always see where you can land.
	base = PLATE * (.62 + .38 * pt.y); metal = 0.; rough = clamp(.62 + pt.w, 0., 1.);
	float face = top ? (n.y > 0. ? 1. : .34) : .46; if (kind == 2 && !top) face = .62;
	float calm = top ? .30 : .45;
	em += lc * pt.x * live * calm * (.35 + .65 * far) * 1.5;
	float es = (kind == 2 ? .7 : 1.) * cu.z * (1. + beat * .5 * (.4 + w_wake) + ring * 2.);
	em += ec * (e1 * 2.3 + e2 * .3 + e3 * .04) * es;
	if (kind == 1 && !top){                       // wall-run walls: arrows racing along them, brighter when you are close
		vec2 w = abs(n.x) > abs(n.z) ? vec2(lpos.z, lpos.y) : vec2(lpos.x, lpos.y); if (UV2.x < .5) w.x = abs(ln.x) > .5 ? lpos.z : lpos.x;
		float band = smoothstep(hs.y * .55, hs.y * .45, abs(w.y)); float ch = fract((w.x - abs(w.y) * .8 - w_flow * 5.) / 5.); float afw = fwidth(w.x) / 5. + .01;
		float arrow = smoothstep(.0, afw * 2., ch) * smoothstep(.26 + afw, .26, ch); float near = .16 + .9 * exp(-pd * .07);
		em += cb * arrow * band * near * (.9 + roll) * 1.1; em += cb * ln_(abs(w.y) - hs.y * .55, .05, fw) * near * 1.6; base *= .6;
	}
	if (kind == 2 && !top){                       // pillars: slow light climbing
		float cl = fract((wpos.y - w_flow * 4.) / 14. + cu.y); em += ec * smoothstep(.93, 1., cl) * .55 * far * (1. + w_wake);
	}
	if (kind == 3){ em *= .6; }
	if (kind == 4){ em = ec * (2.6 + 2.2 * beat * (.3 + w_wake)) * (tint.a > 1.5 ? .5 : 1.); base = vec3(0.); }
	if (kind == 5){                               // energy: hex weave that flows
		vec2 q = p * 1.1; float f = abs(sin(q.x + q.y * .5) * sin(q.y - q.x * .5)); base = ec * .5; em += ec * .11; metal = 0.; rough = .3;
		em += ec * (smoothstep(.1, .0, f) * .35 + .07 + .25 * smoothstep(.8, 1., sin((p.x + p.y) * .5 - world_time * 5.))) * (.6 + live * .4);
	}
	if (cu.w > 0.){ float bl = .5 + .5 * sin(world_time * 22.); em = mix(em, vec3(1., .12, .02) * (1.2 + 2.5 * bl) * (.25 + e1 + e2 + step(.5, fract((p.x + p.y) * .5))*.5), clamp(cu.w, 0., 1.)); }
	if (glitch_col.a > 0.){
		float gl = step(.93, h21(floor(vec2(p.x * .7, p.y * 3.) + floor(world_time * 7.)))) ; float v = texture(noise_tex, p * .03 + .02 * world_time * vec2(.2, .1)).g;
		em = mix(em, glitch_col.rgb * dot(em, vec3(.5)) , .6 * glitch_col.a) + glitch_col.rgb * (gl * .5 + (1. - smoothstep(0., .05, v)) * .9) * glitch_col.a;
	}
	float dk = w_dark; em *= mix(1., .12 + e1 * .9 + exp(-pd * .3) * .6, dk);
	base *= 1. - dk * .8;
	if (kind != 4 && kind != 5) em += base * face * (SECTOR == 3 ? .34 : .29) * (1. - .85 * glitch_col.a * .5);   // own light, so that no platform ever sinks into the dark
	em *= .3 + .7 * smoothstep(1., 11., dist);          // what is right in front of the eyes must not blind
	ALBEDO = base * (SECTOR == 3 ? .13 : .24); METALLIC = metal; ROUGHNESS = clamp(rough, .06, 1.); SPECULAR = .5; EMISSION = clamp(em, vec3(0.), vec3(6.));
#endif
}
#ifndef T1
void light(){                            // the colored lights of the world shape the platforms, but may not dye them
	vec3 c = LIGHT_COLOR; if (LIGHT_IS_DIRECTIONAL) c = mix(vec3(dot(c, vec3(.3, .55, .15))), c, .18);
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0., 1.) * ATTENUATION * c / PI;
}
#endif
