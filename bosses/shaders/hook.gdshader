shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, depth_test_disabled, shadows_disabled;
global uniform float world_time; global uniform float beat;
instance uniform float on = 1.0;
varying float near;
void vertex(){ MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); float d = length(MODELVIEW_MATRIX[3].xyz); VERTEX *= .8 + d * .011; near = smoothstep(95.0, 25.0, d); }
void fragment(){
	vec2 p = UV * 2.0 - 1.0; float a = world_time * 1.6; p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p; float r = length(p); float w = fwidth(r) * 1.5;
	float sq = abs(p.x) + abs(p.y); float ring = (1.0 - smoothstep(.0, .05 + w, abs(r - .8 + beat * .1))) * step(.3, abs(fract(atan(p.y, p.x) / TAU * 4.0) - .5) * 2.0);
	float dia = 1.0 - smoothstep(.0, .06 + w, abs(sq - .42)); float dot_ = 1.0 - smoothstep(.1, .14 + w, sq);
	ALBEDO = vec3(.4, 1.0, .85) * (ring * 1.4 + dia * 1.8 + dot_ * 3.0) * on * (.12 + .88 * near) * .7;
}
