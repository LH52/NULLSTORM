shader_type spatial;
// A floor made of light which appears from the middle outwards: the ceiling during the gravity flip, and the safety net
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;
#include "res://world/shaders/common.gdshaderinc"
uniform float grow = 0.0;      // visible radius in metres
uniform float solid = 1.0;
uniform vec4 col : source_color = vec4(0.5, 0.2, 1.0, 1.0);
varying vec3 w; varying vec3 n0;
void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; n0 = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment(){
	vec2 p = abs(n0.y) > .5 ? w.xz : vec2(atan(w.x, w.z) * length(w.xz), w.y); float r = length(w.xz); vec2 q = p / 3.; const vec2 s = vec2(1., 1.7320508); vec2 h = s * .5; vec2 a = mod(q, s) - h, b = mod(q - h, s) - h; vec2 g = dot(a, a) < dot(b, b) ? a : b; vec2 id = q - g; vec2 ag = abs(g); float d = .5 - max(dot(ag, s * .5), ag.x);
	float rnd = h21(floor(id * 2. + .5)); float front = grow - r - rnd * 7.; if (front < 0.) discard; float fw = fwidth(d) + .001; float new = exp(-front * .25); float k = clamp(front * .4, 0., 1.); if (d < .5 - .5 * k - .001) discard;
	float pd = length(w - player_pos); float line = smoothstep(.045 + fw, .02, d); float foot = exp(-pd * .28); float wave = .5 + .5 * sin(r * .35 - world_time * 4.); vec3 c = mix(col.rgb, vec3(1.), .25 * foot);
	ALBEDO = c * (line * (.9 + foot * 2.5 + beat * .6) + new * 3. + .05 + step(.9, rnd) * wave * .25 + foot * .15) ; ALPHA = clamp((.50 + line * .5 + new) * solid, 0., 1.);
}
