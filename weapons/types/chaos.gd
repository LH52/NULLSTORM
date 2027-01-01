extends Weapon
## THE GLITCH: a slot machine with a barrel. The three reels show the next three shots. Alt: pay blood, spin for a triple.
enum {FISH, PIANO, METEOR, LASER, DICE, CLONE, GRAVITY, SUN, JACKPOT}
const NAMES := ["LIGHT FISH", "PIANO", "METEORS", "LASER DISCO", "GIANT DIE", "TRAITOR", "ZERO G", "TINY SUN", "JACKPOT"]
const COLS := [Color(.2, .8, 1), Color(1, .95, .8), Color(1, .4, .1), Color(1, .1, .7), Color(.95, .95, 1), Color(.4, 1, .5), Color(.6, .35, 1), Color(1, .8, .15), Color(1, .85, .1)]
const REEL := "shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled;
#INC
uniform float sym = 0.0; uniform float speed = 0.0; uniform float charge = 0.0; uniform float heat = 0.0; uniform float flash = 0.0; uniform float assemble = 1.0;
void vertex(){ #VERT }
float box(vec2 p, vec2 b){ vec2 d = abs(p)-b; return length(max(d,0.0))+min(max(d.x,d.y),0.0); }
float ln(vec2 p, vec2 a, vec2 b){ vec2 q=p-a,c=b-a; return length(q-c*clamp(dot(q,c)/dot(c,c),0.0,1.0)); }
float icon(int k, vec2 p){
 if (k==0) { float b = length(p*vec2(.75,1.35)+vec2(.08,0.0))-.3; vec2 q = p-vec2(.42,0.0); float tl = max(abs(q.y)-(q.x+.12)*.9, abs(q.x)-.16); return max(min(b,tl), .06-length(p-vec2(-.25,.06))); }
 if (k==1) { float b = box(p,vec2(.5,.36))-.03; vec2 q=p+vec2(0.0,.16); float w = abs(fract(q.x*4.0)-.5); return max(b, -max(box(q,vec2(.46,.16)), .07-abs(w-.5)*.5)) ; }
 if (k==2) { float h = length(p-vec2(-.2,-.2))-.24; float a = ln(p,vec2(-.1,-.05),vec2(.45,.5))-.05; float b = ln(p,vec2(-.25,.05),vec2(.1,.5))-.035; float c = ln(p,vec2(.05,-.2),vec2(.5,.15))-.035; return min(h,min(a,min(b,c))); }
 if (k==3) { float d = 1.0; for (int i=0;i<4;i++){ float a = float(i)*.785+.39; vec2 v = vec2(cos(a),sin(a)); d = min(d, abs(dot(p,v))-.03); } return max(min(d, length(p)-.14), length(p)-.55); }
 if (k==4) { float b = box(p,vec2(.4))-.08; float d = min(length(abs(p)-.25),length(p))-.085; return max(b,-d); }
 if (k==5) { float h = max(length(p-vec2(0.0,.08))-.36, -p.y-.45+.0); float b = box(p+vec2(0.0,.2),vec2(.36,.26)); float e = min(length(p-vec2(-.14,.1)),length(p-vec2(.14,.1)))-.09; float w = -p.y-.36+.07*sin(p.x*26.0); return max(max(min(h,b),w),-e); }
 if (k==6) { vec2 q = vec2(abs(p.x)-.24,p.y*sign(p.x)); float s = box(q+vec2(0.0,.12),vec2(.06,.28)); float a = max(abs(q.x)*1.1+(q.y-.5)*.9, .12-q.y); return min(s,a); }
 if (k==7) { float r = length(p); float a = atan(p.y,p.x); return min(r-.26, max(abs(fract(a*1.2732)-.5)*r*.7-.06, max(.34-r,r-.55))); }
 return min(ln(p,vec2(-.3,.42),vec2(.3,.42)),ln(p,vec2(.3,.42),vec2(-.08,-.48)))-.09; }
vec3 tint(int k){ vec3 c[9] = vec3[9](vec3(.2,.8,1.0),vec3(1.0,.95,.8),vec3(1.0,.4,.1),vec3(1.0,.1,.7),vec3(.9,.9,1.0),vec3(.4,1.0,.5),vec3(.6,.35,1.0),vec3(1.0,.8,.15),vec3(1.0,.75,.05)); return c[k]; }
float smp(vec2 uv, out int k){ float y = uv.y + sym; float row = floor(y); k = int(mod(row,9.0)); vec2 p = vec2(uv.x, fract(y))*2.0-1.0; return icon(k,p*1.1); }
void fragment(){ vec2 uv = UV; float gl = step(.93,h3(vec3(floor(uv.y*14.0),floor(world_time*14.0),1.0)))*.14; uv.x += gl; int k; int k2; float bl = .03+min(speed*.03,.3); float d = smp(uv,k); float r = smp(uv+vec2(.03+speed*.01,0.0),k2);
 vec3 c = vec3(.01,.015,.02); c += tint(k)*(smoothstep(bl,0.0,d)*1.5 + .25*exp(-max(d,0.0)*7.0)); c.r += smoothstep(bl,0.0,r)*.5; c *= .8+.25*sin(UV.y*120.0); float sh = sin(clamp(UV.y,0.0,1.0)*3.1416); c *= .25+.95*sh; c *= 1.0+flash*1.5+charge; ALBEDO = c; if (assemble<.4) discard; }"
var queue: Array = []
var reels: Array = []          ## {mat, pos, goal, from, t, dur}
var lever: Node3D
var chunks: Array = []
var barrel: Node3D
var gamble := -1.0
var result := 0
var lever_t := 9.0
var body_m: Array = []
func _init() -> void: damage = 20.0; rate = 1.05; heat_per_shot = .13; alt_time = 6.0; color2 = Color(1, .1, .6); cool_rate = .3
func build() -> void:
	reels.clear(); chunks.clear()
	while queue.size() < 3: queue.append(_roll())
	var hull := mat("hull", {"base": Color(.05, .07, .08), "veins": .8}); var red := mat("hull", {"base": Color(.45, .03, .12), "glow": color2, "gloss": 1.3}); var chrome := mat("hull", {"base": Color(.5, .52, .58), "gloss": 1.5, "edge": .5}); var gl := mat("glow", {"energy": 1.6}); var pk := mat("glow", {"glow": color2, "energy": 1.6}); var bl := mat("glow", {"glow": Color(.2, .35, 1), "energy": 1.6}); var ye := mat("glow", {"glow": Color(1, .8, .1), "energy": 1.7})
	# the machine: its face looks at the player
	var box := pivot(Vector3(-.075, .105, -.17), Vector3(14, -14, 0)); box.scale = Vector3.ONE * .92; part(WpnKit.plate([-.045, -.07, -.045, .065, -.01, .085, .05, .085, .09, .05, .09, -.07], .25, .014), hull, box)
	part(WpnKit.plate([-.055, .052, -.04, .1, .03, .105, .05, .082, .0, .07], .2, .01), red, box); part(WpnKit.plate([-.06, .05, -.05, .056, -.045, .05, -.05, .044], .235, .002), ye, box); part(WpnKit.plate([-.06, -.05, -.05, -.044, -.045, -.05, -.05, -.056], .235, .002), ye, box)
	for i in 3:
		var m := ShaderMaterial.new(); m.shader = _shader(); mats.append(m); var k := WpnKit.new(); const N := 8
		for j in N: var a0 := lerpf(-.95, .95, j / float(N)); var a1 := lerpf(-.95, .95, (j + 1) / float(N)); k.quad(Vector3(-.033, sin(a0) * .046, cos(a0) * .03), Vector3(.033, sin(a0) * .046, cos(a0) * .03), Vector3(.033, sin(a1) * .046, cos(a1) * .03), Vector3(-.033, sin(a1) * .046, cos(a1) * .03), 0.0, Vector2(0, j / float(N)), Vector2(1, j / float(N)), Vector2(1, (j + 1) / float(N)), Vector2(0, (j + 1) / float(N)))
		part(k.mesh(), m, box, Vector3(-.076 + .076 * i, 0, .031)); reels.append({"mat": m, "pos": float(queue[i]), "from": float(queue[i]), "goal": float(queue[i]), "t": 1.0, "dur": 1.0})
		part(WpnKit.plate([-.062, -.046, -.05, -.046, -.05, .046, -.062, .046], .006, .002), chrome, box, Vector3(-.114 + .076 * i, 0, 0))
	part(WpnKit.plate([-.062, -.046, -.05, -.046, -.05, .046, -.062, .046], .006, .002), chrome, box, Vector3(.114, 0, 0)); part(WpnKit.gem(.008, .02, .004, 3), pk, box, Vector3(-.076, .062, .055), Vector3(90, 0, 0))
	for i in 7: part(WpnKit.ball(.0055, 8), [ye, pk, gl][i % 3], box, Vector3(-.09 + .03 * i, .088, .035))
	lever = pivot(Vector3(.135, .0, .0), Vector3.ZERO, box); part(WpnKit.tube([Vector3(0, 0, 0), Vector3(.018, .05, .01), Vector3(.018, .1, .015)], .0055, 8), chrome, lever); part(WpnKit.ball(.018, 16), pk, lever, Vector3(.018, .112, .015)); part(WpnKit.lathe([-.01, 0, -.01, .02, .01, .02, .01, 0], 14), chrome, lever, Vector3.ZERO, Vector3(0, 90, 0))
	part(WpnKit.plate([-.04, -.01, .06, -.01, .05, -.06, .02, -.06, -.0, -.17, -.06, -.17, -.05, -.07], .05, .012), hull)
	# the barrel: broken pieces that never quite agree where they are
	barrel = pivot(Vector3(-.09, .165, -.27)); var rng := RandomNumberGenerator.new(); rng.seed = 11
	for i in 15 if not evolved else 24:
		var z := -.02 * i * (.9 if not evolved else .75); var a := i * 2.4; var r := .043 + .012 * rng.randf(); var s := rng.randf_range(.022, .045); var n := pivot(Vector3(cos(a) * r, sin(a) * r, z), Vector3(0, 0, rad_to_deg(a)), barrel); var mm: Material = [hull, hull, chrome, red][i % 4]
		part(WpnKit.plate([-s, -s * .45, -s, s * .45, s, s * .45, s, -s * .45], s * 1.1, .004), mm, n); if i % 3 == 0: part(WpnKit.plate([-s * .8, -.002, -s * .8, .002, s * .8, .002, s * .8, -.002], s * 1.13, .0005), [gl, pk, bl][(i / 3) % 3], n)
		chunks.append({"n": n, "p": n.position, "o": Vector3.ZERO, "t": rng.randf()})
	part(WpnKit.lathe([-.05, .0, -.02, .018, .3, .012, .33, .0], 4, false), gl, barrel); part(WpnKit.arc(.06, .07, .02, 0, 1, 4, .004), chrome, barrel, Vector3(0, 0, -.3)); part(WpnKit.arc(.056, .06, .01, 0, 1, 4, .001), pk, barrel, Vector3(0, 0, -.31))
	tip = pivot(Vector3(-.09, .165, -.63))
static var _s: Shader
static func _shader() -> Shader:
	if _s == null: _s = WpnMat.compile(REEL)
	return _s
func animate(delta: float) -> void:
	lever_t += delta; lever.rotation_degrees.x = 75.0 * sin(clampf(lever_t / .45, 0, 1) * PI)
	for i in 3:
		var r: Dictionary = reels[i]; var old: float = r.pos
		if r.t < 1.0: r.t = minf(1.0, r.t + delta / r.dur); r.pos = lerpf(r.from, r.goal, 1.0 - pow(1.0 - r.t, 3.0)) + sin(r.t * PI * 3.0) * .12 * (1.0 - r.t) * r.t * 4.0
		r.mat.set_shader_parameter("sym", fposmod(r.pos, 9.0)); r.mat.set_shader_parameter("speed", minf(12.0, absf(r.pos - old) / maxf(delta, .001) * .3))
	for c in chunks:
		c.t -= delta * (1.0 + 4.0 * flash + 5.0 * float(gamble >= 0.0))
		if c.t < 0.0: c.t = randf_range(.1, 1.2); c.o = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-.6, .6)) * (.016 if randf() < .4 else .003)
		c.n.position = (c.p + c.o) * Vector3(1.0 + flash * .6, 1.0 + flash * .6, 1.0) + Vector3(0, 0, .03 * flash)
	barrel.rotation.z = floorf(t * (2.0 + 20.0 * flash)) * .2618
