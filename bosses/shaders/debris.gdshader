shader_type spatial;
// thousands of small rocks in orbit, moved on the graphics card. INSTANCE_CUSTOM: radius, height, speed, size
global uniform float world_time; global uniform float beat;
uniform vec4 col_a : source_color = vec4(1.0, .75, .2, 1.0); uniform vec4 col_b : source_color = vec4(.6, .1, 1.0, 1.0);
uniform vec3 mid = vec3(0.0); uniform float spread = 1.0; uniform float tall = 1.0; uniform float clock = 0.0; uniform float amount = 1.0;
varying float hot; varying float mixc;
void vertex(){
	vec4 k = INSTANCE_CUSTOM; float id = float(INSTANCE_ID); float a = id * 2.399 + clock * k.z * .5; float r = k.x * spread;
	float t = clock * k.z + id; mat3 m = mat3(vec3(cos(t), 0, sin(t)), vec3(0, 1, 0), vec3(-sin(t), 0, cos(t))) * mat3(vec3(1, 0, 0), vec3(0, cos(t * .7), sin(t * .7)), vec3(0, -sin(t * .7), cos(t * .7)));
	float s = k.w * step(fract(id * .6180), amount); VERTEX = m * VERTEX * s + mid + vec3(cos(a) * r, k.y * tall + sin(clock * .6 + id) * 2.0, sin(a) * r); NORMAL = m * NORMAL;
	hot = step(.86, fract(id * .3717)); mixc = step(.5, fract(id * .7331));
}
void fragment(){ vec3 c = mix(col_a.rgb, col_b.rgb, mixc); float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5); ALBEDO = vec3(.09, .07, .1); ROUGHNESS = .9; EMISSION = c * (f * .8 + hot * (1.6 + 2.0 * beat)); }
