shader_type canvas_item;
render_mode blend_mix, unshaded;
uniform float amount = 0.0; uniform vec4 col : source_color = vec4(1.0, .25, .03, 1.0); uniform float white = 0.0; uniform float t = 0.0;
float h(vec2 p){ return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment(){ vec2 p = UV * 2.0 - 1.0; float e = smoothstep(.55, 1.5, length(p * vec2(.95, 1.05)) + (n(vec2(UV.x * 7.0, UV.y * 5.0 + t * 1.5)) - .5) * .35); COLOR = vec4(mix(col.rgb * 1.3, vec3(1.0), white), max(e * amount, white)); }