func _spin(i: int, to: int, extra: int, dur: float) -> void:
	var r: Dictionary = reels[i]; r.from = fposmod(r.pos, 9.0); r.goal = float(to) + 9.0 * extra; r.t = 0.0; r.dur = dur
func _roll() -> int: return JACKPOT if randf() < .03 + .01 * (player.stats.v("luck") if player else 0.0) else randi() % 8
func tick(delta: float, fire: bool, _fn: bool, _a: bool, alt_now: bool) -> void:
	if gamble >= 0.0:
		gamble += delta; charge = gamble / .95
		if fmod(gamble, .08) < delta: sfx("chaos_reel", null, .8 + gamble)
		if gamble > .95: gamble = -1.0; charge = 0.0; _pay()
		return
	if alt_now and alt_cool <= 0.0 and player.hp > 18.0: _gamble(); return
	if fire and ready_to_fire():
		var k: int = queue.pop_front(); queue.append(_roll()); fired(false, 1.2); jolt(.06, 7.0, randf_range(-8, 8)); _do(k, 1.0); FX.glitch(.15, .1)
		if evolved: var k2: int = queue.pop_front(); queue.append(_roll()); _do(k2, 1.0)
		for i in 3: _spin(i, queue[i], 1, .22 + .1 * i)
func background(_d: float) -> void: if gamble >= 0.0: gamble = -1.0; charge = 0.0
func unequipped() -> void: gamble = -1.0; charge = 0.0
func _gamble() -> void:
	fired(true, .5, "chaos_alt"); player.hp -= 12.0; lever_t = 0.0; gamble = 0.0; FX.flash(Color(1, 0, .15), .2, .2); var x := randf(); var lucky: float = .12 + .03 * player.stats.v("luck")
	result = JACKPOT if x < lucky else -1 if x > .92 else randi() % 8
	for i in 3: _spin(i, result if result >= 0 else [PIANO, DICE, FISH][i], 3 + i, .5 + .2 * i)
