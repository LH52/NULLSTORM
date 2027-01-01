shader_type spatial;
// Tentacles, cables, streamers: a tube along +Z (0..1) bent over a bezier curve whose points come from Cord. CUSTOM: radius is in the mesh
render_mode cull_back;
global uniform float world_time;
global uniform float beat;
instance uniform vec4 tint : source_color = vec4(1.0, 0.2, 0.5, 1.0);
instance uniform vec3 p1 = vec3(0.0, 0.0, 0.33);
instance uniform vec3 p2 = vec3(0.0, 0.0, 0.66);
instance uniform vec3 p3 = vec3(0.0, 0.0, 1.0);
instance uniform float flash = 0.0;
instance uniform float charge = 0.0;
instance uniform float fade = 0.0;
instance uniform float glowing = 0.0;  // 0 dark tentacle with rings of light, 1 a ribbon of light
varying float along;
void vertex(){
	float t = VERTEX.z; along = t; float u = 1.0 - t;
	vec3 c = 3.0 * u * u * t * p1 + 3.0 * u * t * t * p2 + t * t * t * p3;
	vec3 d = 3.0 * u * u * p1 + 6.0 * u * t * (p2 - p1) + 3.0 * t * t * (p3 - p2);
	d = normalize(d + vec3(0.0001, 0.0002, 0.0)); vec3 r = normalize(cross(d, abs(d.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0))); vec3 q = cross(r, d);
	VERTEX = c + r * VERTEX.x + q * VERTEX.y; NORMAL = normalize(r * NORMAL.x + q * NORMAL.y + d * 0.1);
}
void fragment(){
	if (fade > 0.0 && fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9, 78.2))) * 43758.5) < fade) discard;
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float ring = smoothstep(0.72, 0.95, sin(along * 46.0) * 0.5 + 0.5); float pulse = pow(0.5 + 0.5 * sin(along * 9.0 - world_time * 9.0), 4.0);
	ALBEDO = vec3(0.03, 0.028, 0.045); METALLIC = 0.5; ROUGHNESS = 0.35;
	vec3 dark = tint.rgb * (fr * 0.6 + ring * (0.9 + pulse * 2.0) + smoothstep(0.9, 1.0, along) * 2.5);
	vec3 lit = mix(tint.rgb, vec3(1.0), 0.35 * (1.0 - fr)) * mix(2.4, 0.3, along) * (0.7 + pulse);
	EMISSION = mix(mix(dark, lit, glowing) + tint.rgb * charge * 1.5, vec3(2.5), clamp(flash, 0.0, 1.0) * 0.8);
}
