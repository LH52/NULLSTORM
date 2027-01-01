shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
#include "noise.gdshaderinc"
global uniform float world_time;
instance uniform vec4 col : source_color = vec4(1.0, .1, .3, 1.0);
instance uniform float power = 0.0;  // 0 warning line, 1 full
instance uniform float fade = 1.0;
instance uniform float len = 50.0; instance uniform float wid = 1.0;
varying float yy;
void vertex(){ yy = VERTEX.y * len; float w = mix(min(1.0, .16 / wid), 1.35, power); VERTEX.xz *= w * (1.0 + power * .1 * sin(world_time * 60.0 + yy * .4)); }
void fragment(){
	float f = abs(dot(normalize(NORMAL), VIEW)); float n = vnoise(vec3(UV.x * 9.0, yy * .35 / max(.5, wid * .5) - world_time * 26.0, world_time * 5.0));
	float core = smoothstep(.5, .85, f), halo = pow(f, 1.6);
	vec3 hot = mix(col.rgb, vec3(1.0), .8) * core * (1.1 + n * 1.2) + col.rgb * halo * (.5 + n * 1.5);
	float dash = step(.35, fract(yy * .25 - world_time * 5.0));
	vec3 warn = col.rgb * (.5 + .9 * dash) * (1.0 + .6 * sin(world_time * 45.0));
	ALBEDO = mix(warn, hot, power) * fade * fade * mix(.12, 1.0, smoothstep(2.0, 16.0, -VERTEX.z));
}
