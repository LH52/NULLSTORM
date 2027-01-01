shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Black hole: marches bent light rays, so the disk shows above and below the shadow. Quad of 1 m, scaled by size
global uniform float world_time;
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D noise_a : repeat_enable, filter_linear_mipmap;
uniform int steps = 40;
instance uniform vec4 tint : source_color = vec4(0.6, 0.2, 1.0, 1.0);
instance uniform float size = 3.0;
instance uniform float power = 1.0;
instance uniform vec3 axis = vec3(0.2, 1.0, 0.1);
varying vec3 v_w; varying flat vec3 v_o;
vec3 hue(vec3 c, float a) { const vec3 k = vec3(0.57735); return max(vec3(0.0), c * cos(a) + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - cos(a))); }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec3 to = normalize(CAMERA_POSITION_WORLD - o); vec3 x = normalize(cross(INV_VIEW_MATRIX[1].xyz, to)); vec3 y = cross(to, x); float s = size * 3.0 * max(power, 0.001);
	float d = distance(CAMERA_POSITION_WORLD, o); vec3 p = o + (x * (UV.x * 2.0 - 1.0) + y * (1.0 - UV.y * 2.0)) * s + to * min(size * 0.4, d * 0.3); v_w = p; v_o = o; VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float R = size * max(power, 0.001); vec3 ro = (CAMERA_POSITION_WORLD - v_o) / R; vec3 rd = normalize(v_w - CAMERA_POSITION_WORLD); vec2 uv = UV * 2.0 - 1.0; float ur = length(uv); if (ur > 1.0) discard;
	float b0 = -dot(ro, rd); ro += rd * max(0.0, b0 - 3.0); vec3 ax = normalize(axis); vec3 e1 = normalize(cross(ax, vec3(0.31, 0.2, 0.9))); vec3 e2 = cross(ax, e1); vec3 d0 = rd;
	vec3 col = vec3(0.0); float al = 0.0; bool hole = false; float st = 6.0 / float(steps); vec3 p = ro; vec3 v = rd; float jit = fract(52.98 * fract(dot(FRAGCOORD.xy, vec2(0.0671, 0.00584)))); p += v * st * jit * 0.5;
	for (int i = 0; i < steps; i++) {
		float r2 = dot(p, p); float r = sqrt(r2); if (r < 0.42) { hole = true; break; } v = normalize(v - p / r * (0.34 / r2) * st); vec3 np = p + v * st * clamp(r * 0.7, 0.4, 1.3); float h0 = dot(p, ax); float h1 = dot(np, ax);
		if (h0 * h1 < 0.0) { vec3 x = mix(p, np, h0 / (h0 - h1)); float q = length(x); if (q > 0.72 && q < 2.5) {
			float a = atan(dot(x, e2), dot(x, e1)); float sw = a * 0.31831 + 1.4 / q + world_time * 0.55; float n = texture(noise_a, vec2(sw, q * 0.55)).r * 0.6 + texture(noise_a, vec2(sw * 2.0, q * 1.7)).r * 0.4;
			float m = smoothstep(2.5, 1.2, q) * smoothstep(0.72, 0.86, q); float dn = smoothstep(0.32, 0.72, n) * m; float dop = 1.0 + 0.65 * dot(normalize(cross(ax, x)), -d0); float ht = smoothstep(1.7, 0.75, q);
			vec3 c = mix(mix(hue(tint.rgb, -0.45), tint.rgb * 1.6, ht), mix(hue(tint.rgb, 0.7), vec3(1.0), 0.45) * 2.6, ht * ht * ht) * dn * dop; col += c * (1.0 - al); al += (1.0 - al) * clamp(dn * 0.9, 0.0, 1.0); } }
		p = np; if (r > 3.3 && dot(p, v) > 0.0) break;
	}
	float edge = smoothstep(1.0, 0.72, ur); vec3 bg = vec3(0.0);
	if (!hole) { vec3 dv = v - d0; vec2 off = vec2(dot(dv, INV_VIEW_MATRIX[0].xyz), -dot(dv, INV_VIEW_MATRIX[1].xyz)) * 0.33 * edge; bg = textureLod(scr, clamp(SCREEN_UV + off, 0.002, 0.998), 0.0).rgb; }
	float ring = exp(-abs(ur * 3.0 - 1.02) * 30.0); col += mix(tint.rgb, vec3(1.0), 0.45) * ring * 2.4 * (1.0 - al * 0.6); if (!hole) col += tint.rgb * exp(-max(0.0, ur * 3.0 - 1.0) * 2.2) * 0.22;
	ALBEDO = (bg * (1.0 - al) + col) * edge; ALPHA = edge;
}
