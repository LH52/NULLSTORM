extends Weapon
## TESLA CHOIR: look at them once and the lightning holds on. The longer it sings, the more it hurts. Nodes make fences.
var locks: Array = []
var song := 0.0                ## 0..1, how long the lightning has been on
var _tk := 0.0
var _add := 0.0
var beams: Array[WpnBeam] = []
var marks: WpnMarks
var nodes: Array = []
var fences: Array[WpnBeam] = []
var _ft := 0.0
var coils: Array[Node3D] = []
var balls: Array[Node3D] = []
var drum: Node3D
var little: Array[WpnBeam] = []
var firing := false
var _snd := 0.0
func _init() -> void: damage = 7.2; rate = 10.0; heat_per_shot = .0165; alt_time = .7; color2 = Color(.9, .4, 1)
func build() -> void:
	coils.clear(); balls.clear()
	var hull := mat("hull", {"base": Color(.04, .05, .12), "veins": .4}); var cop := mat("hull", {"base": Color(.7, .3, .1), "gloss": .7, "edge": .1}); var por := mat("hull", {"base": Color(.45, .47, .6), "edge": .35}); var gl := mat("glow", {"energy": 1.5}); var vio := mat("glow", {"glow": color2, "glow2": color, "flow": 20.0, "energy": 1.8}); var bub := mat("field", {"glow2": color2, "flow": 26.0, "energy": 1.1})
	part(WpnKit.plate([-.18, .0, -.15, .05, -.04, .06, .05, .04, .07, -.01, .02, -.05, -.02, -.05, -.045, -.15, -.1, -.15, -.09, -.05, -.16, -.045], .06, .014), hull)
	drum = pivot(Vector3(0, .005, -.07)); part(WpnKit.lathe([-.06, .0, -.06, .04, -.045, .055, .03, .055, .045, .045, .06, .03, .06, 0], 9, false), por, drum)
	for k in 9: part(WpnKit.plate([-.035, .055, .02, .055, .015, .06, -.03, .06], .009, .001), gl, drum, Vector3.ZERO, Vector3(0, 0, 40.0 * k + 20))
	var n := 5 if evolved else 3
	for i in n:                  # the singers: coils like organ pipes in a fan
		var f := (i - (n - 1) / 2.0); var c := pivot(Vector3(0, .01, -.1)); coils.append(c); c.rotation_degrees = Vector3(7.0 - absf(f) * 5.0, -f * 13.0, 0); var l := .36 - absf(f) * .055 + (.05 if evolved else 0.0)
		part(WpnKit.lathe([0, .014, .03, .024, .05, .024, .055, .011, l - .05, .009, l - .045, .017, l - .02, .02, l, .008, l + .01, 0], 10, false), por, c)
		for k in int((l - .12) / .017): part(WpnKit.torus(.0195 - .0004 * k, .0058, 18), cop, c, Vector3(0, 0, -.068 - .017 * k))
		for k in 3: part(WpnKit.lathe([0, .012, .004, .03, .01, .031, .014, .012], 20), por, c, Vector3(0, 0, -l + .07 - .022 * k))
		var b := pivot(Vector3(0, 0, -l - .022), Vector3.ZERO, c); part(WpnKit.ball(.017, 16), vio, b); part(WpnKit.ball(.03, 16), bub, b); balls.append(b)
	for s in [1.0, -1.0]:
		part(WpnKit.tube([Vector3(.02 * s, -.03, .06), Vector3(.07 * s, -.03, .0), Vector3(.06 * s, .0, -.1), Vector3(.05 * s, .015, -.17)], .006, 7), gl if s > 0 else cop)
		part(WpnKit.plate([-.12, .02, -.02, .07, .1, .055, .14, .03, .06, .035, -.02, .02], .008, .003), hull, null, Vector3(.043 * s, 0, 0), Vector3(0, 0, -28 * s))
	tip = balls[n / 2]
	if beams.is_empty():
		for i in 26: var b := WpnBeam.new(); add_child(b); beams.append(b)
		marks = WpnMarks.new(); add_child(marks)
	while little.size() < n: var b := WpnBeam.new(); add_child(b); little.append(b)
func animate(_delta: float) -> void:
	drum.rotation.z = t * (1.0 + 14.0 * song)
	for i in coils.size():
		var f := i - (coils.size() - 1) / 2.0; coils[i].rotation_degrees.y = -f * (13.0 - 5.0 * song + 2.0 * sin(t * 1.6)) + randf_range(-.5, .5) * song; coils[i].position.z = -.1 + .012 * sin(t * 30.0 + i * 2.0) * song; balls[i].scale = Vector3.ONE * (1.0 + .6 * song * randf() + .12 * sin(t * 5 + i))
	for i in little.size():
		var on := i < balls.size() - 1 and (firing or fmod(t * .9 + i * .37, 1.0) < .35)
		if on: little[i].line(screen_point(balls[i]), screen_point(balls[i + 1]), color, .035 + .03 * song, null, .12)
		else: little[i].visible = false
