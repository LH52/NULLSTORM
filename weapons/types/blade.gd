extends Weapon
## VOID KATANA: three cuts and a heavy one, each sends a flying crescent. Strike right after a dash: cut through everything ahead. Alt: iaijutsu.
const BLADE := "shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled;
#INC
uniform vec4 glow : source_color = vec4(1,.1,.55,1); uniform float charge = 0.0; uniform float heat = 0.0; uniform float assemble = 1.0; uniform float flash = 0.0; varying vec3 op;
void vertex(){ op = VERTEX; #VERT }
void fragment(){ float nv = abs(dot(normalize(NORMAL),normalize(VIEW))); vec2 s = SCREEN_UV*vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.0);
 float n = fbm(vec3(s*5.0, world_time*.12)); float n2 = fbm(vec3(s*11.0+3.0, world_time*.2)); vec3 c = vec3(.006,.002,.02) + mix(vec3(.25,.02,.5),vec3(.0,.35,.6),n2)*pow(n,3.0)*2.6;
 vec2 g = floor(s*70.0); float st = step(.975,h3(vec3(g,1.0))); vec2 f = fract(s*70.0)-.5; c += st*smoothstep(.35,.0,length(f))*(.5+.5*sin(world_time*4.0+h3(vec3(g,2.0))*40.0))*2.5;
 float e = COLOR.r; float pulse = .5+.5*sin(op.z*16.0 + world_time*7.0); c += e*(glow.rgb*2.4 + vec3(.9)*pow(pulse,4.0))*(1.0+charge*2.0+flash*1.5); c += glow.rgb*pow(1.0-nv,3.0)*.9*(1.0+charge*2.0);
 ALBEDO = c; if (-op.z > assemble*1.4) discard; }"
