shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// The word mark: cut by lightning, torn by glitches, pumping with the beat
uniform vec2 box = vec2(1160.0, 300.0);
uniform float strobe = 1.0;
uniform float burst = 0.0;
uniform float reveal = 1.0;
uniform float clock = 0.0;
global uniform float beat;
float h(float n) { return fract(sin(n * 91.7) * 43758.5); }
float cutline(float x) { return 0.60 - x * 0.2 + 0.05 * sin(x * 19.0) * step(0.0, 1.0) * 0.4; }
vec2 shift(vec2 uv) { float d = uv.y - cutline(uv.x); return uv + (d < 0.0 ? vec2(0.006, 0.008) : vec2(-0.006, -0.008)); }    // the halves slide apart
#define INK(q) (texture(TEXTURE, shift(q)).a * smoothstep(0.010, 0.016, abs((q).y - cutline((q).x))))
void fragment() {
	vec2 uv = UV; float tt = floor(clock * 15.0); float g = (step(0.93, h(tt)) * 0.7 + burst) * strobe; float row = floor(uv.y * 26.0);
	uv.x += g * (h(row + tt * 3.0) - 0.5) * 0.09 * step(0.45, h(row * 5.0 + tt)); float sp = 0.0016 + g * 0.012 + beat * 0.0014;
	float m = INK(uv), r = INK(uv + vec2(sp, 0.0)), b = INK(uv - vec2(sp, 0.0));
	float seen = smoothstep(0.0, 0.03, reveal * 1.1 - UV.x - 0.06 * h(row)); m *= seen; r *= seen; b *= seen;
	float y = (UV.y - 0.2) / 0.6; vec3 face = mix(vec3(1.0), vec3(0.45, 0.92, 1.0), smoothstep(0.1, 0.55, y)); face = mix(face, vec3(1.0, 0.25, 0.75), smoothstep(0.5, 0.95, y)); face *= 0.93 + 0.07 * sin(UV.y * box.y * 1.6);
	face += vec3(1.0) * exp(-pow((UV.x * 1.2 + UV.y * 0.3 - fract(clock * 0.16) * 3.0) * 16.0, 2.0)) * 0.9;
	vec3 c = face * m + vec3(1.0, 0.0, 0.35) * max(r - m, 0.0) + vec3(0.0, 0.85, 1.0) * max(b - m, 0.0); float a = max(m, max(r, b));
	float gl = 0.0; for (int i = 0; i < 20; i++) { float f = float(i); float an = f * 2.4; gl += texture(TEXTURE, UV + vec2(cos(an), sin(an)) * sqrt(f + 0.5) * 13.0 / box).a; }
	gl = gl / 20.0 * seen; c += mix(vec3(0.0, 0.7, 1.0), vec3(1.0, 0.05, 0.6), smoothstep(0.1, 0.9, UV.y)) * gl * (0.35 + beat * 0.35 + burst) * (1.0 - a);
	float cd = abs(UV.y - cutline(UV.x)); float band = smoothstep(0.02, 0.1, UV.x) * smoothstep(0.98, 0.9, UV.x); c += vec3(0.75, 0.95, 1.0) * smoothstep(0.007, 0.0, cd) * band * seen * (0.55 + 0.45 * beat);
	COLOR = vec4(c, a);
}
