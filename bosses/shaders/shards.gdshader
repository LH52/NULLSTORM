shader_type canvas_item;
render_mode unshaded;
// a frozen picture that breaks and falls
uniform float go = 0.0; uniform float gray = 0.0;
vec2 h(vec2 p){ return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5); }
void fragment(){
	vec2 asp = vec2(1.7, 1.0) * 5.0; vec2 x = UV * asp; vec4 o = vec4(0.0); float hitb = 0.0;
	for (int k = 0; k < 2; k++){                 // each piece moves as a whole: guess the piece, undo its move, look again
		vec2 u = k == 0 ? x : x - vec2(0.0, go * go * 3.0);
		vec2 i = floor(u), f = fract(u); float a = 9.0, b = 9.0; vec2 id = vec2(0.0);
		for (int y = -1; y <= 1; y++) for (int q = -1; q <= 1; q++){ vec2 g = vec2(float(q), float(y)); vec2 c = g + h(i + g) - f; float d = dot(c, c); if (d < a){ b = a; a = d; id = i + g; } else if (d < b) b = d; }
		vec2 rnd = h(id + 7.0); float late = clamp(go * 1.7 - rnd.x * .7, 0.0, 1.0); vec2 mv = vec2((rnd.y - .5) * .12, .9) * late * late; vec2 uv = UV - mv * (k == 0 ? 0.0 : 1.0); float edge = 1.0 - smoothstep(.0, .06, sqrt(b) - sqrt(a));
		if (k == 1 || go <= .0){ vec4 t = texture(TEXTURE, clamp(uv, 0.0, 1.0)); float l = dot(t.rgb, vec3(.3, .6, .1)); t.rgb = mix(t.rgb, vec3(l) * vec3(.85, .8, 1.0), gray); t.rgb += vec3(.8, .6, 1.0) * edge * step(.001, go); o = vec4(t.rgb, go <= .0 ? 1.0 : 1.0 - smoothstep(.35, .95, late)); }
	}
	COLOR = o;
}
