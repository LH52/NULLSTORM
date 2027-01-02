class_name WpnMat
## All weapon shaders. vm = true: drawn as a viewmodel (own field of view, squeezed in front of the world, so it never clips in walls).
const VM_FOV := 62.0
const COMMON := "
global uniform float world_time; global uniform float beat; global uniform float overdrive; global uniform vec4 accent_a : source_color; global uniform vec4 accent_b : source_color;
float h3(vec3 p){ p = fract(p * 0.3183099 + .1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float ns(vec3 x){ vec3 i = floor(x), f = fract(x); f = f*f*(3.0-2.0*f);
 return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z); }
float fbm(vec3 p){ return ns(p)*.5 + ns(p*2.1+3.1)*.3 + ns(p*4.3+7.7)*.2; }
vec3 black_body(float t){ return vec3(smoothstep(0.0,.45,t)*1.0, pow(smoothstep(.2,1.0,t),1.6)*.75, pow(smoothstep(.6,1.2,t),2.0)*.7) * (t*3.2); }
"
const VERT := "POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0); POSITION.xy *= %f / abs(PROJECTION_MATRIX[1][1]); POSITION.z = mix(POSITION.w, POSITION.z, 0.22);"
## dark glossy armor with painted-in reflections: always looks good, whatever the lights of the arena do
const HULL := "shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled;
#INC
uniform vec4 base : source_color = vec4(.05,.05,.08,1); uniform vec4 glow : source_color = vec4(0,1,1,1);
uniform float edge = 1.0; uniform float gloss = 1.0; uniform float heat = 0.0; uniform float charge = 0.0; uniform float assemble = 1.0; uniform float veins = 0.0; uniform float heat_from = 0.1; uniform float heat_to = 0.7; uniform float irid = 0.0; uniform float flash = 0.0;
varying vec3 op; varying vec3 wp;
void vertex(){ op = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; #VERT }
vec3 env(vec3 r, vec3 rv){
 float h = r.y; float az = atan(r.x, r.z);
 vec3 c = mix(vec3(.008,.005,.02), vec3(.05,.035,.12), smoothstep(-.3,1.0,h));
 c += accent_b.rgb * exp(-abs(h+.08)*7.0) * .5;
 c += accent_a.rgb * smoothstep(.55,.9,sin(az*5.0)) * smoothstep(-.02,.1,h) * smoothstep(.65,.3,h) * .55;
 vec2 b = abs(vec2(dot(rv, normalize(vec3(.8,.55,0))), dot(rv, normalize(vec3(-.5,.72,.15))) - .84));
 c += vec3(.95,.97,1.15) * smoothstep(.62,.5,b.x) * smoothstep(.12,.07,b.y) * 1.5;
 float s2 = dot(rv, normalize(vec3(.85,-.25,.35))); c += mix(glow.rgb, vec3(1.0), .25) * smoothstep(.86,.95,s2) * .8;
 float s3 = dot(rv, normalize(vec3(-.9,.05,-.1))); c += accent_b.rgb * smoothstep(.8,.95,s3) * .6;
 return c; }
void fragment(){
 vec3 n = normalize(NORMAL); vec3 vv = normalize(VIEW); float nv = clamp(dot(n,vv),0.0,1.0);
 vec3 rv = reflect(-vv, n); vec3 r = (INV_VIEW_MATRIX * vec4(rv,0.0)).xyz;
 float fr = mix(.14, 1.0, pow(1.0-nv,4.0)) * gloss;
 float key = clamp(dot(n, normalize(vec3(-.45,.8,.5))),0.0,1.0); float fill = clamp(dot(n, normalize(vec3(.8,-.3,.4))),0.0,1.0);
 vec3 col = base.rgb * (.10 + .62*key*key + .2*fill);
 vec3 an = abs(n); vec2 pq = vec2(op.z*13.0 + floor(op.y*24.0)*.37, op.y*24.0); vec2 pf = abs(fract(pq)-.5); float gr = max(smoothstep(.465,.49,pf.x), smoothstep(.45,.485,pf.y)*step(.45,h3(floor(vec3(pq,2.0))))); col *= 1.0 - .55*gr*(1.0-COLOR.r);
 vec3 tint = mix(vec3(1.0), base.rgb*3.0 + .25, .45);
 col += env(r, rv) * (fr*1.1 + .22*gloss) * tint;
 if (irid > 0.0) { vec3 ir = .5 + .5*cos(6.283*(nv*1.3 + op.z*1.5 + vec3(0.0,.33,.67))); col += ir * irid * (.12 + .8*pow(1.0-nv,2.0)); }
 float g = ns(op*90.0)*.5 + ns(op*230.0)*.5; col *= .86 + .28*g;
 float e = COLOR.r; col += e * edge * (glow.rgb*(.5 + .35*charge + .3*beat*beat + overdrive) + vec3(.1));
 if (veins > 0.0) { vec3 q = op*26.0; float l = abs(fract(q.z + step(.5,fract(q.y*.5))*.5)-.5); float vn = smoothstep(.46,.5,l) * step(.55, h3(floor(q*.5+.01))); col += glow.rgb * vn * veins * (.5 + 1.2*charge + .8*sin(world_time*3.0 - op.z*14.0)*.5+.4); }
 float ht = heat * smoothstep(heat_from, heat_to, -op.z + (ns(op*16.0)-.5)*.12); col += black_body(ht*1.05) * (.55 + .45*(1.0-nv*.5)) * 1.5;
 col += glow.rgb * flash * (.03+pow(1.0-nv,2.5)*1.1);
 if (assemble < 1.0) { float a = ns(op*34.0)*.45 + (op.z+.8)*.6; if (a > assemble*1.15) discard; col += (glow.rgb*3.0+1.0) * smoothstep(.16,.0,assemble*1.15 - a); }
 ALBEDO = col; }"
## solid neon: white core, colored rim, flowing energy
const GLOW := "shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled;
#INC
uniform vec4 glow : source_color = vec4(0,1,1,1); uniform vec4 glow2 : source_color = vec4(1,0,1,1); uniform float energy = 1.0; uniform float flow = 0.0; uniform float hot = 0.5; uniform float charge = 0.0; uniform float assemble = 1.0; uniform float heat = 0.0; uniform float flash = 0.0;
varying vec3 op;
void vertex(){ op = VERTEX; #VERT }
void fragment(){ float nv = clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0);
 float f = 1.0; if (flow > 0.0) f = mix(1.0, smoothstep(.25,.75,fbm(op*flow + vec3(0.0,0.0,world_time*2.5))), .75);
 vec3 c = mix(glow.rgb, glow2.rgb, flow > 0.0 ? fbm(op*flow*.6 - world_time*.7)*.9 : 0.0);
 c = mix(c, vec3(1.0,.35,.08), heat*heat*.8);
 vec3 col = mix(c, vec3(1.0), pow(nv,3.0)*hot*f); ALBEDO = col * energy * (.35 + f*1.5) * (1.0 + charge*.7 + flash*1.0 + overdrive*.6 + beat*beat*.25);
 if (assemble < .5) discard; }"
## see-through energy: bubbles, fields, glass
const FIELD := "shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
#INC
uniform vec4 glow : source_color = vec4(0,1,1,1); uniform vec4 glow2 : source_color = vec4(1,0,1,1); uniform float energy = 1.0; uniform float flow = 8.0; uniform float rim = 2.0; uniform float charge = 0.0; uniform float assemble = 1.0; uniform float fill = .08; uniform float heat = 0.0; uniform float flash = 0.0;
varying vec3 op;
void vertex(){ op = VERTEX; #VERT }
void fragment(){ float nv = abs(dot(normalize(NORMAL),normalize(VIEW))); float f = fbm(op*flow + vec3(world_time*.6,world_time*-.9,world_time*1.7));
 float a = pow(1.0-nv,rim) + fill; a *= .4 + 1.4*smoothstep(.3,.75,f); ALBEDO = mix(glow.rgb,glow2.rgb,f) * a * energy * (1.0+charge*.8+flash*1.0+overdrive*.5); ALPHA = assemble; }"
## a hole in the world: black, with a burning ring of light
const HOLE := "shader_type spatial; render_mode unshaded, shadows_disabled;
#INC
uniform vec4 glow : source_color = vec4(.6,.2,1,1); uniform float charge = 0.0; uniform float assemble = 1.0; uniform float heat = 0.0; uniform float flash = 0.0; varying vec3 op;
void vertex(){ op = VERTEX; #VERT }
void fragment(){ float nv = clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0); float r = 1.0-nv; float w = fbm(vec3(normalize(NORMAL).xy*3.0, world_time*1.5));
 ALBEDO = (mix(glow.rgb,vec3(1.0,.75,.5),smoothstep(.55,.85,r)) * smoothstep(.42,.75,r+w*.12) * 3.0 + vec3(1.0)*smoothstep(.78,.95,r)*2.0) * (1.0+charge+flash); }"
## flat swirling disc of hot matter (uv around/along from a lathe)
const DISK := "shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
#INC
uniform vec4 glow : source_color = vec4(.6,.2,1,1); uniform vec4 glow2 : source_color = vec4(1,.5,.1,1); uniform float energy = 1.5; uniform float spin = 1.0; uniform float charge = 0.0; uniform float assemble = 1.0; uniform float heat = 0.0; uniform float flash = 0.0;
void vertex(){ #VERT }
void fragment(){ float a = UV.x*6.2832; float r = UV.y; float t = world_time*spin; float w = fbm(vec3(cos(a+t+r*3.0)*3.0, sin(a+t+r*3.0)*3.0, r*7.0 - t*.4));
 float b = smoothstep(.3,.8,w) * smoothstep(0.0,.12,r)*smoothstep(1.0,.35,r); ALBEDO = mix(glow2.rgb*1.6,glow.rgb,r)*b*energy*(1.0+charge*2.0+flash) + vec3(1.0)*pow(max(0.0,1.0-r),6.0)*b*energy; ALPHA = assemble; }"
## cut glass with rainbow fire
const PRISM := "shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled;
#INC
uniform vec4 glow : source_color = vec4(1,.8,.3,1); uniform float charge = 0.0; uniform float heat = 0.0; uniform float assemble = 1.0; uniform float energy = 1.0; uniform float flash = 0.0; varying vec3 op;
void vertex(){ op = VERTEX; #VERT }
void fragment(){ vec3 n = normalize(NORMAL); vec3 v = normalize(VIEW); float nv = abs(dot(n,v)); vec3 r = refract(-v, n*sign(dot(n,v)), .66); vec3 w = (INV_VIEW_MATRIX*vec4(r,0.0)).xyz;
 vec3 ir = .5+.5*cos(6.283*(dot(w,vec3(1.3,.9,.7))*1.6 + nv*.8 + op.z*3.0 + vec3(0.0,.33,.67) + world_time*.15)); float sp = pow(max(0.0,sin(dot(w,vec3(9.0,7.0,5.0))+world_time)),8.0);
 vec3 c = mix(vec3(.03,.02,.06), ir, .18+.5*pow(1.0-nv,2.0)) + sp*.8*(ir+.3) + glow.rgb*COLOR.r*1.3; c += glow.rgb*(charge*1.8+heat*.9+flash)*(.3+pow(nv,2.0)); ALBEDO = c*energy; if (assemble < .5) discard; }"

static var _shaders := {}
static func shader(name: String, vm := true) -> Shader:
	var key := name + str(vm)
	if not _shaders.has(key): _shaders[key] = compile({"hull": HULL, "glow": GLOW, "field": FIELD, "hole": HOLE, "disk": DISK, "prism": PRISM}[name], vm)
	return _shaders[key]
static var flat := false                 ## for the pictures of the weapons: no viewmodel projection
static func compile(code: String, vm := true) -> Shader:        ## for the special shaders of single weapons too: #INC and #VERT
	var s := Shader.new(); s.code = code.replace("#INC", COMMON).replace("#VERT", (VERT % (1.0 / tan(deg_to_rad(VM_FOV / 2)))) if vm and not flat else ""); return s
static func make(name: String, params := {}, vm := true) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = shader(name, vm)
	for k in params: m.set_shader_parameter(k, params[k])
	return m