func _pay() -> void:
	FX.shake(.6); player.recoil(1.5); jolt(.09, 12.0)
	if result < 0: Events.style_event.emit("HOUSE WINS", 0.0); FX.glitch(.9, .5); sfx("chaos_bust"); _later(.15, func(): _boom(player.center() + player.aim_dir() * 3.0, 6.0, 1.5)); player.hp = minf(player.hp + 6.0, player.stats.v("max_hp"))
	elif result == JACKPOT: Events.announce.emit("JACKPOT", "EVERYTHING AT ONCE", COLS[8]); _do(JACKPOT, 1.5); player.heal(20.0)
	else:
		Style.add(40.0, "TRIPLE " + NAMES[result]); sfx("chaos_win"); var k := result
		for i in 3: _later(i * .18, func(): _do(k, 1.25))
	for i in 3: queue[i] = _roll(); _later(1.0, func(): if gamble < 0.0: _spin(i, queue[i], 1, .3 + .1 * i))
func _later(s: float, f: Callable) -> void:
	await get_tree().create_timer(s, false).timeout
	if is_inside_tree() and is_instance_valid(player) and not player.dead: f.call()

# ---- what can come out ----
func spot() -> Vector3:
	var c := in_cone(12.0, 80.0)
	if c: return c[0].center()
	return aim(70.0, .5).point
