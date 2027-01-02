extends Weapon
## PRISM LANCE: one beam that grows as long as it burns, and breaks into more beams in the first body it meets. The place where it ends keeps bursting. Alt: all heat out as a flare.
var burn := 0.0
var on := false
var beams: Array[WpnBeam] = []
var _tk := 0.0
var _snd := 0.0
var targets: Array = []        ## [enemy, from] splits of this moment
var hit_e = null
var end := Vector3.ZERO
var ring: Node3D
var gem: Node3D
var petals: Array[Node3D] = []
var rays: Array[Node3D] = []
var lenses: Array[Node3D] = []
var spin := 0.0
var flare := 0.0
var _pop := 0.0                ## time until the end of the beam bursts again
func _init() -> void: damage = 6.4; rate = 14.0; heat_per_shot = 0.0; alt_time = 2.0; color2 = Color(1, .28, .06); cool_rate = .34
func build() -> void:
	petals.clear(); rays.clear(); lenses.clear()
	var gold := mat("hull", {"base": Color(.72, .42, .07), "gloss": 1.5, "edge": .4, "heat_from": .25, "heat_to": .6}); var ivory := mat("hull", {"base": Color(.55, .5, .42), "edge": .5, "heat_from": .3, "heat_to": .7}); var gl := mat("glow", {"energy": 1.5}); var plasma := mat("glow", {"glow": color2, "glow2": color, "flow": 18.0, "energy": 1.6}); var glass := mat("prism"); var aura := mat("field", {"glow2": color2, "flow": 14.0, "energy": .8})
	part(WpnKit.plate([-.2, -.02, -.19, .04, -.13, .07, .0, .05, .15, .035, .17, .0, .1, -.03, .01, -.04, -.01, -.145, -.06, -.15, -.055, -.05, -.16, -.06], .046, .013), ivory)
	part(WpnKit.plate([-.16, .05, -.13, .078, .0, .058, .14, .042, .1, .03, -.05, .035], .054, .004), gold)
	for s in [1.0, -1.0]: part(WpnKit.tube([Vector3(.034 * s, .0, .1), Vector3(.045 * s, .012, .0), Vector3(.04 * s, .014, -.12), Vector3(.02 * s, .01, -.19)], .0105, 10), plasma); for k in 4: part(WpnKit.arc(.012, .0155, .008, 0, 1, 14, .002), gold, null, Vector3(.043 * s, .012, .05 - .05 * k))
	ring = pivot(Vector3(0, .015, -.27)); part(WpnKit.arc(.093, .108, .022, 0, 1, 48, .005), gold, ring); part(WpnKit.torus(.0915, .003, 48), gl, ring)
	var nr := 16 if evolved else 12
	for k in nr: var r := pivot(Vector3.ZERO, Vector3(0, 0, 360.0 * k / nr), ring); rays.append(r); part(WpnKit.gem(.0085, .055 if k % 2 == 0 else .03, .008, 4), gold if k % 2 == 0 else gl, r, Vector3(0, .112, 0), Vector3(90, 0, 0))
	if evolved: part(WpnKit.arc(.135, .139, .008, 0, 1, 56, .001), gl, ring)
	for k in 3: part(WpnKit.tube([Vector3(0, .0, .09), Vector3(.05, .0, .07), Vector3(.085, .0, .02), Vector3(.098, .0, .0)], .0065, 7), ivory, ring, Vector3.ZERO, Vector3(0, 0, 120.0 * k + 90))
	gem = pivot(Vector3.ZERO, Vector3.ZERO, ring); part(WpnKit.gem(.048, .1, .05, 3), glass, gem); part(WpnKit.ball(.03, 18), plasma, gem, Vector3(0, 0, .005)); part(WpnKit.ball(.07, 20), aura, gem)
	for k in 3:
		var h := pivot(Vector3.ZERO, Vector3(0, 0, 120.0 * k + 30), ring); var p := pivot(Vector3(0, .09, -.01), Vector3.ZERO, h); petals.append(p); part(WpnKit.loft([[Vector3(-.03, .0, 0), Vector3(.03, .0, 0), Vector3(.022, .012, 0), Vector3(-.022, .012, 0)], [Vector3(-.026, .0, -.07), Vector3(.026, .0, -.07), Vector3(.018, .012, -.07), Vector3(-.018, .012, -.07)], [Vector3(-.003, -.045, -.16), Vector3(.003, -.045, -.16), Vector3(.002, -.04, -.16), Vector3(-.002, -.04, -.16)]], [1, 3]), ivory, p)
		var l := pivot(Vector3.ZERO, Vector3.ZERO, ring); lenses.append(l); part(WpnKit.gem(.013, .03, .03, 3), glass, l)
	tip = pivot(Vector3(0, .015, -.44))
	while beams.size() < 12: var b := WpnBeam.new(); add_child(b); beams.append(b)
