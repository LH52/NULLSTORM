shader_type spatial;
// A hole in the world: swirling disc
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
global uniform float world_time;
instance uniform vec4 tint : source_color = vec4(0.6, 0.2, 1.0, 1.0);
instance uniform float fade = 0.0;
void fragment(){
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x); float e = 0.82 + 0.06 * sin(a * 7.0 + world_time * 5.0) + 0.04 * sin(a * 13.0 - world_time * 8.0);
	float arms = pow(0.5 + 0.5 * sin(a * 3.0 + 9.0 / (r + 0.15) - world_time * 7.0), 3.0); float rim = exp(-abs(r - e) * 26.0);
	vec3 c = tint.rgb * (arms * r * 1.4 + rim * 4.0) + vec3(1.0) * rim * rim; float al = smoothstep(e + 0.05, e - 0.02, r) * 0.95 + rim;
	ALBEDO = c; ALPHA = clamp(al, 0.0, 1.0) * (1.0 - fade);
}