func _boom(p: Vector3, r: float, m: float, knock := 14.0) -> int:
	r *= area(); FX.explosion(p, color, r); FX.ring(p, color2, r * 1.4, .4, Game.up); FX.shake(.15 + r * .05, p); return Combat.blast(p, r, make_hit(power() * m, p, Vector3.UP, knock, .5), .4)
func _wm(kind: String, c: Color, extra := {}) -> ShaderMaterial: var d := {"glow": c}; d.merge(extra); return WpnMat.make(kind, d, false)
func _do(k: int, m: float) -> void:
	match k:
		FISH: _fish(m)
		PIANO: _piano(spot(), m)
		METEOR: _meteors(spot(), m)
		LASER: _lasers(m)
		DICE: _dice(m)
		CLONE: _clone(m)
		GRAVITY: _gravity(spot(), m)
		SUN: _sun(spot(), m)
		JACKPOT:
			sfx("chaos_jackpot"); FX.flash(COLS[8], .5, .4); FX.glitch(.7, .6); Game.hitstop(.12)
			for i in 8: _later(.05 + i * .13, func(): _do(i, m))
func _fish(m: float) -> void:
	for i in 7 + 2 * (shots() - 1):
		var d := spread_dir(14.0); var o := prop(player.aim_from() + d * 1.2, 4.0); var c := Color.from_hsv(randf_range(.45, .62), .8, 1.0); var b := _wm("glow", c, {"glow2": color2, "flow": 2.0, "energy": 1.6})
		o.mesh(WpnKit.lathe([-.5, 0, -.3, .1, .05, .2, .35, .13, .5, 0], 8), b, Vector3.ZERO, Vector3.ZERO, Vector3(.55, 1, 1)); var tl := Node3D.new(); tl.position.z = .42; o.add_child(tl); o.mesh(WpnKit.plate([.05, 0, -.35, .28, -.22, 0, -.35, -.28], .03, .005), _wm("field", c, {"rim": .5, "fill": .5, "energy": 1.5}), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, tl); o.mesh(WpnKit.plate([.1, .15, -.15, .38, -.25, .1], .02, .004), b)
		o.vel = d * randf_range(14, 24); var ph := randf() * TAU
		o.ticker = func(s: WpnProp, dt: float):
			if not is_instance_valid(player): s.end(); return
			var e = Combat.nearest_enemy(s.global_position, 60.0); var v: Vector3 = s.vel; var sp := minf(36.0, v.length() + 20.0 * dt); if e: v = v.normalized().slerp((e.center() - s.global_position).normalized(), minf(1, dt * (2.0 + s.age * 5.0)))
			v = (v.normalized() + v.cross(Game.up).normalized() * sin(s.age * 9.0 + ph) * 2.2 * dt).normalized() * sp; s.vel = v; var a := s.global_position; var w := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + v * dt, 1))
			if w: s.vel = v.bounce(w.normal); return
			s.global_position = a + v * dt; s.look_at(a + v * 2.0, Game.up if absf(v.normalized().dot(Game.up)) < .98 else Vector3.RIGHT); tl.rotation.y = sin(s.age * 22.0 + ph) * .7
			var l := on_line(a, s.global_position, .5)
			if l: Combat.damage(l[0], make_hit(power() * .62 * m, a, v.normalized(), 3.0, .3)); FX.hit_spark(a, -v.normalized(), null); FX.sphere(a, c, 1.2, .2); sfx("chaos_fish", a, randf_range(.9, 1.4)); s.end()
			elif Swarm.count() > 0 and Swarm.blast(a, 1.2, make_hit(power(), a)) > 0: s.end()
