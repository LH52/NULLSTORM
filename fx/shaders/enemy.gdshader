shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "enemy_body.gdshaderinc"
void vertex() { o_p = VERTEX; o_n = NORMAL; if (style == 4) VERTEX += NORMAL * (sin(world_time * 5.0 + dot(VERTEX, vec3(3.0))) * 0.5 + beat) * 0.018; }
void fragment() {
	vec3 n = normalize(NORMAL); if (style == 3) { n = normalize(cross(dFdy(VERTEX), dFdx(VERTEX))); if (dot(n, VIEW) < 0.0) n = -n; NORMAL = n; }
	vec3 a; vec3 e; float m; float r; float rim; body(n, normalize(VIEW), a, e, m, r, rim); ALBEDO = a; EMISSION = e; METALLIC = m; ROUGHNESS = r; SPECULAR = 0.6;
}
