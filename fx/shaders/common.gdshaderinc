// Shared by all pooled effects. One MultiMesh instance = one effect (or one burst of many particles); the vertex shader animates it from its birth time.
// MODEL_MATRIX columns 0..2 carry free parameters, column 3 the position. INSTANCE_CUSTOM = (birth, life, seed, kind)
global uniform float beat;
uniform float now;
uniform vec3 up_dir = vec3(0.0, 1.0, 0.0);
uniform sampler2D noise_a : repeat_enable, filter_linear_mipmap;   // soft fractal
uniform sampler2D noise_b : repeat_enable, filter_linear_mipmap;   // cells
vec3 lin(vec3 c) { return c * c * (c * 0.305306 + 0.682171) + c * 0.012523; }   // colors arrive as sRGB
float h1(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
vec3 h3(float p) { vec3 q = fract(vec3(p) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xxy + q.yzz) * q.zyx); }
vec3 on_sphere(float s) { vec3 r = h3(s); float z = r.x * 2.0 - 1.0; float a = r.y * 6.28318; float k = sqrt(max(0.0, 1.0 - z * z)); return vec3(k * cos(a), z, k * sin(a)); }
vec3 hue(vec3 c, float a) { const vec3 k = vec3(0.57735); float s = sin(a); float co = cos(a); return max(vec3(0.0), c * co + cross(k, c) * s + k * dot(k, c) * (1.0 - co)); }
float n2(vec2 p) { return texture(noise_a, p).r; }
float na(vec2 p) { return textureLod(noise_a, p, 0.0).r; }      // for angles: no blurred seam where the angle jumps
float n3(vec3 p) { float z = floor(p.z); float f = p.z - z; f = f * f * (3.0 - 2.0 * f); return mix(textureLod(noise_a, p.xy * 0.13 + z * vec2(0.37, 0.173), 0.0).r, textureLod(noise_a, p.xy * 0.13 + (z + 1.0) * vec2(0.37, 0.173), 0.0).r, f); }
// 0..1 heat to color: deep shifted shade, pure color, and only the very top gets near white
vec3 heat_ramp(vec3 c, float h) { vec3 deep = hue(c, -0.55) * 0.5; vec3 mid = c * 1.7; vec3 warm = (c + hue(c, 0.45) * 0.55 + 0.03) * 2.1; vec3 hot = mix(c, vec3(1.0), 0.55) * 3.6; return h < 0.4 ? mix(deep * 0.2, mid, h * 2.5) : (h < 0.75 ? mix(mid, warm, (h - 0.4) / 0.35) : mix(warm, hot, (h - 0.75) * 4.0)); }
vec3 gone() { return vec3(0.0, 0.0, 10.0); }   // all corners in one point behind the camera: nothing is drawn