func _process(delta: float) -> void:
	super(delta)
	if firing: _draw_locks()
func tick(delta: float, fire: bool, _fn: bool, _a: bool, alt_now: bool) -> void:
	_nodes(delta); firing = fire and not overheated
	if alt_now and alt_cool <= 0.0: _plant_aimed()
	if not firing:
		song = maxf(0.0, song - delta * 2.0); charge = song
		if beams[0].visible or locks: _off()
		return
	song = minf(1.0, song + delta * .5); charge = song; _add -= delta; _tk -= delta; _snd -= delta
	var f := player.aim_from(); var d := player.aim_dir()
	locks = locks.filter(func(e): return alive(e) and e.center().distance_to(f) < (95.0 if e.is_boss else 40.0) + e.radius and (e.center() - f).normalized().dot(d) > .25)
	var most := 2 + int(song * 3.0) + shots() - 1 + (2 if evolved else 0)
	if _add <= 0.0 and locks.size() < most:
		for e in Game.enemies.filter(func(x): return alive(x) and x.is_boss and x.center().distance_to(f) < 90.0 and (x.center() - f).normalized().dot(d) > .9) + in_cone(20.0, 34.0):      # bosses from far away too
			if not e in locks: locks.append(e); _add = .12; sfx("arc_lock", null, .8 + .12 * locks.size()); break
	if _snd <= 0.0: _snd = .11; sfx("arc", null, .8 + .5 * song + randf_range(-.05, .05))
	if _tk <= 0.0:
		_tk = 1.0 / (rate * haste()); add_heat(heat_per_shot); flash = .35; _zap(); player.recoil(.06); Events.weapon_fired.emit(self, false)
func background(delta: float) -> void: _nodes(delta); song = 0.0; charge = 0.0
func unequipped() -> void: firing = false; _off()
func equipped() -> void: _off()
func _off() -> void: locks.clear(); chain.clear(); for b in beams: b.visible = false
var chain: Array = []           ## [from enemy, to enemy] of this moment
func _zap() -> void:
	chain.clear(); var focus := 1.3 if locks.size() == 1 else 1.0; var dmg := power() * (.75 + .6 * song) * focus; var near_node := false
	for e in locks.duplicate():
		if not alive(e): continue
		var h := make_hit(dmg, e.center(), (e.center() - player.aim_from()).normalized(), .6, .3, "shock"); Combat.damage(e, h); FX.hit_spark(e.center(), Game.up, h); var c: Vector3 = e.center() if is_instance_valid(e) else h.pos; var k := 0
		for o in near(c, 9.0 * area()):
			if o == e or o in locks or k >= 2 or chain.size() > 15: continue
			k += 1; chain.append([e, o]); Combat.damage(o, make_hit(dmg * .5, o.center(), (o.center() - c).normalized(), .5, .15, "shock"))
		for n in nodes: if is_instance_valid(n) and n.global_position.distance_to(c) < 9.0: n.set_meta("surge", .5); near_node = true
		if Swarm.count() > 0: Swarm.blast(c, 3.5 * area(), make_hit(dmg * .8, c, Vector3.UP, 1.0, .1, "shock"))
	if locks.is_empty():
		var r := aim(30.0, .6)
		if r.mite >= 0: Swarm.blast(r.point, 4.0 * area(), make_hit(dmg * 1.5, r.point, Vector3.UP, 1.0, .1, "shock"))
		elif r.target is WpnTarget and r.target in nodes: r.target.set_meta("surge", .6)
		elif r.collider: FX.impact(r.point, r.normal, color)
	elif near_node: for n in nodes: if is_instance_valid(n): n.set_meta("surge", .4)
func _draw_locks() -> void:
	var a := screen_point(tip); var n := 0; var d := player.aim_dir(); var sg := []
	for e in locks:
		if not alive(e) or n > 9: continue
		var c: Vector3 = e.center(); beams[n].line(a, c, color, .3 + .25 * song, a + d * a.distance_to(c) * .55, .5 + .3 * song); n += 1; sg.append([c, 1.0, color, 2.0])
	if n == 0:
		var e := player.aim_from() + d * 16.0; var b := player.camera.global_basis
		for i in 2: beams[n].line(a, e + b.x * sin(t * 9 + i * 3) * 2.0 + b.y * cos(t * 7 + i) * 1.5, color, .2, a + d * 7.0, 1.2, .7); n += 1
	for c in chain: if alive(c[0]) and alive(c[1]) and n < beams.size(): beams[n].line(c[0].center(), c[1].center(), color2, .22, null, .7); n += 1
	for i in range(n, beams.size()): beams[i].visible = false
	marks.show_marks([])

