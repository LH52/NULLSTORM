extends Weapon
## SUPERNOVA SHOTGUN: hold to fire, the recoil throws you. Kills explode. Alt: a star core that bursts on the first thing it touches.
const PELLETS := 11
var side := 0
var barrels: Node3D
var hinge := 0.0
var since := 9.0
var shells: Array = []
var bells: Array = []
var hearts: Array = []
var slide: Node3D
var cage: Node3D
var cores: Array = []
var held_core: Node3D
func _init() -> void: damage = 10.0; rate = 1.9; heat_per_shot = .085; alt_time = 2.5; color2 = Color(1, .85, .3); cool_rate = .42
func build() -> void:
	shells.clear(); bells.clear(); hearts.clear()
	var hull := mat("hull", {"base": Color(.09, .045, .03), "veins": .0, "heat_from": .25, "heat_to": .75, "edge": .8})
	var brass := mat("hull", {"base": Color(.55, .25, .07), "gloss": 1.4, "edge": .4, "heat_from": .3, "heat_to": .7})
	var gl := mat("glow", {"energy": 1.5}); var fire := mat("glow", {"glow": Color(1, .25, .03), "glow2": color2, "flow": 26.0, "energy": 2.0, "hot": .8}); var aura := mat("field", {"glow2": color2, "flow": 18.0})
	# stock and receiver
	part(WpnKit.plate([-.2, -.03, -.16, .03, -.06, .055, .05, .07, .14, .06, .17, .02, .16, -.035, .06, -.055, .0, -.06, -.03, -.16, -.095, -.165, -.08, -.07, -.17, -.09], .085, .016), hull)
	part(WpnKit.plate([-.1, .05, -.03, .078, .09, .09, .16, .066, .1, .07, 0, .066], .05, .006), brass)
	for x in [-1.0, 1.0]:
		part(WpnKit.plate([-.12, .01, -.04, .045, .1, .05, .13, .0, .07, -.035, -.03, -.03], .016, .006), brass, null, Vector3(.047 * x, 0, 0))
		part(WpnKit.lathe([-.006, 0, -.006, .026, .004, .03, .01, .026, .01, .016], 20), brass, null, Vector3(.054 * x, .008, -.04), Vector3(0, -90 * x, 0))
		part(WpnKit.ball(.017), fire, null, Vector3(.062 * x, .008, -.04))
	# star heart between the barrels, in a cage
	cage = pivot(Vector3(0, .082, -.13)); cage.scale = Vector3.ONE * .62
	part(WpnKit.ball(.036, 24), fire, cage); part(WpnKit.ball(.055, 24), aura, cage)
	for i in 4: part(WpnKit.arc(.046, .054, .01, .04, .46, 20, .002), brass, cage, Vector3.ZERO, Vector3(0, 45.0 * i, 0))
	# barrels on a hinge
	barrels = pivot(Vector3(0, -.02, -.15)); var nb := 4 if evolved else 2
	for i in nb:
		var p := Vector3(.05 * (1 if i % 2 else -1), .035 + (.0 if nb == 2 else (.05 if i < 2 else -.05)), 0); var b := pivot(p, Vector3.ZERO, barrels); var sc := 1.0 if nb == 2 else .86; b.scale = Vector3(sc, sc, 1.0)
		part(WpnKit.lathe([-.01, .0, -.01, .04, .0, .048, .07, .048, .08, .042, .19, .037, .2, .042, .23, .042, .24, .036, .3, .038, .36, .05, .4, .068, .405, .072, .415, .072, .418, .064, .36, .042, .28, .03, .27, .0], 10, false), hull, b)
		part(WpnKit.lathe([.27, .0, .28, .031, .365, .0425, .41, .0605], 20), fire, b, Vector3(0, 0, -.001))
		for k in 5: part(WpnKit.arc(.039, .0455, .008, .1, .9, 20, .002), gl if k % 2 == 0 else brass, b, Vector3(0, 0, -.1 - .02 * k), Vector3(0, 0, -90))
		for k in 5: part(WpnKit.plate([.3, .036, .36, .052, .42, .088, .435, .09, .41, .07, .35, .042], .014, .004), brass, b, Vector3.ZERO, Vector3(0, 0, 72.0 * k + 36))
		var sh := pivot(Vector3(0, 0, .0), Vector3.ZERO, b); part(WpnKit.lathe([-.075, 0, -.075, .034, -.068, .038, -.062, .034, -.01, .034, -.01, 0], 16), brass, sh); part(WpnKit.lathe([-.055, .0345, -.025, .0345], 16), gl, sh)
		shells.append({"n": sh, "v": Vector3.ZERO, "on": false}); hearts.append(b)
	part(WpnKit.plate([.02, -.05, .05, .01, .3, .012, .33, -.01, .28, -.045], .05, .01), hull, barrels)
	slide = pivot(Vector3(0, -.045, -.1), Vector3.ZERO, barrels)
	part(WpnKit.plate([-.05, .0, -.03, .03, .1, .03, .13, .0, .1, -.028, -.03, -.028], .075, .012), brass, slide)
	for k in 4: part(WpnKit.plate([0, -.03, .01, -.005, .018, -.005, .008, -.03], .08, .002), gl, slide, Vector3(0, 0, .03 - .032 * k))
	held_core = pivot(Vector3(-.2, -.02, -.25)); part(WpnKit.gem(.03, .045, .045, 5), fire, held_core); held_core.visible = false
	tip = pivot(Vector3(0, .035, -.42), Vector3.ZERO, barrels)