const SLASH := "shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
#INC
uniform vec4 glow : source_color = vec4(1,.1,.55,1); uniform float prog = 1.0; uniform float fade = 1.0; uniform float vm = 0.0;
void vertex(){ #VERT }
void fragment(){ float u = UV.x; float r = UV.y; float tail = prog < 1.0 ? smoothstep(prog-.75,prog,u)*step(u,prog) : 1.0; float n = fbm(vec3(u*7.0,r*16.0,world_time*2.0)); float ed = smoothstep(.0,.9,r)*smoothstep(1.0,.94,r); float ends = smoothstep(0.0,.18,u)*smoothstep(1.0,.82,u);
 float a = tail*mix(1.0,ends,vm)*ed*(.25+1.1*n*r+pow(r,10.0)*3.0)*fade; ALBEDO = mix(glow.rgb*1.6,vec3(1.0),pow(r,9.0)*.8)*a; }"
## [plane angle, direction]: the plane of each cut, right to left = 1
const CUTS := [[-28.0, 1.0], [24.0, -1.0], [-8.0, 1.0], [-82.0, 1.0]]
var step_i := 0
var cut_t := 9.0               ## since the cut began
var cut := [0.0, 1.0]
var combo_t := 0.0
var sword: Node3D
var hinge: Node3D
var swoosh: MeshInstance3D
var swoosh_m: ShaderMaterial
var orbit: Node3D
var dash_t := 0.0
var lunge := -1.0
var lunge_from := Vector3.ZERO
var lunge_d := Vector3.ZERO
var cutset := {}
var iai := -1.0                ## real seconds in the stopped time, -1 off
var marked: Array = []
var marks: WpnMarks
var fin := -1.0
var fin_i := 0
static var _meshes := {}
func _init() -> void: damage = 32.0; rate = 2.9; heat_per_shot = 0.0; alt_time = 7.0; color2 = Color(.35, .6, 1)
func build() -> void:
	var void_m := ShaderMaterial.new(); void_m.shader = _sh("blade", BLADE, true); void_m.set_shader_parameter("glow", color); mats.append(void_m)
	var black := mat("hull", {"base": Color(.03, .02, .05), "edge": .6, "irid": .3}); var wrap := mat("hull", {"base": Color(.3, .04, .16), "edge": .4}); var gold := mat("hull", {"base": Color(.62, .5, .56), "gloss": 1.5, "edge": .8}); var gl := mat("glow", {"energy": 1.7}); var bl := mat("glow", {"glow": color2, "energy": 1.5}); var aura := mat("field", {"glow2": color2, "flow": 12.0, "rim": 1.0, "energy": .45, "fill": .02})
	hinge = pivot(); sword = pivot(Vector3.ZERO, Vector3.ZERO, hinge)
	var sec := []; var aur := []; var L := 1.05 if evolved else .92; const N := 16      # curved blade, wedge section, the cutting edge looks down
	for i in N + 1:
		var f := float(i) / N; var z := -.07 - f * L; var y := .11 * f * f - .01; var h := lerpf(.021, .015, f) * (1.0 if f < .9 else lerpf(1.0, .05, (f - .9) / .1)); var w := lerpf(.0055, .003, f) * (1.0 if f < .9 else .5); if evolved: h *= 1.35
		sec.append([Vector3(0, y + h, z), Vector3(w, y + h * .45, z), Vector3(w * .8, y - h * .35, z), Vector3(0, y - h, z + .01 * f), Vector3(-w * .8, y - h * .35, z), Vector3(-w, y + h * .45, z)]); aur.append([Vector3(0, y + h * 1.5, z), Vector3(w * 3.5, y, z), Vector3(0, y - h * 2.1, z), Vector3(-w * 3.5, y, z)])
	part(WpnKit.loft(sec, [2, 3]), void_m, sword); part(WpnKit.loft(aur), aura, sword)
	if evolved: for i in 7: var f := (i + 1) / 8.0; part(WpnKit.gem(.006, .05, .012, 4), gl, sword, Vector3(0, .11 * f * f + .034, -.07 - f * L), Vector3(62, 0, 0))
	part(WpnKit.lathe([-.0, .0, 0, .013, .05, .012, .055, 0], 8, false), gold, sword, Vector3(0, 0, -.045), Vector3.ZERO, Vector3(.7, 1.5, 1))
	for k in 4: part(WpnKit.arc(.03, .046, .012, k / 4.0 + .03, (k + 1) / 4.0 - .03, 9, .003), black, sword, Vector3(0, 0, -.045)); part(WpnKit.plate([-.005, .044, .006, .044, .016, .068, .0, .058], .01, .003), gold, sword, Vector3(0, 0, -.045), Vector3(0, 0, 90 * k))
	part(WpnKit.torus(.03, .0025, 28), gl, sword, Vector3(0, 0, -.045)); part(WpnKit.lathe([-.17, 0, -.17, .012, -.165, .0165, -.15, .0165, .04, .014, .04, 0], 8, false), black, sword)
	for k in 7: part(WpnKit.plate([-.011, -.002, .0, .008, .011, -.002, .0, -.012], .031, .003), wrap if k % 2 else gold, sword, Vector3(0, .002, .0 + .024 * k - .02), Vector3.ZERO, Vector3(1, 1.5, 1))
	part(WpnKit.gem(.011, .03, .03, 4), bl, sword, Vector3(0, 0, .19)); part(WpnKit.tube([Vector3(0, -.005, .17), Vector3(.02, -.05, .2), Vector3(.005, -.1, .19), Vector3(.03, -.15, .22)], .003, 5), gl, sword)
	orbit = pivot(Vector3(0, 0, -.045), Vector3.ZERO, sword); for k in (6 if evolved else 3): part(WpnKit.gem(.006, .03, .014, 4), gl if k % 2 else bl, orbit, Vector3(.066, 0, 0).rotated(Vector3.BACK, TAU * k / (6.0 if evolved else 3.0)))
	swoosh_m = ShaderMaterial.new(); swoosh_m.shader = _sh("slash", SLASH, true); swoosh_m.set_shader_parameter("glow", color); swoosh_m.set_shader_parameter("vm", 1.0)
	swoosh = part(_arc_mesh(.42, 1.12, -100, 100), swoosh_m, hinge); swoosh.visible = false
	tip = pivot(Vector3(0, .09, -.07 - L), Vector3.ZERO, sword)
	if marks == null: marks = WpnMarks.new(); add_child(marks)
static func _sh(k: String, code: String, vm: bool) -> Shader:
	if not _meshes.has(k + str(vm)): _meshes[k + str(vm)] = WpnMat.compile(code, vm)
	return _meshes[k + str(vm)]
## flat ring piece in the XZ plane, middle toward -Z. UV x along, y outward
static func _arc_mesh(r0: float, r1: float, a0: float, a1: float, taper := false) -> ArrayMesh:
	var key := "%s %s %s %s" % [r0, r1, a0, taper]
	if not _meshes.has(key):
		var k := WpnKit.new(); const N := 28
		for i in N:
			var u0 := float(i) / N; var u1 := float(i + 1) / N; var d0 := Vector3(0, 0, -1).rotated(Vector3.UP, -deg_to_rad(lerpf(a0, a1, u0))); var d1 := Vector3(0, 0, -1).rotated(Vector3.UP, -deg_to_rad(lerpf(a0, a1, u1))); var i0 := lerpf(r1, r0, sin(u0 * PI)) if taper else r0; var i1 := lerpf(r1, r0, sin(u1 * PI)) if taper else r0
			k.quad(d0 * i0, d1 * i1, d1 * r1, d0 * r1, 0.0, Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1))
		_meshes[key] = k.mesh()
	return _meshes[key]
