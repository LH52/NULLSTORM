shader_type spatial;
// Shock ring: a low wall of light to jump over. UV.y: 0 top, 1 floor
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
global uniform float world_time;
instance uniform vec4 tint : source_color = vec4(1.0, 0.3, 0.1, 1.0);
instance uniform float fade = 0.0;
void fragment(){
	float y = 1.0 - UV.y; float n = 0.5 + 0.5 * sin(UV.x * 180.0 + world_time * 22.0) * sin(UV.x * 67.0 - world_time * 13.0);
	float a = pow(1.0 - y, 2.0) * (0.55 + 0.45 * n) + smoothstep(0.12, 0.0, y) * 1.5 + smoothstep(0.05, 0.0, abs(y - 0.95)) * 0.8;
	ALBEDO = mix(tint.rgb, vec3(1.0), smoothstep(0.2, 0.0, y) * 0.6) * a * 2.2 * (1.0 - fade);
}
