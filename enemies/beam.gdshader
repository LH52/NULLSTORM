shader_type spatial;
// Sight lines, threads, lasers: a cylinder of light along Z
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
global uniform float world_time;
instance uniform vec4 tint : source_color = vec4(1.0, 0.2, 0.3, 1.0);
instance uniform float power = 1.0;
instance uniform float dash = 0.0;     // running dashes per meter
instance uniform float len = 1.0;
varying float z;
void vertex(){ z = VERTEX.z; }
void fragment(){
	float c = pow(clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	float k = dash > 0.0 ? 0.25 + 0.75 * smoothstep(0.35, 0.65, abs(fract(z * len * dash + world_time * 2.5) - 0.5) * 2.0) : 1.0;
	ALBEDO = mix(tint.rgb, vec3(1.0), c * 0.5 * min(power, 1.0)) * c * k * power * 2.0;
}
