shader_type spatial;
// Energy skins: kind 0 hex shield, 1 frozen time (clock rings), 2 swallowed light (black ball with a burning rim)
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
global uniform float world_time;
instance uniform vec4 tint : source_color = vec4(0.3, 0.8, 1.0, 1.0);
instance uniform float power = 1.0;
instance uniform float hit = 0.0;
instance uniform int kind = 0;
instance uniform float fade = 0.0;
varying vec3 lp;
void vertex(){ lp = VERTEX; }
float hex(vec2 p){ p.x *= 1.1547; p.y += mod(floor(p.x), 2.0) * 0.5; p = abs(mod(p, 1.0) - 0.5); return abs(max(p.x * 1.5 + p.y, p.y * 2.0) - 1.0); }
void fragment(){
	float nv = abs(dot(normalize(NORMAL), normalize(VIEW))); float fr = pow(1.0 - nv, 2.5);
	vec3 n = normalize(lp); float a; vec3 c = tint.rgb;
	if (kind == 2){ ALBEDO = tint.rgb * pow(1.0 - nv, 5.0) * 5.0 * power; ALPHA = (FRONT_FACING ? 1.0 : 0.0) * (1.0 - fade); }
	else {
		vec2 uv = kind == 0 ? lp.xy * 3.2 : vec2(atan(n.z, n.x) * 3.8197, n.y * 6.0);
		if (kind == 0){
			float h = 1.0 - smoothstep(0.0, 0.14, hex(uv)); float scan = pow(0.5 + 0.5 * sin(lp.y * 3.0 - world_time * 4.0), 6.0);
			a = 0.10 + h * 0.55 + scan * 0.16 + fr * 0.3; c = mix(c, vec3(1.0), h * 0.25 + hit * 0.7); a += hit * 0.5;
		} else {
			float l = max(smoothstep(0.90, 0.97, abs(fract(uv.x) * 2.0 - 1.0)) * step(0.8, fract(uv.y * 0.5)), smoothstep(0.93, 0.98, abs(fract(uv.y) * 2.0 - 1.0)));
			float hand = smoothstep(0.03, 0.0, abs(fract(atan(n.z, n.x) / 6.2832 - world_time * 0.25) - 0.5) - 0.01); a = fr * 0.8 + l * 0.4 + hand * 0.3 + 0.05; c = mix(c, vec3(1.0), l * 0.4);
		}
		ALBEDO = c * (1.3 + hit * 2.0) * power; ALPHA = clamp(a * power, 0.0, 1.0) * (1.0 - fade);
	}
}
