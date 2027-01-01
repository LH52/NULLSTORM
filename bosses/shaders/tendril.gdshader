shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "noise.gdshaderinc"
// a tube along z 0..1 bent on a cubic curve
global uniform float world_time; global uniform float beat;
uniform vec4 col_a : source_color = vec4(1.0, .5, .08, 1.0); uniform vec4 col_b : source_color = vec4(.9, .04, .02, 1.0); uniform float dark = 0.0;
instance uniform vec3 p0; instance uniform vec3 p1; instance uniform vec3 p2; instance uniform vec3 p3;
instance uniform float thick = 2.0; instance uniform float heat = 0.0; instance uniform float dissolve = 0.0;
varying float tt; varying float ang;
void vertex(){
	float t = VERTEX.z; float i = 1.0 - t; vec3 c = p0 * i * i * i + p1 * 3.0 * i * i * t + p2 * 3.0 * i * t * t + p3 * t * t * t;
	vec3 d = normalize((p1 - p0) * i * i + (p2 - p1) * 2.0 * i * t + (p3 - p2) * t * t + 1e-4); vec3 s = normalize(cross(d, abs(d.y) < .98 ? vec3(0, 1, 0) : vec3(1, 0, 0))); vec3 u = cross(s, d);
	float w = thick * (1.0 - t * .78) * (1.0 + .18 * sin(t * 26.0 - world_time * 9.0) + heat * .25) * (1.0 - smoothstep(.97, 1.0, t)); ang = atan(VERTEX.y, VERTEX.x); tt = t;
	NORMAL = normalize(s * VERTEX.x + u * VERTEX.y); VERTEX = c + NORMAL * w;
}
void fragment(){
	float n = vnoise(vec3(cos(ang) * 2.0, sin(ang) * 2.0, tt * 14.0 - world_time * 4.0)); if (n < dissolve) discard; float fr = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0); float v = smoothstep(.45, .8, n);
	vec3 bright = mix(col_b.rgb, col_a.rgb, v) * (.7 + v * 2.4 + heat * 2.0) + col_a.rgb * fr * 1.2;
	vec3 night = vec3(.004) + col_a.rgb * (pow(fr, 3.0) * 2.6 + step(.93, fract(tt * 9.0 - world_time * .8)) * (1.0 + beat * 2.0) + heat * (.4 + v * 2.0));
	ALBEDO = mix(bright, night, dark);
}
