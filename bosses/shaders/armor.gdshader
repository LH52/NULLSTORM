shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "noise.gdshaderinc"
global uniform float beat;
global uniform float world_time;
uniform vec4 col_a : source_color = vec4(0.0, 0.9, 1.0, 1.0);
uniform vec4 col_b : source_color = vec4(1.0, 0.0, 0.6, 1.0);
uniform vec4 base : source_color = vec4(0.03, 0.03, 0.06, 1.0);
uniform float panel = 0.55;
uniform float glow = 1.0;
uniform float rock = 0.0;
instance uniform float flash = 0.0;
instance uniform float dissolve = 0.0;
instance uniform float charge = 0.0;
instance uniform float phase = 0.0;
varying vec3 op; varying vec3 on;
void vertex(){ op = VERTEX * (rock > 0.0 ? length(MODEL_MATRIX[0].xyz) : 1.0); on = NORMAL; }
void fragment(){
	vec3 an = abs(on); vec2 q = an.x > an.y && an.x > an.z ? op.zy : (an.y > an.z ? op.xz : op.xy);
	float far = smoothstep(40.0, 190.0, -VERTEX.z);
	// plates: two nested grids with random widths, and circuits in some of them
	vec2 g = q * panel; vec2 id = floor(g); float r = h21(id); vec2 s = r > .5 ? vec2(1.0, 2.0) : vec2(2.0, 1.0); vec2 g2 = fract(g) * s; vec2 id2 = id * 7.0 + floor(g2); float r2 = h21(id2 + 3.0); vec2 f2 = fract(g2);
	vec2 e2 = min(f2, 1.0 - f2) / s; float seam = 1.0 - smoothstep(0.02, 0.05, min(e2.x, e2.y));
	float circ = step(.8, r2) * (1.0 - smoothstep(.0, .05, abs(f2.y - .5))) * step(.15, f2.x) * step(f2.x, .85);
	circ += step(r2, .1) * (1.0 - smoothstep(.1, .14, length((f2 - .5) / s)));
	float pulse = .45 + .55 * sin(world_time * 3.0 - op.z * .6 + phase * 6.0 + r2 * 5.0);
	vec3 col = mix(col_a.rgb, col_b.rgb, smoothstep(.3, .7, COLOR.g));
	float crack = 0.0;
	if (rock > 0.0){ vec3 rp = op * .2 + phase * 13.0; float c = cracks(rp + .5 * vnoise(op * .5)); crack = (1.0 - smoothstep(.0, .05, c)) * rock; seam = 0.0; circ = 0.0; r2 = vnoise(op * .9) ; r = vnoise(op * 3.1); col = mix(col_a.rgb, col_b.rgb, smoothstep(.4, .6, vnoise(op * .07 + phase * 9.0))); }
	vec2 w = fwidth(UV); vec2 eu = min(UV, 1.0 - UV) / max(w, vec2(.0001)); float wm = max(w.x, w.y); float edge = (1.0 - smoothstep(.5, 2.2, min(eu.x, eu.y))) * COLOR.a * (1.0 - smoothstep(.04, .4, wm) * .88);
	vec2 iu = min(UV, 1.0 - UV); float inner = exp(-min(iu.x, iu.y) * 9.0) * COLOR.a;
	ALBEDO = base.rgb * (.45 + 1.1 * r2 * (1.0 - far) + .5 * COLOR.b) * (1.0 - .7 * seam);
	METALLIC = rock > 0.0 ? .1 : .65; ROUGHNESS = rock > 0.0 ? .85 : mix(.22, .5, r); SPECULAR = .6;
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
	vec3 em = col * (COLOR.r * (2.2 + 1.6 * beat) * (.7 + .3 * pulse) + edge * (.85 + .9 * beat) + inner * (.16 + .2 * beat) + circ * pulse * 1.6 * (1.0 - far) + fr * .75 + crack * (1.6 + pulse + beat));
	em += col * charge * (1.3 + COLOR.r * 5.0 + seam * 1.5 + crack * 5.0 + fr * 2.0);
	em *= glow; em = mix(em, vec3(3.5), clamp(flash, 0.0, 1.0) * (.25 + .5 * fr + COLOR.r * .3));
	if (dissolve > 0.0){ float n = fbm2(op * .8 + phase * 5.0); if (n < dissolve * 1.02) discard; em += mix(col_b.rgb, vec3(1.0), .3) * 7.0 * (1.0 - smoothstep(0.0, .07, n - dissolve)); }
	EMISSION = em;
}
