shader_type spatial;
// The skin of all enemies: dark forged plates with neon edges and energy in the cracks, the same look as the first Warden. Made for meshes of Kit.ink(): COLOR = paint (linear) and glow, UV/UV2 = distance to the facet edges in meters, UV2.x < 0 = metal.
// Black paint with glow is a lamp in the color of the enemy (Kit.neon). Half of the light is our own, so that nobody is ever a black shape.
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
float cloud(vec3 p){ vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y), mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z); }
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
	float sky = wn.y * 0.5 + 0.5; vec3 paint = COLOR.rgb * (1.0 + ln * 0.5); vec3 lamp = max(COLOR.r, max(COLOR.g, COLOR.b)) < 0.004 ? tint.rgb : COLOR.rgb;
	float g = COLOR.a; vec3 own = paint * (0.05 + 0.52 * key + 0.11 * sky);
	vec3 hv = normalize(normalize(vec3(-0.45, 0.75, 0.6)) + VIEW); own += metal * (paint * 0.5 + 0.12) * pow(max(dot(vn, hv), 0.0), 26.0) * 1.4;
	ALBEDO = paint * 0.55 * (1.0 - g); METALLIC = metal * 0.55; ROUGHNESS = mix(0.75, 0.34, metal); SPECULAR = 0.35;
	vec3 em = own * (1.0 - g) + lamp * g * (2.1 + beat * 0.5);
	float near = 1.0 - smoothstep(14.0, 34.0, -VERTEX.z); float crack = 0.0;
	if (near > 0.0 && metal < 0.5){ float q = abs(cloud(lp * 5.5 + 7.0) - 0.5) + 0.35 * abs(cloud(lp * 13.0) - 0.5); crack = (1.0 - smoothstep(0.012, 0.05, q)) * smoothstep(0.45, 0.62, cloud(lp * 2.3 + 3.0)) * near; }      // energy under the skin
	em += tint.rgb * (fr * 0.75 + ln * metal * (0.55 + 0.35 * beat) + crack * (0.9 + 0.5 * sin(world_time * 3.0 + lp.y * 4.0))) * (1.0 - g);
	em += (tint.rgb * 0.75 + 0.06) * (0.35 + 0.65 * (1.0 - nv)) * smoothstep(16.0, 60.0, -VERTEX.z) * 0.55 * (1.0 - g);      // far away the whole body glows a little, so that nobody gets lost in a dark sky
	float pulse = 0.5 + 0.5 * sin(world_time * 30.0);
	em = mix(em, warn.rgb * (0.55 + 0.45 * key), charge * (0.18 + 0.22 * pulse) * (1.0 - g)) + warn.rgb * charge * fr * 1.3;
	em = mix(em, vec3(2.2), clamp(flash, 0.0, 1.0) * clamp(0.13 + 0.75 * pow(1.0 - nv, 1.6) + ln * metal * 0.6, 0.0, 0.9));      // a hit runs along the edges, the body stays visible
	if (fade > 0.0) em += tint.rgb * 1.2 * fade;
	EMISSION = em;
}