const REST := Vector3(.0, .0, -.12)
func animate(delta: float) -> void:
	cut_t += delta; orbit.rotation.z = t * (2.0 + charge * 20.0); var rest := Transform3D(Basis.from_euler(Vector3(deg_to_rad(34 + 1.5 * sin(t * 1.4)), deg_to_rad(24), deg_to_rad(-22))), REST + Vector3(-.02, .008 * sin(t * 1.4), 0))
	if iai >= 0.0 or fin >= 0.0: rest = Transform3D(Basis.from_euler(Vector3(deg_to_rad(6), deg_to_rad(74), deg_to_rad(-8))), Vector3(-.12, .06, -.28))
	var dur := .2; var x := clampf(cut_t / dur, 0.0, 1.0); var e := 1.0 - pow(1.0 - x, 2.6); var back := smoothstep(dur * 1.1, dur * 2.3, cut_t)
	var hp := Vector3(-player.hand.position.x * .75, .1, .14); var ang := lerpf(95.0, -95.0, e) * float(cut[1]); var b := Basis(Vector3.BACK, deg_to_rad(cut[0])) * Basis(Vector3.UP, deg_to_rad(ang)); var sw := Transform3D(b * Basis(Vector3.BACK, -PI / 2 * float(cut[1])), hp + b * Vector3(0, 0, -.2))
	sword.transform = rest if cut_t > dur * 2.4 else sw.interpolate_with(rest, back)
	swoosh.visible = cut_t < dur * 1.7
	if swoosh.visible:
		swoosh.transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(cut[0])) * Basis.from_scale(Vector3(-cut[1], 1, 1)), hp); swoosh_m.set_shader_parameter("prog", lerpf(0.0, 1.0, e) if x < 1.0 else .999); swoosh_m.set_shader_parameter("fade", 1.0 - clampf((cut_t - dur) / (dur * .7), 0, 1))
func _enter_tree() -> void:
	if not Events.player_dashed.is_connected(_dashed): Events.player_dashed.connect(_dashed)
func _dashed(_p: Vector3, _d: Vector3) -> void: dash_t = .4
func tick(delta: float, fire: bool, fire_now: bool, _a: bool, alt_now: bool) -> void:
	dash_t -= delta; combo_t -= delta
	if combo_t < 0.0: step_i = 0
	if iai >= 0.0 or fin >= 0.0: return
	if lunge >= 0.0: _lunge(delta); return
	if alt_now and alt_cool <= 0.0: _iai(); return
	if (fire_now or fire) and dash_t > 0.0: _start_lunge(); return
	if fire and ready_to_fire(): _cut()
func unequipped() -> void: lunge = -1.0; _iai_stop()
func _exit_tree() -> void: _iai_stop()
func _iai_stop() -> void:
	if iai >= 0.0 or fin >= 0.0: iai = -1.0; fin = -1.0; charge = 0.0; Game.unslow("iai")
	marked.clear()
	if marks: marks.show_marks([])
func _swing(i: int) -> void: cut = CUTS[i]; cut_t = 0.0; tip.position.z = -.7
func _cut() -> void:
	var heavy := step_i == 3; _swing(step_i); fired(false, .9 if heavy else .4, "blade_heavy" if heavy else "blade"); combo_t = .9; var m := 2.1 if heavy else 1.0
	if heavy: cool *= 1.5
	var f := player.aim_from(); var d := player.aim_dir(); var reach := (6.0 if heavy else 5.0) * area(); var hits := 0; var mid := f + d * reach * .5
	for e in near(f, reach):
		var v: Vector3 = e.center() - f
		if v.normalized().dot(d) < .35 and v.length() > e.radius + 1.0: continue
		hits += 1; var h := make_hit(power() * m, e.center() - d * e.radius * .5, (d + player.camera.global_basis.x * -cut[1] * .6).normalized(), 9.0 * m, .8, "void"); Combat.damage(e, h); FX.hit_spark(h.pos, -d, h)
	hits += Swarm.blast(mid, reach * .6, make_hit(power() * m, mid)); Shots.clear_enemy(mid, 2.6 * area())
	if hits: Game.hitstop(.05 if heavy else .025); FX.shake(.35 if heavy else .15); sfx("blade_hit", null, randf_range(.9, 1.1)); player.impulse(d * 1.5)
	var n := shots()
	for i in n: _crescent(spread_dir(0.0, i, n) if n > 1 else d, m, cut[0], 1.5 if heavy else 1.0)
	if evolved: _tear(f + d * 4.5, d, cut[0], m)
	step_i = (step_i + 1) % 4