func _piano(p: Vector3, m: float) -> void:
	p += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (m - 1.0) * 3.0; var g := Combat.ground(p + Game.up * .5); var floor_p: Vector3 = g.position if g else p; var o := prop(floor_p + Game.up * 24.0, 3.0); var blk := _wm("hull", color2, {"base": Color(.03, .02, .04), "edge": 1.5, "irid": .4}); var wht := _wm("glow", Color(1, .97, .9), {"energy": .9, "hot": .1}); o.scale = Vector3.ONE * 1.5
	o.mesh(WpnKit.plate([-1.2, -.9, 1.0, -.9, 1.4, -.3, 1.0, .5, .2, .9, -1.2, .9], .5, .06), blk, Vector3.ZERO, Vector3(0, 0, 90)); o.mesh(WpnKit.plate([-1.1, -.8, .9, -.8, 1.3, -.3, .9, .5, .1, .85, -1.1, .85], .05, .01), blk, Vector3(0, .85, -.1), Vector3(28, 0, 90))
	for i in 14: o.mesh(WpnKit.plate([0, -.055, .45, -.055, .45, .055, 0, .055], .1, .01), wht if i % 3 else blk, Vector3(-.82 + .125 * i, .06, 1.6), Vector3(0, 0, 90))
	for c in [Vector3(-.7, -.7, .9), Vector3(.7, -.7, .9), Vector3(0, -.7, -.9)]: o.mesh(WpnKit.lathe([-.5, .04, .5, .1], 8), blk, c, Vector3(90, 0, 0))
	o.vel = -Game.up * 30.0; FX.telegraph_circle(floor_p, 4.0 * area(), .5, COLS[1]); sfx("chaos_fall", floor_p)
	o.ticker = func(s: WpnProp, dt: float): s.vel -= Game.up * 40.0 * dt; s.global_position += s.vel * dt; s.rotate_object_local(Vector3(.3, .2, 1).normalized(), dt * .9); if (s.global_position - floor_p).dot(Game.up) < 1.0: s.end()
	o.ended = func(s: WpnProp):
		if not is_instance_valid(player): return
		_boom(floor_p + Game.up, 5.5, 3.9 * m, 20.0); sfx("chaos_piano", floor_p, randf_range(.85, 1.1)); Game.hitstop(.05)
		for i in 12: var q := projectile((Vector3(randfn(0, 1), randf() * 1.2 * Game.up.y, randfn(0, 1))).normalized(), 26.0, power() * .3); q.pos = floor_p + Game.up * 1.2; q.off = Vector3.ZERO; q.look = "shard"; q.size = .7; q.color = COLS[1]; q.drop = 30.0; q.bounce = 2; q.proc = .2; q.life = 1.6; Shots.fire(q)
