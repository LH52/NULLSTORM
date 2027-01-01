shader_type spatial;
// Things in the air around the camera: sparks, ash, rain, motes. They wrap around the camera, so nothing is simulated.
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled, skip_vertex_transform;
#include "res://world/shaders/common.gdshaderinc"
uniform vec3 drift = vec3(0.0, 1.0, 0.0);
uniform float box = 50.0;
uniform float size = 0.05;
uniform float stretch = 0.0;
uniform float wobble = 1.0;
uniform vec4 col : source_color = vec4(1.0);
uniform float amount = 1.0;
varying vec3 c;
void vertex(){
	float id = float(INSTANCE_ID); vec3 h = h33(vec3(id * .137, id * .071, id * .313)); vec3 cam = CAMERA_POSITION_WORLD; vec3 p = h * box + drift * world_time * (.6 + h.y * .8) + vec3(sin(world_time * .7 + h.x * 40.), sin(world_time * .5 + h.z * 40.), cos(world_time * .6 + h.y * 40.)) * wobble; p = mod(p - cam, vec3(box)) - box * .5; float dist = length(p); vec3 w = cam + p;
	vec3 dir = normalize(drift + vec3(.001)); vec3 side; vec3 up; if (stretch > 0.){ side = normalize(cross(dir, p)); up = dir * stretch; } else { side = INV_VIEW_MATRIX[0].xyz; up = INV_VIEW_MATRIX[1].xyz; }
	float s = size * (.4 + h.z * 1.2); VERTEX = (VIEW_MATRIX * vec4(w + side * VERTEX.x * s + up * VERTEX.y * (stretch > 0. ? 1. : s), 1.)).xyz; c = mix(col.rgb, accent_b.rgb, step(.75, h.x)) * smoothstep(box * .5, box * .25, dist) * smoothstep(.6, 2.5, dist) * step(h.y, amount) * (1. + w_wake * 1.5) * (.5 + .5 * sin(world_time * 3. * h.x + h.z * 30.)) ;
}
void fragment(){ float r = length(UV - .5) * 2.; ALBEDO = c * (stretch > 0. ? (1. - abs(UV.x * 2. - 1.)) * (1. - abs(UV.y * 2. - 1.)) : pow(max(1. - r, 0.), 1.5)) * 2.; ALBEDO = clamp(ALBEDO, vec3(0.), vec3(8.)); }
