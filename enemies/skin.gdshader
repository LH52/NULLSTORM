shader_type spatial;
// The skin of all enemies: solid painted bodies. Made for meshes of Kit.ink(): COLOR = paint (linear) and glow, UV/UV2 = distance to the facet edges in meters, UV2.x < 0 = metal.
// Half of the light is our own, so that a knight is blue steel in every world and never a black shape.
render_mode cull_back, specular_schlick_ggx;
global uniform float beat;
global uniform float world_time;
instance uniform vec4 tint : source_color = vec4(1.0, 0.2, 0.5, 1.0);   // rim light
instance uniform vec4 tint2 : source_color = vec4(1.0, 1.0, 1.0, 1.0);
instance uniform vec4 warn : source_color = vec4(1.0, 0.3, 0.1, 1.0);   // color of the coming attack
instance uniform float flash = 0.0;    // hit: white
instance uniform float charge = 0.0;   // about to attack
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
	vec2 sz = abs(UV2); vec2 e = min(UV, sz - UV); float d = min(e.x, e.y); float w = fwidth(d); float lw = max(0.022, w * 1.2);
	float ln = (1.0 - smoothstep(lw * 0.35, lw, d)) * sqrt(0.022 / lw); float metal = step(UV2.x, 0.0);
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float fr = pow(1.0 - nv, 3.0);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); vec3 vn = NORMAL;
	float key = clamp(dot(vn, normalize(vec3(-0.45, 0.75, 0.6))) * 0.5 + 0.5, 0.0, 1.0); key = key * key;      // a lamp over the left shoulder of the player
	float sky = wn.y * 0.5 + 0.5; vec3 paint = COLOR.rgb * (1.0 + ln * 0.7);
	float g = COLOR.a; vec3 own = paint * (0.05 + 0.52 * key + 0.11 * sky);
	vec3 hv = normalize(normalize(vec3(-0.45, 0.75, 0.6)) + VIEW); own += metal * (paint * 0.5 + 0.12) * pow(max(dot(vn, hv), 0.0), 26.0) * 1.4;
	ALBEDO = paint * 0.55 * (1.0 - g); METALLIC = metal * 0.55; ROUGHNESS = mix(0.75, 0.34, metal); SPECULAR = 0.35;
	vec3 em = own * (1.0 - g) + COLOR.rgb * g * (2.1 + beat * 0.5);
	em += tint.rgb * fr * 0.5 * (1.0 - g);
	float pulse = 0.5 + 0.5 * sin(world_time * 30.0);
	em = mix(em, warn.rgb * (0.55 + 0.45 * key), charge * (0.18 + 0.22 * pulse) * (1.0 - g)) + warn.rgb * charge * fr * 1.3;
	em = mix(em, vec3(2.2), clamp(flash, 0.0, 1.0) * (0.45 + 0.4 * fr));
	if (fade > 0.0) em += tint.rgb * 1.2 * fade;
	EMISSION = em;
}