func animate(delta: float) -> void:
	since += delta; var cyc := 1.0 / (rate * haste())
	var u := clampf((since - .12) / maxf(cyc - .16, .1), 0.0, 1.0); var open := smoothstep(0.0, .25, u) * (1.0 - smoothstep(.72, .95, u))
	hinge = open; barrels.rotation_degrees.x = -34.0 * open + sin(t * 1.7) * .3; rig.rotation_degrees += Vector3(24, 0, -14) * open; rig.position.y += .02 * open
	slide.position.z = -.1 + .05 * flash
	cage.rotation += Vector3(.6, 1.4, .3) * delta * (1.0 + heat * 6.0 + charge * 8.0)
	for i in shells.size():
		var s: Dictionary = shells[i]
		if s.on:
			s.v += Vector3(0, -2.6, 0) * delta; s.n.position += s.v * delta; s.n.rotation += Vector3(14, 3, 5) * delta
			if u > .6: s.on = false; s.n.position = Vector3(0, 0, .18); s.n.rotation = Vector3.ZERO
		elif u > .6 or since > 5.0: s.n.position = s.n.position.lerp(Vector3.ZERO, minf(1, delta * 22)); s.n.visible = true
		elif u > .18 and since < 5.0: s.on = true; s.v = Vector3(.3 * (1 if i % 2 else -1), .9 + randf() * .4, .7)
	held_core.visible = alt_cool > alt_time - .12; held_core.position.z -= delta * 3.0
	if not held_core.visible: held_core.position = Vector3(-.2, -.02, -.25)
func tick(_delta: float, fire: bool, _fn: bool, _a: bool, alt_now: bool) -> void:
	if alt_now and alt_cool <= 0.0: _throw()
	if fire and ready_to_fire(): side = 1 - side; since = 0.0; _blast(side)
func _blast(k: int) -> void:
	var n := PELLETS + 4 * (shots() - 1); var d := player.aim_dir(); var b := player.camera.global_basis; tip.position.x = .05 * (1 if k else -1); _place_muzzle()
	for i in n:
		var a := TAU * i / n + k * .4; var r := (.3 + .7 * float(i % 2)) * deg_to_rad(4.4) * player.stats.v("spread"); var dir := (d + b.x * cos(a) * r + b.y * sin(a) * r + b.x * randf_range(-.01, .01)).normalized()
		if i == 0: dir = d
		var q := projectile(dir, 120.0 + randf() * 25.0, power() * .85); q.look = "shard"; q.radius = .32; q.life = .5; q.proc = .25; q.knock = 5.0; q.color = color.lerp(color2, randf() * .7)
		q.on_tick = func(x: Shot, _d: float): x.size = minf(.75, .12 + x.age * 8.0)
		q.size = .12
		if evolved: q.on_end = _pellet_nova
		Shots.fire(q)
	fired(false, 1.8); jolt(.085, 11.0, 5.0 * (1 if k else -1)); FX.shake(.4); FX.ring(muzzle.global_position + d * .5, color, 1.6, .18, d); FX.muzzle(muzzle.global_position, color2, d)
	player.impulse(-d * (14.0 if not player.is_on_floor() else 4.0) + (Game.up * 3.0 if d.dot(Game.up) < -.5 else Vector3.ZERO))          # in the air the gun is an engine
	var near_hit := Combat.ray(player.aim_from(), player.aim_from() + d * 7.0)
	if near_hit.target: Game.hitstop(.05); FX.explosion(near_hit.point, color, 2.0)
