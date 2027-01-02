shader_type spatial;
// The sign over an enemy that is about to attack. kind: 0 yellow fist = punch it back, 1 red ! = get away, 2 orange aim = it shoots, 3 violet star = it helps others. The ring closes, then it happens.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
instance uniform float kind = 0.0;
instance uniform float k = 0.0;         // 0 just begun .. 1 now
instance uniform float pop = 1.0;
void vertex(){
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; float l = distance(c, CAMERA_POSITION_WORLD); float s = clamp(l * 0.052, 0.55, 3.4) * pop;
	vec3 r = INV_VIEW_MATRIX[0].xyz; vec3 u = INV_VIEW_MATRIX[1].xyz; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(c + (r * VERTEX.x + u * VERTEX.y) * 2.0 * s, 1.0);
}
float box(vec2 p, vec2 b, float r){ vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void fragment(){
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0); float l = length(p); float a = fwidth(l) * 1.2; int m = int(kind + 0.5);
	vec3 col = m == 0 ? vec3(1.0, 0.82, 0.08) : m == 1 ? vec3(1.0, 0.07, 0.07) : m == 2 ? vec3(1.0, 0.42, 0.04) : vec3(0.72, 0.35, 1.0);
	float s = 9.0;
	if (m == 0){ for (int i = 0; i < 4; i++) s = min(s, box(p - vec2(-0.225 + 0.15 * float(i), 0.13), vec2(0.065, 0.15), 0.05)); s = min(s, box(p - vec2(-0.02, -0.11), vec2(0.27, 0.15), 0.08)); s = min(s, box(p - vec2(0.1, -0.02), vec2(0.2, 0.06), 0.05)); }
	else if (m == 1){ float y = p.y; s = max(abs(p.x) - (0.075 + 0.07 * clamp((y + 0.1) / 0.5, 0.0, 1.0)), max(-0.1 - y, y - 0.4)); s = min(s, length(p - vec2(0.0, -0.27)) - 0.1); }
	else if (m == 2){ s = abs(l - 0.24) - 0.045; s = min(s, max(min(abs(p.x), abs(p.y)) - 0.04, max(0.15 - l, l - 0.4))); s = min(s, l - 0.06); }
	else { vec2 q = abs(p); s = pow(pow(q.x, 0.55) + pow(q.y, 0.55), 1.0 / 0.55) - 0.42; }
	float sym = 1.0 - smoothstep(-a, a, s); float plate = 1.0 - smoothstep(-a, a, l - 0.56); float rim = 1.0 - smoothstep(-a, a, abs(l - 0.56) - 0.035);
	float rr = mix(0.96, 0.6, k); float ring = (1.0 - smoothstep(-a, a, abs(l - rr) - 0.03)); float blink = step(0.82, k);
	ALBEDO = mix(mix(vec3(0.02, 0.01, 0.04), col, max(rim, blink * 0.9)), mix(mix(col, vec3(1.0), 0.25), vec3(0.03), blink), sym); ALBEDO = mix(ALBEDO, col, ring * (1.0 - plate)); ALBEDO *= 1.25;
	ALPHA = max(plate * mix(0.78, 1.0, max(max(sym, rim), blink)), ring);
}
