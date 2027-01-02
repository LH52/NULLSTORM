shader_type spatial;
// Giant holograms: broken glyphs, scan lines, eyes. custom: x random, y kind
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled, shadows_disabled;
#include "res://world/shaders/common.gdshaderinc"
varying flat vec4 cu; varying flat vec2 sz; varying float fd;
void vertex(){ cu = INSTANCE_CUSTOM; sz = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)); fd = exp(-length((MODEL_MATRIX * vec4(VERTEX, 1.)).xyz - CAMERA_POSITION_WORLD) / 600.); }
void fragment(){
	vec2 p = UV * 2. - 1.; float ar = sz.x / sz.y; vec2 q = vec2(p.x * ar, p.y); float tk = floor(w_flow * .7 + cu.x * 9.); float k = fract(cu.y); vec3 a = mix(accent_a.rgb, accent_b.rgb, step(.5, cu.x)), b = mix(accent_b.rgb, accent_a.rgb, step(.5, cu.x)); vec3 c = vec3(0.);
	float gl = step(.92, h11(floor(p.y * 14.) + floor(world_time * 11.))) * .12; q.x += gl; float fw = fwidth(q.y) + .004;
	if (k < .34){                     // the watching eye
		float r = length(q * vec2(.72, 1.)); vec2 look = vec2(sin(tk * 2.1), cos(tk * 1.3)) * .12; float lid = abs(q.y) - .62 * (1. - q.x * q.x * .45) * (1. - .95 * pow(max(0., sin(w_flow * .9 + cu.x * 20.)), 60.)); 
		c += a * smoothstep(fw * 2., 0., abs(lid)) * 1.6; float ins = step(lid, 0.); float ir = length(q - look); c += ins * (b * smoothstep(.42, .40, ir) * (.25 + .75 * step(.5, fract(atan(q.y - look.y, q.x - look.x) * 6. + w_flow))) * step(.17, ir) + vec3(1.) * smoothstep(.09, .07, ir));
	} else if (k < .67){              // columns of letters nobody can read
		vec2 g = vec2(q.x * 5., q.y * 5. + w_flow * .5); vec2 id = floor(g), f = fract(g); vec2 m = floor(f * vec2(4., 5.)); float on = step(.48, h21(m + id * 7. + floor(tk * step(.8, h21(id))))) * step(.0, m.x) * step(m.x, 2.) * step(m.y, 3.); c += mix(a, b, step(.75, h21(id))) * on * 1.1 * step(.3, h21(id + 3.));
	} else {                          // rings and bars which dance
		float r = length(q); float an = atan(q.y, q.x); float bars = h11(floor((an + PI) / TAU * 40.) + tk) * (.25 + .5 * beat); c += a * step(r, .55 + bars * .8) * step(.5, r) * step(.3, fract((an + PI) / TAU * 40.)) + b * smoothstep(.03, .0, abs(r - .42)) * 2.; c += b * smoothstep(.2, .0, r) * (.4 + beat);
	}
	float scan = .65 + .35 * sin(p.y * sz.y * 3.); float fr = smoothstep(1., .96, abs(p.x)) * smoothstep(1., .96, abs(p.y)); float brd = smoothstep(.97, .985, max(abs(p.x), abs(p.y)));
	ALBEDO = (c * scan * fr + a * brd * .8 + a * .025) * fd * (.28 + w_wake * .35) * (1. - w_dark); ALBEDO = clamp(ALBEDO, vec3(0.), vec3(14.)); }