## whoever dies by this gun is a star that explodes, and takes the neighbours along
func _pellet_nova(s: Shot, p: Vector3) -> void:
	if randf() < .5: FX.explosion(p, s.color, 1.6)
	Combat.blast(p, 2.2 * area(), make_hit(power() * .4, p, Vector3.UP, 4.0, .1, "fire"))
# ---- star core ----
func _throw() -> void:
	fired(true, .4, "shatter_alt"); jolt(-.03, -4.0, 0, -.02)
	var c := _core(player.aim_from() + player.aim_dir() * 1.2 - player.camera.global_basis.x * .3, player.aim_dir() * 24.0 + Game.up * 5.0 + player.velocity * .6, 1.0); cores.append(c)
func _core(pos: Vector3, v: Vector3, size: float) -> WpnTarget:
	var c := new_target(.75 * size); c.color = color; c.vel = v; world().add_child(c); c.global_position = pos; c.reset_physics_interpolation()
	var fire := WpnMat.make("glow", {"glow": Color(1, .25, .03), "glow2": color2, "flow": 5.0, "energy": 2.4, "hot": .9}, false); var cage_m := WpnMat.make("hull", {"base": Color(.5, .22, .06), "glow": color}, false); var au := WpnMat.make("field", {"glow": color, "glow2": color2, "flow": 3.0}, false)
	part(WpnKit.ball(.3 * size), fire, c.spin); part(WpnKit.ball(.55 * size), au, c.spin)
	for i in 3: part(WpnKit.arc(.4 * size, .46 * size, .07 * size, .03, .47, 24, .015), cage_m, c.spin, Vector3.ZERO, Vector3(0, 60.0 * i, 30 * i))
	c.hit_by = func(h: Hit): _nova.call_deferred(c, h)
	c.ticker = func(d: float): _core_tick(c, d, size)
	return c
func _core_tick(c: WpnTarget, d: float, size: float) -> void:
	c.vel -= Game.up * 26.0 * d; var to := c.global_position + c.vel * d; var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c.global_position, to + c.vel.normalized() * .35 * size, 1)) if c.vel.length() > .05 else {}
	if r: c.vel = c.vel.bounce(r.normal) * .45; to = r.position + r.normal * .36 * size
	c.global_position = to; c.spin.rotate(Vector3(.3, 1, .2).normalized(), d * 7.0); c.spin.scale = Vector3.ONE * (1.0 + .12 * sin(c.age * (8.0 + c.age * 6.0)))
	if c.age > 4.5 * player.stats.v("duration") or (size < 1.0 and c.age > .55 or c.age > 1.6 and c.vel.length() < 4.0): _nova(c, null)
	elif size >= 1.0:
		for e in near(c.global_position, .5): if c.age > .1: _nova(c, null); return
func _nova(c: WpnTarget, h) -> void:
	if not is_instance_valid(c) or c.dead: return
	var p := c.global_position; var small := c.radius < .7; c.die(); cores.erase(c)
	var shot_bonus := 1.6 if h != null else 1.0        # shot on purpose: much stronger
	var r := (4.5 if small else 8.0) * area() * (1.15 if h != null else 1.0); var dmg := power() * (4.0 if small else 9.0) * shot_bonus
	Combat.blast(p, r, make_hit(dmg, p, Vector3.UP, 26.0, .8, "fire"), .5)
	FX.explosion(p, color, r); FX.sphere(p, color2, r, .35); FX.ring(p, color, r * 1.6, .6, Game.up); FX.distort(p, r, .5); FX.shake(.5 if small else .9, p); sfx("shatter_boom", p, 1.3 if small else 1.0)
	if not small: Game.hitstop(.07); FX.punch(.5); FX.light(p, color, 12.0, 30.0, .5)
	rocket_jump(p, r + 2.0, 30.0 if not small else 12.0)
	if evolved and not small:
		for i in 5: _core(p + Game.up * .5, (Vector3(cos(TAU * i / 5), 0, sin(TAU * i / 5)) + Game.up * 1.2) * 11.0, .55)
func _enter_tree() -> void: if not Events.enemy_killed.is_connected(_star): Events.enemy_killed.connect(_star)
func _star(e, h: Hit) -> void:
	if h == null or h.source != id or h.depth > 3 or not is_instance_valid(player): return
	var p: Vector3 = e.center(); var r := 4.5 * area(); var x := make_hit(power() * 3.2, p, Vector3.UP, 14.0, .3, "fire"); x.depth = h.depth + 1; FX.explosion(p, color, r * .8); FX.ring(p, color2, r, .35, Game.up); sfx("shatter_boom", p, 1.5, -6.0)
	(func(): if is_instance_valid(player): Combat.blast(p, r, x, .5)).call_deferred()
