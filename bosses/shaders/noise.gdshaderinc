float h11(float p){ p = fract(p * .1031); p *= p + 33.33; p *= p + p; return fract(p); }
float h21(vec2 p){ vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float h31(vec3 p){ p = fract(p * .1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
vec3 h33(vec3 p){ p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
float vnoise(vec3 x){
	vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1,0,0)), f.x), mix(h31(i + vec3(0,1,0)), h31(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h31(i + vec3(0,0,1)), h31(i + vec3(1,0,1)), f.x), mix(h31(i + vec3(0,1,1)), h31(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 p){ float a = .5, r = 0.0; for (int i = 0; i < 4; i++){ r += a * vnoise(p); p = p * 2.03 + 7.1; a *= .5; } return r; }
float fbm2(vec3 p){ return vnoise(p) * .65 + vnoise(p * 2.1 + 3.7) * .35; }
// distance to the nearest cell border: 0 on a crack
float cracks(vec3 x){
	vec3 i = floor(x), f = fract(x); float a = 8.0, b = 8.0;
	for (int z = -1; z <= 1; z++) for (int y = -1; y <= 1; y++) for (int k = -1; k <= 1; k++){
		vec3 g = vec3(float(k), float(y), float(z)); vec3 r = g + h33(i + g) - f; float d = dot(r, r);
		if (d < a){ b = a; a = d; } else if (d < b) b = d; }
	return sqrt(b) - sqrt(a);
}