# ---- nodes ----
func _plant_aimed() -> void:
	fired(true, .3, "arc_alt"); jolt(.03, -5.0); var f := player.aim_from(); var d := player.aim_dir(); var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(f, f + d * 34.0, 1))
	_plant(r.position + r.normal * 1.3 if r else f + d * 20.0, 11.0, 3 + shots() - 1)
func _plant(pos: Vector3, life: float, cap: int) -> void:
	var mine := nodes.filter(func(x): return is_instance_valid(x) and not x.dead)
	if mine.size() >= cap: nodes.erase(mine[0]); mine[0].die()
	var n := new_target(.6); n.color = color; world().add_child(n); n.global_position = pos; n.reset_physics_interpolation(); n.set_meta("life", life * player.stats.v("duration")); n.set_meta("surge", .4); n.set_meta("pop", 0.0); n.set_meta("sky", randf()); nodes.append(n)
	var por := WpnMat.make("hull", {"base": Color(.4, .42, .55), "glow": color}, false)
	part(WpnKit.gem(.16, 1.0, 1.0, 6), por, n.spin, Vector3.ZERO, Vector3(90, 0, 0)); part(WpnKit.ball(.3, 16), WpnMat.make("glow", {"glow": color2, "glow2": color, "flow": 4.0, "energy": 2.0}, false), n.spin); for k in 3: part(WpnKit.torus(.42 - .07 * absf(k - 1), .03, 28), por, n.spin, Vector3(0, .35 * (k - 1), 0), Vector3(90, 0, 0))
	FX.ring(pos, color, 3.0, .35, Game.up); sfx("arc_node", pos)
	n.hit_by = func(h: Hit):
		if h.source == id or n.get_meta("pop") > 0.0: return
		n.set_meta("pop", .5); n.set_meta("surge", 1.0); FX.sphere(n.global_position, color, 5.0, .3); var x := make_hit(power() * 3.5, n.global_position, Vector3.UP, 12.0, .3, "shock"); x.depth = 1; Combat.blast.call_deferred(n.global_position, 5.0 * area(), x)
func _nodes(delta: float) -> void:
	if nodes.is_empty():
		if fences and fences[0].visible: for b in fences: b.visible = false
		return
	_ft -= delta; var hit := _ft <= 0.0; if hit: _ft = .15
	nodes = nodes.filter(func(x): return is_instance_valid(x) and not x.dead)
	for n: WpnTarget in nodes.duplicate():
		n.set_meta("surge", maxf(0.0, n.get_meta("surge") - delta)); n.set_meta("pop", n.get_meta("pop") - delta); var su: float = n.get_meta("surge"); n.spin.rotate_y(delta * (3.0 + 20.0 * su)); n.spin.scale = Vector3.ONE * minf(1.0, n.age * 6.0) * (1.0 + .3 * su)
		if n.age > n.get_meta("life"): nodes.erase(n); n.die(); continue
		if evolved:
			n.set_meta("sky", n.get_meta("sky") - delta)
			if n.get_meta("sky") <= 0.0:
				n.set_meta("sky", .8); var e = Combat.nearest_enemy(n.global_position, 20.0)
				if e: var c: Vector3 = e.center(); WpnBeam.burst(world(), c + Game.up * 50.0, c, color, 1.3, .35, 2.5); FX.explosion(c, color, 2.0); sfx("arc_sky", c); Combat.blast(c, 2.5 * area(), make_hit(power() * 2.6, c, -Game.up, 3.0, .3, "shock"))
	var k := 0
	for i in nodes.size():
		for j in range(i + 1, nodes.size()):
			var a: Vector3 = nodes[i].global_position; var b: Vector3 = nodes[j].global_position
			if a.distance_to(b) > 30.0 or k >= 15: continue
			var su: float = maxf(nodes[i].get_meta("surge"), nodes[j].get_meta("surge"))
			if fences.size() <= k: var nb := WpnBeam.new(); add_child(nb); fences.append(nb)
			fences[k].line(a, b, color if su <= 0.0 else color2, .6 if su <= 0.0 else 1.1, null, .9 if su <= 0.0 else 1.6); k += 1
			if hit:
				for e in on_line(a, b, 1.0): Combat.damage(e, make_hit(power() * (.75 if su <= 0.0 else 1.6), e.center(), Vector3.UP, 0.0, .15, "shock")); e.add_status("freeze", .35, .45)
				mites_on_line(a, b, 1.2, make_hit(power() * 2.0, a, Vector3.UP, 0.0, .1, "shock"))
	for i in range(k, fences.size()): fences[i].visible = false
func _enter_tree() -> void: if not Events.enemy_killed.is_connected(_kill): Events.enemy_killed.connect(_kill)
func _kill(e, h: Hit) -> void:
	if evolved and h and h.source == id and nodes.size() < 6: _plant.call_deferred(e.center(), 4.0, 6)