func animate(delta: float) -> void:
	spin += delta * (.5 + 16.0 * burn); flare = maxf(0.0, flare - delta * 2.0); ring.rotation.z = spin; gem.rotation.z = -spin * 2.0; gem.scale = Vector3.ONE * (1.0 + .3 * burn + .05 * sin(t * 30) * burn + flare); ring.position.z = -.27 + .015 * burn + .05 * flare
	for p in petals: p.rotation_degrees.x = lerpf(p.rotation_degrees.x, 12.0 + 38.0 * burn + 60.0 * flare + 2.0 * sin(t * 1.6), minf(1, delta * 12))
	for i in rays.size(): rays[i].scale = Vector3.ONE * (1.0 + (.8 * heat + flare) * (.6 + .4 * sin(t * 9.0 + i * 1.7)))
	for i in 3: var a := -spin * 1.6 + TAU * i / 3; lenses[i].position = Vector3(cos(a), sin(a), 0) * (.065 - .03 * burn) + Vector3(0, 0, -.1 - .04 * burn); lenses[i].rotation = Vector3(a, a * .7, 0)
func _process(delta: float) -> void:
	super(delta)
	if on: _draw_beams()
func tick(delta: float, fire: bool, _fn: bool, _a: bool, alt_now: bool) -> void:
	if alt_now and alt_cool <= 0.0: _flare(); return
	if not fire or not ready_to_fire():
		if on: _off()
		burn = maxf(0.0, burn - delta * 1.2); charge = burn; return
	if not on: on = true; sfx("sun_start"); Events.weapon_fired.emit(self, false); _tk = 0.0
	burn = minf(1.0, burn + delta * .9 * haste()); charge = burn; add_heat(.14 * delta); _tk -= delta; _snd -= delta; flash = maxf(flash, .3 * burn)
	if _snd <= 0.0: _snd = .14; sfx("sun", null, .7 + burn * .7); player.recoil(.1 + .2 * burn)
	if _tk <= 0.0: _tk += 1.0 / (rate * haste()); _burn()
func background(delta: float) -> void: burn = maxf(0.0, burn - delta); charge = 0.0
func unequipped() -> void: _off()
func equipped() -> void: _off()
func _off() -> void:
	on = false; targets.clear(); hit_e = null
	for b in beams: b.visible = false
func width() -> float: return (.24 + .5 * burn) * area()
func _burn() -> void:
	var a := player.aim_from(); var d := player.aim_dir(); var dmg := power() * (.85 + 1.0 * burn) * (1.0 + .4 * (shots() - 1)); targets.clear(); end = wall(a, d, 160.0); var l := on_line(a, end, width() * .5); hit_e = null
	l.sort_custom(func(x, y): return x.center().distance_squared_to(a) < y.center().distance_squared_to(a)); var pr := int(player.stats.v("pierce")) + (2 if evolved else 0)
	for i in mini(l.size(), pr + 1):
		var e = l[i]; var c: Vector3 = e.center(); hit_e = e; var h := make_hit(dmg * (1.6 if evolved else 1.0), c - d * e.radius * .8, d, .8, .22, "fire"); var killed: bool = Combat.damage(e, h) >= 0.0 and not alive(e)
		if not killed and randf() < .05: e.add_status("burn", 1.5, power() * .5)
		if i == pr or i == l.size() - 1:
			if i == pr: end = c
			var n := 2 + int(burn * 2.9) + shots() - 1 + (2 if evolved else 0)
			for o in near(c, 17.0 * area()):
				if n <= 0: break
				if o in l.slice(0, i + 1) or not Combat.sees(c, o.center()): continue
				n -= 1; targets.append([o, c]); Combat.damage(o, make_hit(dmg * .45, o.center(), (o.center() - c).normalized(), .5, .12, "fire"))
	_pop -= 1.0 / rate
	if _pop <= 0.0: _pop = .42; var r := (2.2 + 1.6 * burn) * area(); FX.explosion(end, color2, r * .8); Combat.blast(end, r, make_hit(power() * 2.0, end, Vector3.UP, 5.0, .2, "fire"), .5)          # where it ends, the ground boils over
	if l.is_empty(): FX.impact(end, -d, color)
	else: FX.hit_spark(end, -d, null)
	if burn > .8: FX.shake(.05)