func _meteors(p: Vector3, m: float) -> void:
	for i in 4 + shots() - 1:
		var to := p + (Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)) if i else Vector3.ZERO); var from := to + Game.up * 34.0 + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))
		_later(.14 * i, func():
			var o := prop(from, .42); o.vel = (to - from) / .42; o.mesh(WpnKit.gem(.9, 1.1, 1.0, 7), _wm("hull", COLS[2], {"base": Color(.12, .05, .03), "edge": 3.0})); o.mesh(WpnKit.lathe([-7.0, 0, -1.5, .9, .3, 1.25, 1.3, .0], 14), _wm("field", COLS[2], {"glow2": COLS[7], "flow": 1.5, "energy": 1.6, "rim": .8})); o.look_at(from + o.vel * 2.0, Vector3.RIGHT)
			o.ticker = func(s: WpnProp, dt: float): s.global_position += s.vel * dt
			o.ended = func(_s): if is_instance_valid(player): _boom(to, 4.0, 1.35 * m, 10.0); sfx("chaos_meteor", to, randf_range(.8, 1.2)))
func _lasers(m: float) -> void:
	var o := prop(player.aim_from(), 1.7); var bs := []; o.data.t = 0.0
	for i in 6: var b := WpnBeam.new(); o.add_child(b); bs.append(b)
	o.ticker = func(s: WpnProp, dt: float):
		if not is_instance_valid(player): s.end(); return
		var cam := player.camera.global_basis; var f := player.aim_from(); var st := player.aim_from() - cam.y * .5 + cam.x * .3; s.data.t -= dt; var hit: bool = s.data.t <= 0.0; if hit: s.data.t = .1; sfx("chaos_laser", null, .8 + fmod(s.age * 3.0, 1.0))
		for i in 6:
			var a := s.age * 5.0 + TAU * i / 5.0; var sw := .0 if i == 5 else .2 * (1.0 + sin(s.age * 4.0)) * .6; var d := (-cam.z + (cam.x * cos(a) + cam.y * sin(a)) * sw).normalized(); var e := wall(f, d, 120.0); bs[i].line(st, e, Color.from_hsv(fmod(i / 6.0 + s.age, 1.0), .9, 1.0), .5 * area(), null, 0.0, minf(1.0, (s.life - s.age) * 6.0))
			if hit:
				for q in on_line(f, e, .35 * area()): Combat.damage(q, make_hit(power() * .24 * m, q.center(), d, 1.0, .1))
				mites_on_line(f, e, .5, make_hit(power() * .6, f, d))
