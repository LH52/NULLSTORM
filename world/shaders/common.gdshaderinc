// Shared by every world shader. w_* globals are added at run time by WorldSky.globals()
global uniform float beat;
global uniform float intensity;
global uniform float overdrive;
global uniform float world_time;
global uniform vec3 player_pos;
global uniform vec4 accent_a : source_color;
global uniform vec4 accent_b : source_color;
global uniform vec3 w_cam;    // camera position without making the sky think it changed
global uniform float w_wake;  // 0..1.3 smoothed style rank + overdrive: the world wakes up
global uniform float w_flow;  // time that runs faster when the world is awake
global uniform float w_dark;  // blackout 0..1
global uniform float w_mad;   // NULLSTORM rank 0..1
global uniform float w_boss;

float sq(float x){ return x * x; }
float h11(float p){ p = fract(p * .1031); p *= p + 33.33; p *= p + p; return fract(p); }
float h21(vec2 p){ vec3 p3 = fract(vec3(p.xyx) * .1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
vec2 h22(vec2 p){ vec3 p3 = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973)); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.xx + p3.yz) * p3.zy); }
float h31(vec3 p3){ p3 = fract(p3 * .1031); p3 += dot(p3, p3.zyx + 31.32); return fract((p3.x + p3.y) * p3.z); }
vec3 h33(vec3 p3){ p3 = fract(p3 * vec3(.1031, .1030, .0973)); p3 += dot(p3, p3.yxz + 33.33); return fract((p3.xxy + p3.yxx) * p3.zyx); }
#ifdef VOL
uniform sampler3D vol : repeat_enable, filter_linear;      // 32^3 random values: one fetch gives smooth noise
float vnoise(vec3 x){ vec3 i = floor(x), f = fract(x); return textureLod(vol, (i + f * f * (3. - 2. * f) + .5) / 32., 0.).r; }
float fbm3(vec3 p, int n){ float a = .5, s = 0.; for (int i = 0; i < n; i++){ s += a * vnoise(p); p = p * 2.03 + vec3(17.1, 9.2, 5.7); a *= .5; } return s; }
#endif
mat2 rot(float a){ float c = cos(a), s = sin(a); return mat2(vec2(c, s), vec2(-s, c)); }
