shader_type spatial;
// Living chrome: drops of metal which never hold still
render_mode unshaded, cull_back, fog_disabled, shadows_disabled, skip_vertex_transform;
#define SECTOR 2
#include "res://world/shaders/common.gdshaderinc"
#include "res://world/shaders/haze.gdshaderinc"
varying vec3 wp; varying vec3 wn;
float f(vec3 p, float s){ float t = world_time * .7 + s; return (sin(p.x * 3.1 + t) * sin(p.y * 2.7 - t * 1.1) + sin(p.z * 3.7 + t * .8) * sin(p.x * 2.3 + 1.7 * p.y)) * .13 * (1. + w_wake * .6 + beat * .5); }
void vertex(){ float s = INSTANCE_CUSTOM.x * 50.; vec3 n = normalize(VERTEX); float a = f(n, s); vec3 t = normalize(cross(n, vec3(.3, 1., .2))), b = cross(n, t); float dx = f(normalize(n + t * .05), s), dy = f(normalize(n + b * .05), s); vec3 v = VERTEX * (1. + a); vec3 nn = normalize(n - (t * (dx - a) + b * (dy - a)) * 20. * .8);
	VERTEX = v; NORMAL = nn; wp = (MODEL_MATRIX * vec4(v, 1.)).xyz; wp.y += sin(world_time * .5 + s) * 5.; VERTEX = (VIEW_MATRIX * vec4(wp, 1.)).xyz; wn = normalize(mat3(MODEL_MATRIX) * nn); }
void fragment(){ vec3 to = wp - CAMERA_POSITION_WORLD; float dist = length(to); vec3 d = to / dist; vec3 n = normalize(wn); vec3 r = reflect(d, n); vec3 c = haze(r) * 1.6 + vec3(.9, 1., .85) * (smoothstep(.55, .75, r.y) * 1.3 + smoothstep(.86, .93, sin(atan(r.x, r.z) * 5.)) * smoothstep(-.2, .1, r.y) * .6) + accent_a.rgb * exp(-abs(r.y + .15) * 8.) * 1.1; float fr = pow(1. - clamp(dot(-d, n), 0., 1.), 4.); c = c * mix(.55, 1.2, fr); ALBEDO = back(mix(c, haze(d), 1. - exp(-sq(dist / 420.)))) * (1. - w_dark * .8); }