func _dice(m: float) -> void:
	var d := player.aim_dir(); var o := prop(player.aim_from() + d * 2.0, 1.5); o.vel = d * 28.0 + Game.up * 6.0; var wh := _wm("hull", color2, {"base": Color(.6, .6, .66), "edge": 1.6}); var pip := _wm("glow", color2, {"energy": 1.6}); o.mesh(WpnKit.plate([-.9, -.9, -.9, .9, .9, .9, .9, -.9], 1.8, .16), wh); var ax := Vector3(1, .4, .3).normalized()
	var face := [[Vector3.UP, 1], [Vector3.DOWN, 6], [Vector3.RIGHT, 2], [Vector3.LEFT, 5], [Vector3.BACK, 3], [Vector3.FORWARD, 4]]; var roll := randi() % 6
	for f in face:
		var n: Vector3 = f[0]; var u := n.cross(Vector3.UP if absf(n.y) < .5 else Vector3.RIGHT); var w := n.cross(u); var c: int = f[1]
		for q in ([Vector2.ZERO] if c % 2 else []) + ([Vector2(-1, -1), Vector2(1, 1)] if c > 1 else []) + ([Vector2(-1, 1), Vector2(1, -1)] if c > 3 else []) + ([Vector2(-1, 0), Vector2(1, 0)] if c == 6 else []): o.mesh(WpnKit.ball(.17, 10), pip, n * .88 + u * q.x * .48 + w * q.y * .48)
	o.data.hold = 0.0
	o.ticker = func(s: WpnProp, dt: float):
		if s.data.hold > 0.0:          # shows the face it landed on, then pays out
			s.data.hold += dt; var n: Vector3 = face[roll][0]; var now := s.global_basis * n; var cam: Vector3 = (player.aim_from() - s.global_position).normalized() if is_instance_valid(player) else Vector3.UP; var x := now.cross(cam); if x.length() > .01: s.global_rotate(x.normalized(), now.angle_to(cam) * minf(1, dt * 16))
			s.scale = Vector3.ONE * (1.0 + s.data.hold * 1.2); if s.data.hold > .38: s.end()
			return
		s.vel -= Game.up * 30.0 * dt; var a := s.global_position; var b := a + s.vel * dt; var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b + s.vel.normalized() * .9, 1)) if s.vel.length() > .1 else {}; s.rotate(ax, dt * s.vel.length() * .5)
		if r: s.vel = s.vel.bounce(r.normal) * .55; b = a; sfx("chaos_dice", a, randf_range(.9, 1.1)); FX.impact(r.position, r.normal)
		s.global_position = b
		if s.age > .9 or on_line(a, b, 1.1): s.data.hold = .01; s.life = 9.0
	o.ended = func(s: WpnProp):
		if not is_instance_valid(player): return
		var c: int = face[roll][1]; _boom(s.global_position, 3.0 + c * .8, (.6 + c * .95) * m, 8.0 + c * 3.0); sfx("chaos_roll", s.global_position, .7 + c * .1); Style.add(c * 4.0, "ROLLED A %d" % c); if c == 6: Game.hitstop(.1); rocket_jump(s.global_position, 9.0, 16.0)
