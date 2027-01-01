shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_always, shadows_disabled;
#include "enemy_body.gdshaderinc"
void vertex() { o_p = VERTEX; o_n = NORMAL; VERTEX += NORMAL * sin(world_time * 4.0 + VERTEX.y * 6.0) * 0.03; }
void fragment() {
	vec3 a; vec3 e; float m; float r; float rim; body(normalize(NORMAL), normalize(VIEW), a, e, m, r, rim); ALBEDO = e; ALPHA = clamp(0.35 + rim * 0.5 + flash, 0.0, 1.0);
}
