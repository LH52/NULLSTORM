shader_type spatial;
// Plain shining thing with a hot middle
render_mode unshaded, cull_back, shadows_disabled;
#include "res://world/shaders/common.gdshaderinc"
uniform vec4 col : source_color = vec4(1.0);
uniform float power = 3.0;
void fragment(){ float f = pow(max(dot(normalize(NORMAL), normalize(VIEW)), 0.), 2.); ALBEDO = mix(col.rgb, vec3(1.), f * .55) * power * (1. + beat * .35); }