func _clone(m: float) -> void:
	var c := in_cone(30.0, 80.0); var e = c[0] if c else Combat.nearest_enemy(player.center(), 80.0); var holo := _wm("field", COLS[5], {"glow2": Color(.2, .6, 1), "flow": 3.0, "rim": .8, "fill": .25, "energy": 1.4}); var o := prop(e.center() if e else player.aim_from() + player.aim_dir() * 6.0, 6.0 * player.stats.v("duration")); var got := 0
	if e and is_instance_valid(e.model):          # a ghost copy of its body (only meshes, no scripts)
		var inv: Transform3D = Transform3D(Basis(), e.center()).affine_inverse()
		for x in e.model.find_children("*", "MeshInstance3D", true, false):
			if got >= 24 or x.mesh == null or not x.is_visible_in_tree(): continue
			got += 1; var q := o.mesh(x.mesh, holo); q.transform = inv * x.global_transform
	if got == 0: o.mesh(WpnKit.gem(.8, 1.2, 1.0, 6), holo)
	o.data = {"t": 0.0}; FX.sphere(o.global_position, COLS[5], 3.0, .4); sfx("chaos_clone", o.global_position)
	o.ticker = func(s: WpnProp, dt: float):
		if not is_instance_valid(player): s.end(); return
		s.data.t -= dt; var q = Combat.nearest_enemy(s.global_position, 90.0); if q == null: return
		var v: Vector3 = q.center() - s.global_position; var l := v.length(); var side := v.cross(Game.up).normalized(); s.vel = s.vel.lerp(v.normalized() * (26.0 if l > 4.0 + q.radius else -3.0) + side * 9.0 * sin(s.age * 3.0), minf(1, dt * 6)); s.global_position += s.vel * dt; var fl := v - Game.up * v.dot(Game.up); if fl.length() > .2: s.look_at(s.global_position + fl, Game.up)
		if s.data.t <= 0.0 and l < 12.0 + q.radius: s.data.t = .3; FX.lightning(s.global_position, q.center(), COLS[5], .2); sfx("chaos_zap", s.global_position, randf_range(.9, 1.2)); Combat.damage(q, make_hit(power() * .3 * m, q.center(), v.normalized(), 6.0, .3))
	o.ended = func(s: WpnProp): if is_instance_valid(player): _boom(s.global_position, 4.0, 1.0 * m)
func _gravity(p: Vector3, m: float) -> void:
	var r := 8.0 * area(); FX.sphere(p, COLS[6], r, .8); FX.ring(p, COLS[6], r, .8, Game.up); FX.beam(muzzle.global_position, p, COLS[6], .3, .25); sfx("chaos_gravity", p); var l := near(p, r)
	for e in l:
		Combat.damage(e, make_hit(power() * .7 * m, e.center(), Game.up, 0.0, .3))
		if alive(e) and not e.is_boss: e.push += Game.up * 46.0 * (1.0 - e.knock_resist * .6)
	if player.center().distance_to(p) < r: player.impulse(Game.up * 20.0)
	_later(.75, func():
		FX.ring(p, color2, r * 1.3, .4, Game.up); sfx("chaos_slam", p); FX.shake(.4, p)
		for e in l: if alive(e):
			if not e.is_boss: e.push -= Game.up * 70.0
			FX.telegraph_line(e.center(), e.center() - Game.up * 6.0, .4, .15, COLS[6]); Combat.damage(e, make_hit(power() * 2.6 * m, e.center(), -Game.up, 0.0, .5))
		Swarm.blast(p, r, make_hit(power() * 2.0, p)))
func _sun(p: Vector3, m: float) -> void:
	var o := prop(p + Game.up * 2.5, 3.6 * player.stats.v("duration")); o.mesh(WpnKit.ball(.8, 24), _wm("glow", Color(1, .4, .05), {"glow2": COLS[7], "flow": 2.0, "energy": 2.2})); o.mesh(WpnKit.ball(1.4, 20), _wm("field", COLS[7], {"glow2": Color(1, .3, .05), "flow": 1.5})); var l := OmniLight3D.new(); l.light_color = COLS[7]; l.light_energy = 4.0; l.omni_range = 14.0; o.add_child(l); o.data.t = 0.0; sfx("chaos_sun", p)
	o.ticker = func(s: WpnProp, dt: float):
		if not is_instance_valid(player): s.end(); return
		s.data.t -= dt; s.scale = Vector3.ONE * (minf(1.0, s.age * 5.0) + .1 * sin(s.age * 12.0)); var q = Combat.nearest_enemy(s.global_position, 40.0); if q: s.global_position = s.global_position.move_toward(q.center() + Game.up * 2.5, dt * 5.0)
		if s.data.t <= 0.0: s.data.t = .22; for e in near(s.global_position, 7.5 * area()): Combat.damage(e, make_hit(power() * .3 * m, e.center(), Game.up, 0.0, .15, "fire")); FX.beam(s.global_position, e.center(), COLS[7], .15, .18)
	o.ended = func(s: WpnProp): if is_instance_valid(player): _boom(s.global_position, 4.5, 1.2 * m)
