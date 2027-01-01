shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
#include "res://world/shaders/common.gdshaderinc"
uniform vec4 col : source_color = vec4(1.0, 0.1, 0.2, 1.0);
uniform float up = 1.0;
varying vec3 w;
void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment(){ float y = mix(UV.y, 1. - UV.y, up); y = 1. - y; float s = .5 + .5 * sin((w.x + w.z) * 3. + world_time * 20.); ALBEDO = col.rgb * sq(1. - y) * (.35 + .25 * s); ALBEDO = clamp(ALBEDO, vec3(0.), vec3(14.)); }