func _basis(d: Vector3, roll: float) -> Basis: return Basis.looking_at(d, player.camera.global_basis.y) * Basis(Vector3.BACK, deg_to_rad(roll))
func _slash_mesh(o: WpnProp, size: float, col: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = _sh("slash", SLASH, false); m.set_shader_parameter("glow", col); m.set_shader_parameter("vm", 1.0); o.mesh(_arc_mesh(1.0, 2.0, -80, 80, true), m, Vector3(0, 0, size), Vector3.ZERO, Vector3.ONE * size); return m
func _crescent(d: Vector3, m: float, roll: float, size: float) -> void:
	size *= area() * (1.4 if evolved else 1.0); var o := prop(player.aim_from() + d * 1.5, .75 * player.stats.v("duration"), _crescent_fly); o.global_basis = _basis(d, roll); o.vel = d * 52.0 * player.stats.v("shot_speed"); var mt := _slash_mesh(o, size, color if randf() < .6 else color.lerp(color2, .6))
	o.data = {"m": m, "seen": [], "w": 1.9 * size, "mat": mt, "bounce": int(player.stats.v("bounce"))}; o.reset_physics_interpolation()
func _crescent_fly(o: WpnProp, dt: float) -> void:
	if not is_instance_valid(player): o.end(); return
	var a := o.global_position; var b := a + o.vel * dt; var k := o.data; k.mat.set_shader_parameter("fade", minf(1.0, (o.life - o.age) * 5.0)); var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
	if r:
		FX.impact(r.position, r.normal, color)
		if k.bounce <= 0: o.end(); return
		k.bounce -= 1; o.vel = o.vel.bounce(r.normal); b = r.position + r.normal * .1; o.global_basis = Basis.looking_at(o.vel.normalized(), Vector3.UP if absf(o.vel.normalized().y) < .98 else Vector3.RIGHT); k.seen.clear()
	o.global_position = b
	for s in [-.6, 0.0, .6]:          # the crescent is wide: three lines
		var off: Vector3 = o.global_basis.x * k.w * s
		for e in on_line(a + off, b + off, .5):
			if e in k.seen: continue
			k.seen.append(e); var h := make_hit(power() * .5 * k.m, e.center(), o.vel.normalized(), 5.0, .4, "void"); Combat.damage(e, h); FX.hit_spark(h.pos, -h.dir, h)
		mites_on_line(a + off, b + off, .8, make_hit(power() * .8, b, o.vel.normalized()))
## evolved: a wound in the world that closes half a second later, and cuts again
func _tear(p: Vector3, d: Vector3, roll: float, m: float) -> void:
	var o := prop(p, .55); var b := _basis(d, roll); var x := b.x * 4.5 * area(); var bm := WpnBeam.new(); o.add_child(bm); bm.line(p - x, p + x, color2, .5, null, .1)
	o.ticker = func(s: WpnProp, _d: float): bm.line(p - x, p + x, color2.lerp(color, s.age * 2.0), .25 + .5 * sin(s.age * 20.0) * s.age, null, .1 + s.age)
	o.ended = func(_s):
		if not is_instance_valid(player) or not is_inside_tree(): return
		for i in 3: WpnBeam.burst(world(), p - x.rotated(d, i * 1.05), p + x.rotated(d, i * 1.05), color if i else Color.WHITE, .7, .22)
		FX.distort(p, 4.0, .25); sfx("blade_tear", p)
		for e in near(p, 4.2 * area()): Combat.damage(e, make_hit(power() * 1.1 * m, e.center(), d, -6.0, .3, "void"))
		Swarm.blast(p, 4.2 * area(), make_hit(power() * m, p))

# ---- dash strike ----
func _start_lunge() -> void:
	lunge = 0.0; dash_t = 0.0; lunge_from = player.center(); lunge_d = player.aim_dir(); cutset.clear(); _swing(2); fired(false, 1.0, "blade_dash"); player.invuln = maxf(player.invuln, .35); FX.shake(.25); FX.distort(player.center(), 3.0, .25)
func _lunge(delta: float) -> void:
	var a := player.center(); lunge += delta; player.launch(lunge_d * 62.0)
	for e in on_line(a, a + lunge_d * 2.5, 2.2 * area()):
		if cutset.has(e): continue
		cutset[e] = true; var h := make_hit(power() * 2.8, e.center(), lunge_d, 8.0, 1.0, "void"); Combat.damage(e, h); FX.hit_spark(h.pos, -lunge_d, h); Game.hitstop(.03)
		if not alive(e) and cutset.size() <= 3: player.dash_charges = minf(player.dash_charges + 1.0, player.stats.v("dashes"))
	Swarm.blast(a + lunge_d * 1.5, 2.8 * area(), make_hit(power() * 2.0, a, lunge_d)); Shots.clear_enemy(a, 2.5)
	if lunge > .2:
		lunge = -1.0; player.launch(lunge_d * 24.0); var b := player.center(); WpnBeam.burst(world(), lunge_from, b, color, 1.1, .35); WpnBeam.burst(world(), lunge_from, b, color2, .5, .5, .4); cool = .12
		if cutset.size() >= 2: Style.add(20.0 * cutset.size(), "DASH CUT x%d" % cutset.size())

# ---- iaijutsu: runs in real time, because the world stands still ----
func _iai() -> void: iai = 0.0; marked.clear(); alt_cool = alt_time; Game.slow("iai", .045); sfx("blade_alt"); FX.flash(color2, .2, .2); FX.distort(player.center(), 12.0, .4); charge = 0.0
func _process(delta: float) -> void:
	super(delta)
	if iai < 0.0 and fin < 0.0: return
	var real := delta / maxf(Engine.time_scale, .001)
	if not Game.playing(): return
	if iai >= 0.0:
		iai += real; charge = clampf(iai / 1.4, 0, 1)
		for e in in_cone(13.0 * area(), 55.0):
			if marked.size() < 12 and not e in marked: marked.append(e); sfx("blade_mark", null, .9 + .07 * marked.size()); break
		_marks()
		if (not Input.is_action_pressed("alt") and iai > .25) or iai > 1.6: iai = -1.0; fin = 0.0; fin_i = 0; if marked.is_empty(): _finish()
			
	else:                           # one line of light after another, then everything falls at once
		fin += real
		while fin_i < marked.size() and fin > fin_i * .035:
			var e = marked[fin_i]; fin_i += 1
			if alive(e):
				var c: Vector3 = e.center(); var r: Vector3 = player.camera.global_basis.x.rotated(player.aim_dir(), randf() * TAU) * (3.5 + e.radius); WpnBeam.burst(world(), c - r, c + r, Color(1, .8, .95), .35, .03); cut = CUTS[fin_i % 3]; cut_t = 0.0; FX.shake(.12); sfx("blade", null, 1.1 + .05 * fin_i)
		_marks()
		if fin > marked.size() * .035 + .16: _finish()
func _marks() -> void:
	var l := []
	for e in marked: if alive(e): l.append([e.center(), 1.0, color, 1.0])
	marks.show_marks(l)
func _finish() -> void:
	var n := 0; var kills := 0; Game.unslow("iai"); iai = -1.0; fin = -1.0; charge = 0.0; var prev = null
	for e in marked:
		if not alive(e): continue
		n += 1; var c: Vector3 = e.center(); var h := make_hit(power() * (5.0 if not evolved else 8.0), c, player.aim_dir(), 12.0, 1.0, "void"); h.crit = true; var r: Vector3 = player.camera.global_basis.x.rotated(player.aim_dir(), randf() * TAU) * (4.0 + e.radius); WpnBeam.burst(world(), c - r, c + r, color, 1.0, .3); FX.explosion(c, color, 2.0)
		if prev != null: WpnBeam.burst(world(), prev, c, color2, .25, .4)
		prev = c; Combat.damage(e, h); kills += 0 if alive(e) else 1
	marked.clear(); marks.show_marks([]); alt_cool = maxf(1.5, alt_time - kills * .5); jolt(.04, -6.0)
	if n: FX.flash(Color(1, .85, .95), .4, .15); FX.punch(.8); FX.shake(.7); sfx("blade_finish"); Game.hitstop(.09); player.recoil(1.0); Events.weapon_fired.emit(self, true)
	else: alt_cool = 1.0
	if kills >= 3: Style.add(25.0 * kills, "IAIJUTSU x%d" % kills)
