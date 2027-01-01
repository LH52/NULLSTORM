shader_type spatial;
// Streams of light. Each instance is a lane (its -Z is the road, scale z = length); custom: x start, y speed, z hue, w size
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled, skip_vertex_transform;
#include "res://world/shaders/common.gdshaderinc"
varying vec3 c;
void vertex(){
	float L = length(MODEL_MATRIX[2].xyz); vec3 dir = MODEL_MATRIX[2].xyz / L; float t = fract(INSTANCE_CUSTOM.x + w_flow * INSTANCE_CUSTOM.y / L); vec3 p = MODEL_MATRIX[3].xyz + dir * (t - .5) * L;
	vec3 side = normalize(cross(dir, p - CAMERA_POSITION_WORLD)); float dist = length(p - CAMERA_POSITION_WORLD); float w = max(INSTANCE_CUSTOM.w, dist * .0011); float len = 5. + w_wake * 16.;
	VERTEX = (VIEW_MATRIX * vec4(p + side * VERTEX.x * w + dir * VERTEX.y * len, 1.)).xyz; float f = smoothstep(0., .06, t) * smoothstep(1., .94, t) * exp(-dist / 420.);
	c = mix(mix(accent_a.rgb, accent_b.rgb, step(.5, INSTANCE_CUSTOM.z)), vec3(1., .9, .75), step(.72, fract(INSTANCE_CUSTOM.z * 9.)) * .8) * f * (1.6 + w_wake * 2.) * (1. - w_dark);
}
void fragment(){ float a = (1. - abs(UV.x * 2. - 1.)); ALBEDO = c * a * (1. - UV.y) * 1.5; ALBEDO = clamp(ALBEDO, vec3(0.), vec3(8.)); }
