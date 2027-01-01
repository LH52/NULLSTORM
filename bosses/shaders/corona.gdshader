shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "noise.gdshaderinc"
global uniform float world_time; global uniform float beat;
uniform vec4 col : source_color = vec4(1.0, .38, .06, 1.0); uniform float power = 1.0; uniform float inner = .28;   // star radius in half sizes
void vertex(){ MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment(){
	vec2 p = UV * 2.0 - 1.0; float r = length(p); if (r > 1.0) discard; float a = atan(p.y, p.x); vec2 d = p / max(r, .001); float ray = vnoise(vec3(d * 5.0, r * 2.0 - world_time * .8)) * .6 + vnoise(vec3(d * 17.0, world_time * .5)) * .4;
	float o = max(0.0, (r - inner) / (1.0 - inner)); float g = pow(max(0.0, 1.0 - o), 3.5) * (.35 + ray * ray * 2.2) + exp(-o * 16.0) * .8;
	ALBEDO = col.rgb * g * power * (1.0 + beat * .3) * smoothstep(1.0, .8, r);
}
