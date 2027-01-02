shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
#include "noise.gdshaderinc"
// Each instance reads where it stands from textures (one pair per form) and flies from form a to form b.
global uniform float beat; global uniform float world_time;
uniform sampler2D pa : filter_nearest, repeat_disable; uniform sampler2D da : filter_nearest, repeat_disable;
uniform sampler2D pb : filter_nearest, repeat_disable; uniform sampler2D db : filter_nearest, repeat_disable;
uniform mat4 xa; uniform mat4 xb;
uniform float morph = 1.0; uniform float swirl = 16.0; uniform float clock = 0.0; uniform float mouth = 0.0; uniform float pull_a = 0.0; uniform float pull_b = 0.0; uniform float burst = 0.0;
uniform vec4 col_a : source_color = vec4(1.0, .06, .62, 1.0); uniform vec4 col_b : source_color = vec4(1.0, .78, .3, 1.0);
uniform vec4 ripple = vec4(0.0, 0.0, 0.0, 9.0);   // xyz point that was hit, w seconds ago
uniform float anger = 0.0; uniform float ghost = 0.0;
instance uniform float flash = 0.0;
varying float kind; varying float rnd; varying float hot; varying vec3 lp; varying float lit;
mat3 rot(vec3 a, float t){ float c = cos(t), s = sin(t), i = 1.0 - c; return mat3(vec3(c + a.x * a.x * i, a.y * a.x * i + a.z * s, a.z * a.x * i - a.y * s), vec3(a.x * a.y * i - a.z * s, c + a.y * a.y * i, a.z * a.y * i + a.x * s), vec3(a.x * a.z * i + a.y * s, a.y * a.z * i - a.x * s, c + a.z * a.z * i)); }
void place(vec4 p, vec4 d, mat4 x, float pull, out vec3 pos, out vec3 dir, out float s){
	float k = d.w; pos = p.xyz; dir = d.xyz; s = p.w;
	if (k > 10.5){ float i = floor(k - 10.0); vec3 a = normalize(vec3(sin(i * 2.1), cos(i * 1.7), sin(i * 4.3 + 1.0))); mat3 r = rot(a, clock * (.25 + .17 * i) * (mod(i, 2.0) < .5 ? 1.0 : -1.0)); pos = r * pos; dir = r * dir; }
	if (abs(k - 2.0) < .1 || abs(k - 3.0) < .1) pos.y += (k < 2.5 ? -1.0 : 1.0) * mouth * 5.5;
	pos.x += sign(pos.x) * pull;
	pos = (x * vec4(pos, 1.0)).xyz; dir = mat3(x) * dir;
}
void vertex(){
	int id = INSTANCE_ID; ivec2 uv = ivec2(id % 64, id / 64); rnd = h11(float(id) * 1.37);
	vec4 P0 = texelFetch(pa, uv, 0), D0 = texelFetch(da, uv, 0), P1 = texelFetch(pb, uv, 0), D1 = texelFetch(db, uv, 0);
	vec3 p0, d0, p1, d1; float s0, s1; place(P0, D0, xa, pull_a, p0, d0, s0); place(P1, D1, xb, pull_b, p1, d1, s1);
	float t = clamp((morph - rnd * .4) / .6, 0.0, 1.0); float m = t * t * (3.0 - 2.0 * t); float mid = sin(m * PI);
	vec3 way = (h33(vec3(float(id), 3.1, 7.7)) - .5) * 2.0; vec3 pos = mix(p0, p1, m) + way * mid * swirl; vec3 dir = normalize(mix(d0, d1, m) + way * mid * 1.5 + 1e-4); float s = mix(s0, s1, m) * (1.0 - mid * .25);
	kind = m > .5 ? D1.w : D0.w;
	float rp = distance(pos, ripple.xyz) - ripple.w * 45.0; float wave = exp(-rp * rp * .03) * exp(-ripple.w * 4.0);
	pos += dir * (beat * s * (.25 + rnd * 1.1) * (1.0 + anger) + wave * 2.5 + s * .35 * sin(world_time * 2.0 + rnd * 40.0)); hot = wave * 2.0 + mid * .8;
	if (burst > 0.0){ pos += (normalize(pos - (xb * vec4(0, 0, 0, 1)).xyz) + way * .7) * burst * (30.0 + 90.0 * rnd); s *= max(0.0, 1.0 - burst * (.5 + .5 * rnd)); hot += 2.0; }
	vec3 u = abs(dir.y) < .99 ? vec3(0, 1, 0) : vec3(1, 0, 0); vec3 x = normalize(cross(u, dir)); mat3 b = mat3(x, dir, cross(x, dir)); b = b * rot(vec3(0, 1, 0), mid * 9.0 * way.x);
	lit = smoothstep(-.35, 1.0, dot(dir, normalize(vec3(.25, .75, .6) * vec3(1.0, 1.0, sign(CAMERA_POSITION_WORLD.z - pos.z + .01))))); lit *= lit;
	lp = VERTEX; VERTEX = b * (VERTEX * s) + pos; NORMAL = b * NORMAL;
}
void fragment(){
	vec2 w = fwidth(UV); vec2 eu = min(UV, 1.0 - UV) / max(w, vec2(1e-4)); float wm = max(w.x, w.y); float edge = (1.0 - smoothstep(.5, 2.2, min(eu.x, eu.y))) * COLOR.a * (1.0 - smoothstep(.05, .5, wm) * .8);
	float top = COLOR.r; float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); float sel = step(.8, rnd); float spec = kind > .5 && kind < 1.5 ? 1.0 : 0.0; if (kind > 10.5) spec = step(.9, fract(rnd * 7.31));
	vec3 c = mix(col_a.rgb, col_b.rgb, sel * .7); vec3 red = vec3(.5, .1, 1.0); c = mix(c, red, anger * step(.55, fract(rnd * 3.7)));
	ALBEDO = vec3(.03, .03, .05) + vec3(.2, .2, .26) * lit * (.5 + .5 * fract(rnd * 5.1));      // dark chrome: only the edges, the eyes and the blows shine METALLIC = .6; ROUGHNESS = .18 + .2 * rnd;
	float ring = smoothstep(.3, .34, length(lp.xz)) * (1.0 - smoothstep(.5, .54, length(lp.xz))) * top;
	float awake = .1 + .9 * step(.72, fract(rnd * 5.3));      // one in four sings aloud, the rest are its dark armor
	vec3 em = c * (.08 + lit * 1.5) * (awake * (edge * (.7 + 1.1 * beat) + ring * (.3 + sel * .6 + beat * 1.3)) + fr * .2 + .02 + hot * 1.6 * (.4 + top)); em += mix(c, vec3(1.0), .5) * spec * (1.5 + 1.0 * beat);
	EMISSION = mix(em, vec3(3.0), flash * .35);
	if (ghost > 0.0){ ALBEDO *= 1.0 - ghost; EMISSION = mix(EMISSION, c * (fr * 2.0 + edge * 2.0), ghost); }
}
