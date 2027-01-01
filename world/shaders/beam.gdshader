shader_type spatial;
// Columns and shafts of light. UV.y runs along the column
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
#include "res://world/shaders/common.gdshaderinc"
uniform vec4 col : source_color = vec4(1.0);
uniform float power = 1.0;
uniform float speed = 1.0;
uniform float fade_ends = 0.25;
varying vec3 w;
void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment(){ float f = abs(dot(normalize(NORMAL), normalize(VIEW))); float a = smoothstep(2., 16., length(w - CAMERA_POSITION_WORLD)) * pow(f, 2.5) * smoothstep(0., fade_ends, UV.y) * smoothstep(1., 1. - fade_ends, UV.y); float s = .6 + .4 * sin(w.y * .35 - world_time * 6. * speed + sin(UV.x * TAU * 3.) * 2.); ALBEDO = col.rgb * a * s * power * (1. - w_dark * .6) * smoothstep(1., 5., length(w - CAMERA_POSITION_WORLD)); ALBEDO = clamp(ALBEDO, vec3(0.), vec3(14.)); }
