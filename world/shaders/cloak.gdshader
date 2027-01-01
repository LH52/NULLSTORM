shader_type spatial;
// The merchant: a cloak with the night sky inside
render_mode unshaded, cull_back, fog_disabled, shadows_disabled;
#define VOL
#include "res://world/shaders/common.gdshaderinc"
uniform float hole = 0.0;      // 1: the dark inside of the hood
varying vec3 lp;
void vertex(){ lp = VERTEX; float k = smoothstep(.3, -.5, VERTEX.y); float a = atan(VERTEX.x, VERTEX.z); VERTEX.xz *= 1. + k * (.10 * sin(a * 7. + world_time * .6) + .05 * sin(a * 13. - world_time)) + .015 * sin(world_time * .8); }
void fragment(){
	vec3 d = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.)).xyz); float f = pow(1. - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0., 1.), 4.); vec3 p = d * 60.; vec3 i = floor(p); vec3 h = h33(i); float s = step(.86, h.x) * smoothstep(.22, .0, length(fract(p) - .5 - (h33(i + 9.) - .5) * .5)) * (.5 + .5 * sin(world_time * 2. + h.y * 30.)); float n = fbm3(d * 5. + world_time * .03, 4);
	float fold = .5 + .5 * sin(atan(lp.x, lp.z) * 14. + sin(lp.y * 5.) * 1.5); vec3 c = vec3(.012, .006, .035) + mix(accent_b.rgb, accent_a.rgb, n) * smoothstep(.45, .8, n) * .30 + s * 1.6; c += mix(accent_b.rgb, accent_a.rgb, smoothstep(-.4, .5, lp.y)) * (f * (.9 + fold * .9) + .035 * fold * fold); float hem = smoothstep(.02, .0, abs(lp.y + .47)); c += accent_a.rgb * hem * 1.5; ALBEDO = mix(c, vec3(.002) + s * .5, hole);
}
