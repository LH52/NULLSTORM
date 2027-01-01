shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
#include "noise.gdshaderinc"
global uniform float world_time;
instance uniform vec4 col : source_color = vec4(1.0, .3, .1, 1.0);
instance uniform float fade = 1.0; instance uniform float rad = 1.0;
instance uniform float gap_at = 0.0; instance uniform float gap_w = 0.0;   // radians, a door in the wall
varying vec3 op;
void vertex(){ op = VERTEX; VERTEX.xz *= 1.0 - (VERTEX.y + .5) * 1.6 / max(rad, 2.0); }
void fragment(){
	float a = atan(op.z, op.x); float h = op.y + .5; float n = vnoise(vec3(vec2(cos(a), sin(a)) * rad * .8, h * 2.0 - world_time * 5.0)); float m = vnoise(vec3(vec2(cos(a), sin(a)) * rad * .25, world_time * 3.0));
	float flame = smoothstep(h * 1.25 - .25, h * 1.25 + .25, n * .75 + m * .5); float line = 1.0 - smoothstep(.0, .12, h);
	float top = 1.0 - smoothstep(.0, .05, abs(h - .55));
	float d = abs(mod(a - gap_at + PI, TAU) - PI); float open = gap_w > 0.0 ? smoothstep(gap_w * .96, gap_w, d) : 1.0; float post = gap_w > 0.0 ? (1.0 - smoothstep(.0, .6 / rad, abs(d - gap_w))) * step(gap_w * .98, d) : 0.0;
	ALBEDO = (col.rgb * (flame * 1.3 * (1.0 - h * .7) + top * .5) + mix(col.rgb, vec3(1.0), .6) * (line * 3.2 + post * 3.0)) * fade * open;
}
