shader_type spatial;
// One mite: a dart with beating wings. The buffer holds only place and speed, everything else happens here.
render_mode unshaded, cull_disabled, shadows_disabled, skip_vertex_transform;
global uniform float world_time;
global uniform float beat;
global uniform vec4 accent_a : source_color;
global uniform vec4 accent_b : source_color;
uniform float ahead = 0.0;       // seconds since the last physics step
varying vec3 col;
varying float core;
void vertex(){
	vec3 vel = MODEL_MATRIX[2].xyz; vec3 at = MODEL_MATRIX[3].xyz + vel * ahead; float sp = length(vel); vec3 f = vel / max(sp, 0.001);
	float ph = INSTANCE_CUSTOM.x; vec3 up = abs(f.y) < 0.98 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0); vec3 r = normalize(cross(f, up)); vec3 u = cross(r, f);
	float bank = sin(world_time * 3.0 + ph * 6.28) * 0.7; vec3 r2 = r * cos(bank) + u * sin(bank); u = cross(r2, f); r = r2;
	vec3 v = VERTEX; float wing = UV.x;
	float flap = sin(world_time * 62.0 + ph * 40.0) * 0.9; v.y += abs(v.x) * flap * wing;
	v.z *= 1.0 + clamp(sp * 0.06, 0.0, 2.2) * (1.0 - wing * 0.5);       // stretched by speed
	float s = INSTANCE_CUSTOM.y * 1.45 * (1.0 + beat * 0.15); v *= s;
	vec3 w = at + r * v.x + u * v.y - f * v.z;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0);
	float heat = INSTANCE_CUSTOM.z; float flow = 0.5 + 0.5 * sin(at.x * 0.13 + at.z * 0.11 + at.y * 0.2 - world_time * 1.7 + INSTANCE_CUSTOM.w * 2.0);
	vec3 op = vec3(1.02) - accent_a.rgb * 0.95; op /= max(op.r, max(op.g, op.b));      // the opposite of the room, so that the swarm stands out
	col = mix(mix(op, accent_b.rgb, flow * 0.45), vec3(1.0), heat); core = UV.y;
}
void fragment(){ ALBEDO = mix(col * 0.10 + vec3(0.01), mix(col, vec3(1.0), core * core * 0.35) * 3.4, core); }