func _draw_beams() -> void:
	var f := screen_point(tip); var d := player.aim_dir(); var w := width() * (1.0 + .08 * sin(t * 47)); var e := end if not alive(hit_e) else player.aim_from() + d * player.aim_from().distance_to(end); var n := 0
	beams[0].line(f, e, color, w * 2.6, null, 0.0, .9 + .4 * burn); beams[1].line(f, e, color2, w * 3.8, null, .05, .45); beams[2].line(f, e, color2, w * .7, null, .25 + w, .9 * burn); n = 3
	if evolved:
		var b := player.camera.global_basis
		for i in 3: var a := -spin * 1.6 + TAU * i / 3; var o := (b.x * cos(a) + b.y * sin(a)) * 1.1; beams[n].line(f + o * .15, e, Color.from_hsv(fmod(.02 + .09 * i, 1.0), .85, 1.0), w * 1.3, (f + e) * .5 + o * 3.0, 0.0, 1.0); n += 1
	var k := 0
	for x in targets:
		if not alive(x[0]) or n >= beams.size(): continue
		var c: Vector3 = x[0].center(); beams[n].line(x[1], c, Color.from_hsv(fmod(k * .17 + .02, 1.0), .7, 1.0), w * 1.1, (x[1] + c) * .5 + Game.up * 1.5, 0.0, 1.0); n += 1; k += 1
	for i in range(n, beams.size()): beams[i].visible = false
func _flare() -> void:
	var h := maxf(heat, .4); _off(); fired(true, 1.0 + h, "sun_alt"); heat = 0.0; overheated = false; burn *= .4; flare = 1.0; jolt(.05 + .08 * h, 10.0); var p := player.center(); var r := (7.0 + 9.0 * h) * area()
	Combat.blast(p, r, make_hit(power() * (7.0 + 40.0 * h * h), p, Vector3.UP, 34.0, .7, "fire"), .45); Shots.clear_enemy(p, r); FX.sphere(p, color, r, .45); FX.ring(p, color2, r * 1.5, .6, Game.up); FX.flash(color, .25 + .4 * h, .3); FX.shake(.4 + .5 * h); FX.distort(p, r, .5)
	for e in near(p, r): if randf() < .7: e.add_status("burn", 3.0, power() * 1.0)
	if not player.is_on_floor(): player.impulse(Game.up * (6.0 + 12.0 * h))
	if h > .6: Game.hitstop(.07)
	if evolved: _little_sun(player.aim_from() + player.aim_dir() * 12.0, 3.0 + 3.0 * h)
func _little_sun(pos: Vector3, life: float) -> void:
	var o := prop(pos, life * player.stats.v("duration")); o.mesh(WpnKit.ball(1.0, 28), WpnMat.make("glow", {"glow": color2, "glow2": color, "flow": 1.6, "energy": 2.2, "hot": .5}, false)); o.mesh(WpnKit.ball(1.7, 24), WpnMat.make("field", {"glow": color, "glow2": color2, "flow": 1.2, "energy": .8}, false)); var l := OmniLight3D.new(); l.light_color = color; l.light_energy = 6.0; l.omni_range = 18.0; o.add_child(l); o.data.t = 0.0
	o.ticker = func(s: WpnProp, d: float):
		if not is_instance_valid(player): s.end(); return
		s.scale = Vector3.ONE * (1.1 + .08 * sin(s.age * 9)) * minf(1.0, s.age * 5); s.data.t -= d
		if s.data.t <= 0.0:
			s.data.t = .25; var k := 0
			for e in near(s.global_position, 13.0 * area()): if k < 5: k += 1; FX.beam(s.global_position, e.center(), color, .25, .2); Combat.damage(e, make_hit(power() * 2.2, e.center(), Game.up, 1.0, .2, "fire"))
	o.ended = func(s: WpnProp): if is_instance_valid(player): FX.explosion(s.global_position, color, 6.0); Combat.blast(s.global_position, 6.0 * area(), make_hit(power() * 14.0, s.global_position, Vector3.UP, 20.0, .4, "fire"))
