shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
#include "noise.gdshaderinc"
// The Null: a black hole that bends the picture behind it, with a burning disk and an eye inside
global uniform float world_time; global uniform float beat;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float open = 0.0; uniform vec2 gaze = vec2(0.0); uniform float power = 1.0; uniform float rage = 0.0; uniform float tilt = .3; uniform float fade = 1.0;
instance uniform float flash = 0.0; instance uniform float dissolve = 0.0;
const float R = .24;
varying flat float v_dim;      // calmer glow when it fills the view
void vertex(){ v_dim = mix(1.0, .3, smoothstep(.45, 1.5, length(MODEL_MATRIX[0].xyz) / max(1.0, distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz)))); MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
vec3 disk(float rr, float a){ float n = vnoise(vec3(cos(a) * 2.2, sin(a) * 2.2, rr * 15.0) + vec3(0, 0, -world_time * .5)); float m = vnoise(vec3(vec2(cos(a - rr * 7.0 + world_time * 1.4), sin(a - rr * 7.0 + world_time * 1.4)) * 5.0, rr * 30.0)); float b = smoothstep(.27, .36, rr) * smoothstep(1.0, .42, rr); vec3 c = mix(vec3(1.0, .95, 1.0), vec3(.55, .2, 1.0), smoothstep(.3, .6, rr)); c = mix(c, vec3(1.0, .05, .35), rage * smoothstep(.4, .7, rr)); return c * b * (.25 + n * m * 4.2); }
void fragment(){
	vec2 p = UV * 2.0 - 1.0; p.y = -p.y; float r = length(p); if (r > 1.0) discard; vec2 d = p / max(r, 1e-3); float lens = R * R / max(r, .02) * smoothstep(1.0, .45, r);
	vec2 off = vec2(d.x, -d.y) * lens * .55; vec3 bg = textureLod(screen, SCREEN_UV - off * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0), 0.0).rgb; vec3 c = min(bg, vec3(4.0));
	float hole = smoothstep(R + .006, R - .006, r); float ph = exp(-abs(r - R * 1.08) * 75.0) * 3.4 + exp(-abs(r - R * 1.3) * 26.0) * .5 * (.6 + .4 * vnoise(vec3(d * 4.0, world_time))); vec3 violet = mix(vec3(.75, .5, 1.0), vec3(1.0, .15, .4), rage * .7);
	c *= 1.0 - hole;
	// far half of the disk, lifted over the hole by the bent light
	float a2 = atan(p.y, p.x); float lift = (r - R) / (R * 1.1) * .5 + .32; c += disk(clamp(lift, 0.0, 1.0), a2) * smoothstep(-.05, .1, p.y) * step(R, r) * smoothstep(R * 2.3, R * 1.2, r) * .9 * power * v_dim;
	c += violet * ph * (1.0 - hole) * power * v_dim * (1.0 + beat * .5);
	if (open > .01){                                 // the eye
		vec2 e = p / (R * .9); float w = sqrt(max(0.0, 1.0 - e.x * e.x)); float lid = open * w * .78; float in_ = smoothstep(.0, .06, lid - abs(e.y)) * step(abs(e.x), 1.0); vec2 i = e - gaze * .3; float ir = length(i); float ia = atan(i.y, i.x);
		float fib = vnoise(vec3(cos(ia) * 7.0, sin(ia) * 7.0, ir * 4.0 - world_time * 1.2)); vec3 iris = mix(vec3(1.0), violet, smoothstep(.12, .5, ir)) * (.35 + fib * 2.4) * smoothstep(.64, .5, ir) * (1.0 + rage); iris *= .7 + .6 * smoothstep(.3, .8, sin(ir * 42.0 - world_time * 3.0) * .5 + .5);
		vec3 ball = vec3(.05, .02, .09) + violet * pow(vnoise(vec3(e * 6.0, 1.0)), 5.0) * 3.0; float slit = smoothstep(.0, .05, length(i / vec2(.13 + .1 * beat, .46)) - 1.0); vec3 ey = mix(ball, iris, step(ir, .64)) * slit + violet * (1.0 - smoothstep(.0, .06, abs(ir - .62))) * 2.0;
		c += (ey * in_ + mix(violet, vec3(1.0), .6) * (1.0 - smoothstep(.0, .1, abs(lid - abs(e.y)))) * step(abs(e.x), 1.0) * 2.6) * hole;
	}
	vec2 q = vec2(p.x, p.y / tilt); float rd = length(q); float front = smoothstep(.06, -.02, p.y) + step(R, r) * smoothstep(-.02, .06, p.y); vec3 dk = disk(rd, atan(q.y, q.x)) * (1.0 + .7 * -sign(p.x) * smoothstep(.0, .5, abs(p.x))); float near_eye = mix(1.0, .35, hole * open); c += dk * front * power * near_eye * v_dim;
	ALBEDO = mix(c, vec3(3.0), flash * .2 * (hole * .7 + .1)); ALPHA = smoothstep(1.0, .85, r) * fade;
}
