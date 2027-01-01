shader_type spatial;
// The skin of all enemies: black glass facets, neon seams. Made for meshes of Kit: COLOR = glow, seam, tone, second color. UV/UV2 = distance to the facet edges in meters.
render_mode cull_back, specular_schlick_ggx;
global uniform float beat;
global uniform float world_time;
instance uniform vec4 tint : source_color = vec4(1.0, 0.2, 0.5, 1.0);
instance uniform vec4 tint2 : source_color = vec4(1.0, 1.0, 1.0, 1.0);
instance uniform float flash = 0.0;    // hit: white
instance uniform float charge = 0.0;   // about to attack: everything heats up
instance uniform float fade = 0.0;     // 0 solid, 1 gone
instance uniform float glitch = 0.0;   // slices slip sideways
varying vec3 lp;
float h1(float x){ return fract(sin(x * 91.17) * 47453.5); }
float h3(vec3 p){ return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void vertex(){
	lp = VERTEX;
	if (glitch > 0.0){
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float t = floor(world_time * 14.0); float s = floor(w.y * 3.5 + t * 1.7);
		float a = (h1(s + t * 3.1) - 0.5); a *= step(0.55, h1(s * 1.7 + t)) * glitch * 1.6;
		VERTEX += inverse(mat3(MODEL_MATRIX)) * (vec3(VIEW_MATRIX[0][0], VIEW_MATRIX[1][0], VIEW_MATRIX[2][0]) * a);
	}
}
void fragment(){
	if (fade > 0.0){
		float n = h3(floor(lp * 9.0)) * 0.75 + h3(floor(lp * 31.0)) * 0.25;
		if (n < fade) discard;
	}
	vec2 e = min(UV, UV2 - UV); float d = min(e.x, e.y); float w = fwidth(d);
	float lw = max(0.014, w * 1.1);
	float ln = (1.0 - smoothstep(lw * 0.5, lw, d)) * sqrt(0.014 / lw);
	float bleed = exp(-max(d, 0.0) * 16.0);
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float fr = pow(1.0 - nv, 3.0);
	vec3 t = mix(tint.rgb, tint2.rgb, COLOR.a);
	float g = COLOR.r; float run = 0.8 + 0.2 * sin(lp.z * 7.0 + lp.y * 5.0 - world_time * 6.0);
	vec3 hot = mix(t, vec3(1.0), 0.45 * g * g * nv);
	ALBEDO = mix(vec3(0.035, 0.032, 0.05), t * 0.16, 0.25) * COLOR.b * (1.0 - g);
	METALLIC = 0.55; ROUGHNESS = 0.32; SPECULAR = 0.6;
	float heat = charge * (0.75 + 0.25 * sin(world_time * 40.0));
	vec3 em = hot * g * (2.6 + beat * 0.9) * run;
	em += t * COLOR.g * (ln * 2.3 + bleed * 0.24) * (0.85 + beat * 0.5);
	em += t * (fr * 0.55 + 0.012) * (1.0 - g);
	em += mix(t, vec3(1.0), 0.55) * heat * (fr * 1.6 + 0.10 + COLOR.g * (ln * 3.0 + bleed * 0.6) + g * 2.5);
	em = mix(em, vec3(2.6), clamp(flash, 0.0, 1.0) * (0.35 + 0.65 * fr + 0.3 * g) * 0.85);
	if (fade > 0.0) em += t * 1.5 * fade;
	EMISSION = em;
}
