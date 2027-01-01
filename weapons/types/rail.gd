extends Weapon
## SPIKE OF GOD: hold to charge, release. Released in the short moment after the bell: a perfect shot. Alt: prisms that bounce the line.
var full_t := 0.0              ## time since full charge
var rings: Array[Node3D] = []
var rails: Array[Node3D] = []
var spike: Node3D
var wings: Array[Node3D] = []
var halo: Node3D
var spin := 0.0
var open := 0.0
var prisms: Array = []
var stock := 3.0
var ammo: Array[Node3D] = []
var rifts: Array = []          ## evolved: lines that stay [a, b, time, beam, tick]
const PERFECT := .22
func _init() -> void: damage = 62.0; rate = 3.0; heat_per_shot = .16; alt_time = .22; color2 = Color(1, .72, .2); cool_rate = .3

func build() -> void:
	rings.clear(); rails.clear(); wings.clear(); ammo.clear()
	var white := mat("hull", {"base": Color(.62, .66, .74), "glow": color2, "edge": .7, "gloss": 1.1, "heat_from": .3, "heat_to": .9}); var dark := mat("hull", {"base": Color(.035, .04, .07), "glow": color, "edge": .5, "heat_from": .3, "heat_to": 1.0}); var gold := mat("hull", {"base": Color(.7, .42, .08), "glow": color2, "gloss": 1.5, "edge": .3})
	var gl := mat("glow", {"glow": Color(.55, .8, 1), "energy": 1.8}); var gg := mat("glow", {"glow": color2, "energy": 1.6}); var cry := mat("prism", {"glow": Color(.6, .85, 1)})
	part(WpnKit.plate([-.24, .015, -.2, .05, -.06, .06, .08, .05, .2, .03, .2, -.02, .06, -.04, .0, -.045, -.02, -.15, -.07, -.155, -.065, -.05, -.18, -.05, -.25, -.075], .045, .01), white)
	part(WpnKit.plate([-.15, .035, -.05, .045, .1, .035, .1, -.005, -.1, -.01], .056, .006), dark)
	part(WpnKit.plate([-.13, .025, .08, .022, .08, .016, -.13, .019], .0585, .001), gl)
	for s in [1.0, -1.0]:                # two long rails, above and below
		var r := pivot(Vector3(0, .01, -.15), Vector3(0, 0, 0 if s > 0 else 180)); var q := pivot(Vector3.ZERO, Vector3.ZERO, r); rails.append(q)
		part(WpnKit.plate([-.03, .012, .0, .045, .12, .05, .45, .034, .78, .02, .86, .009, .74, .008, .1, .014], .026, .006), white, q)
		part(WpnKit.plate([.05, .0095, .1, .0145, .72, .0085, .72, .006, .05, .006], .012, .001), gl, q)
		for k in 4: part(WpnKit.plate([.1, .045, .13, .07 - .006 * k, .15, .065 - .006 * k, .17, .042], .008, .002), gold, q, Vector3(0, -.002 * k, -.12 * k))
	spike = pivot(Vector3(0, .01, -.12)); part(WpnKit.gem(.0125, .84, .1, 4), cry, spike); part(WpnKit.lathe([0, .003, .75, .002], 6), gl, spike)
	var nr := 4 if evolved else 3
	for i in nr:
		var p := pivot(Vector3(0, .01, -.3 - .14 * i)); rings.append(p); var r0 := .078 - .012 * i + (.02 if evolved else .0)
		for k in 3: part(WpnKit.arc(r0, r0 + .009, .016, k / 3.0 + .03, (k + 1) / 3.0 - .03, 12, .003), gold, p); part(WpnKit.arc(r0 - .003, r0, .008, k / 3.0 + .06, (k + 1) / 3.0 - .06, 10, .001), gg, p)
	halo = pivot(Vector3(0, .03, -.13)); ; part(WpnKit.torus(.085, .0025, 40), gg, halo)
	for k in (16 if evolved else 10): part(WpnKit.gem(.004, .045 if k % 2 else .025, .004, 4), gold, halo, Vector3(0, .093, 0).rotated(Vector3.BACK, TAU * k / (16.0 if evolved else 10.0)), Vector3.ZERO).basis = Basis(Vector3.BACK, TAU * k / (16.0 if evolved else 10.0)) * Basis(Vector3.RIGHT, PI / 2)
	for s in [1.0, -1.0]:
		for k in (3 if evolved else 2):
			var w := pivot(Vector3(.022 * s, .02 - .018 * k, -.02 + .03 * k), Vector3(0, 0, 0)); wings.append(w); part(WpnKit.plate([.1, .0, .06, .022, -.08, .02, -.2 + .03 * k, .055 - .01 * k, -.12, .0, .0, -.012], .007, .002), white if k != 1 else gold, w, Vector3(.012 * s, 0, 0), Vector3(0, 0, -62 * s - 24 * s * k))
	for i in 3: var g := pivot(Vector3(-.045, .035, -.03 - .035 * i)); part(WpnKit.gem(.011, .02, .02, 4), cry, g, Vector3.ZERO, Vector3(90, 0, 0)); ammo.append(g)
	tip = pivot(Vector3(0, .01, -1.0)); rest_rot = Vector3(1.5, 3.0, 0)
func animate(delta: float) -> void:
	open = lerpf(open, charge, minf(1, delta * 14)); spin += delta * (.7 + 26.0 * charge * charge + 8.0 * flash)
	for i in rings.size():
		var p := rings[i]; p.rotation = Vector3(sin(t * 1.1 + i) * .35 * (1 - open), cos(t * .9 + i * 2) * .35 * (1 - open), spin * (1 if i % 2 else -1)); p.position.z = lerpf(-.3 - .14 * i, -.34 - .17 * i, open) + .05 * flash; p.scale = Vector3.ONE * (1.0 + .25 * flash + .12 * open)
	for q in rails: q.position.y = .012 * open + .02 * flash; q.rotation_degrees.x = 1.2 * open + 2.0 * flash
	spike.position.z = -.12 + .09 * open - .16 * flash; spike.rotation.z = spin * .5; halo.rotation.z = -spin * .3; halo.scale = Vector3.ONE * (1.0 + .5 * open + .6 * flash)
	for i in wings.size(): wings[i].rotation_degrees.z = (1 if i < wings.size() / 2 else -1) * (16.0 * open + 22.0 * flash + sin(t * 1.5 + i) * 2.0)
	for i in 3: ammo[i].visible = stock >= i + 1; ammo[i].rotation.y = t * 2.0 + i; ammo[i].position.y = .035 + .004 * sin(t * 2 + i)

func tick(delta: float, fire: bool, _fn: bool, alt: bool, _an: bool) -> void:
	_rift(delta); stock = minf(3.0, stock + delta * .5 * haste())
	if alt and alt_cool <= 0.0 and stock >= 1.0: stock -= 1.0; _toss()
	if fire and cool <= 0.0 and not overheated:
		var before := charge; charge = minf(1.0, charge + delta * 1.25 * haste()); _idle = 0.0
		if int(charge * 5) != int(before * 5) and charge < 1.0: sfx("rail_charge", null, .7 + charge * .8)
		if charge >= 1.0:
			if full_t == 0.0: sfx("rail_ready"); flash = .6
			full_t += delta
			if full_t > 2.5: _shoot()
	elif charge > 0.0:
		if charge > .12: _shoot()
		else: charge = 0.0
func background(delta: float) -> void: charge = 0.0; full_t = 0.0; _rift(delta); stock = minf(3.0, stock + delta * .5)
func _shoot() -> void:
	var perfect := charge >= 1.0 and full_t <= PERFECT; var c := charge; var d := player.aim_dir(); var a := player.aim_from(); charge = 0.0; full_t = 0.0
	var h := make_hit(power() * (.18 + .82 * pow(c, 1.6)) * (1.35 if perfect else 1.0), a, d, 10.0 + 20.0 * c, 1.0); h.crit = perfect
	var n := shots()
	for i in n: _line(a, (d if n == 1 else spread_dir(0.0, i, n)), h, screen_point(tip), c, [])
	fired(false, .7 + 2.0 * c, "rail"); jolt(.05 + .1 * c, 6.0 + 9.0 * c); FX.shake(.2 + .5 * c); FX.ring(muzzle.global_position, color2, 1.2, .25, d)
	if c >= 1.0: Game.hitstop(.06 if not perfect else .1); player.impulse(-d * 6.0)
	if perfect: sfx("rail_perfect"); FX.flash(color, .25, .15); FX.punch(.5); Style.add(12.0, "PERFECT CHARGE")
## One straight piece. Prisms near the line catch it and send it on
func _line(a: Vector3, d: Vector3, h: Hit, look_from: Vector3, c: float, used: Array) -> void:
	var end := wall(a, d, 400.0); var best = null; var bd := 1e9
	for p in prisms:
		if not is_instance_valid(p) or p.dead or p in used: continue
		var q := Geometry3D.get_closest_point_to_segment(p.global_position, a, end); var l := q.distance_to(a)
		if q.distance_to(p.global_position) < 1.5 and l < bd and l > .1: best = p; bd = l
	if best: end = best.global_position
	var fin := Combat.shoot(a, (end - a).normalized(), h, a.distance_to(end), 60, .45 * area())
	if best == null and fin.distance_to(a) < end.distance_to(a) - 2.0: end = fin
	var w := .12 + .5 * c * c; var par := world()
	WpnBeam.burst(par, look_from, end, color, w * 1.7, .35 + .25 * c); WpnBeam.burst(par, look_from, end, color2, w, .5, .5 * c); FX.beam(look_from, end, color, w * .5, .2)
	var len := look_from.distance_to(end)
	for i in mini(6, int(len / 9.0)): FX.ring(look_from + (end - look_from).normalized() * (4.0 + i * 9.0), color2, 1.0 + c * 1.2, .35, d)
	if evolved:
		var cnt := 0
		for e in on_line(a, end, .6):
			if cnt < 8: cnt += 1; _smite(e.center(), h.damage * .5, cnt * .05)
		if c > .6 and rifts.size() < 6: var b := WpnBeam.new(); par.add_child(b); b.line(a + d * 2.0, end, color2, .5, null, .15); rifts.append([a, end, 2.2, b, 0.0])
	if best: _bounce(best, h, c, used + [best])
	else: FX.explosion(end, color, 1.0 + 1.5 * c)
func _bounce(p: WpnTarget, h: Hit, c: float, used: Array) -> void:
	var at := p.global_position; p.die(); prisms.erase(p); FX.sphere(at, color2, 2.0, .3); sfx("rail_alt", at, 1.0 + .15 * used.size()); Game.hitstop(.04)
	var h2 := make_hit(h.damage * 1.4, at, h.dir, h.knock, 1.0); h2.crit = h.crit; var to = null; var bd := 70.0
	for q in prisms:
		if is_instance_valid(q) and not q.dead and not q in used and q.global_position.distance_to(at) < bd and Combat.sees(at, q.global_position): bd = q.global_position.distance_to(at); to = q.global_position
	var targets := [to] if to != null else []
	if to == null:          # the last prism splits to up to three victims, big ones first
		var l := Game.enemies.filter(func(e): return alive(e) and e.center().distance_to(at) < 80.0 and Combat.sees(at, e.center())); l.sort_custom(func(x, y): return x.hp > y.hp)
		for e in l.slice(0, 2 + (1 if evolved else 0)): targets.append(e.center())
	Style.add(10.0 * used.size(), "REFRACTION x%d" % used.size())
	for g in targets: _line(at, (g - at).normalized(), h2, at, c, used)
func _smite(pos: Vector3, dmg: float, wait: float) -> void:
	await get_tree().create_timer(.12 + wait, false).timeout
	if not is_inside_tree() or not is_instance_valid(player): return
	var top := pos + Game.up * 45.0; WpnBeam.burst(world(), top, pos - Game.up * 2.0, color2, 1.5, .45); FX.explosion(pos, color2, 2.5); sfx("rail_smite", pos); Combat.blast(pos, 2.5 * area(), make_hit(dmg, pos, -Game.up, 8.0, .3), .4)
func _rift(delta: float) -> void:
	for i in range(rifts.size() - 1, -1, -1):
		var r: Array = rifts[i]; r[2] -= delta; r[4] -= delta
		if not is_instance_valid(r[3]): rifts.remove_at(i); continue
		if r[2] <= 0.0: r[3].queue_free(); rifts.remove_at(i); continue
		r[3].set_instance_shader_parameter("fade", minf(1.0, r[2]))
		if r[4] <= 0.0:
			r[4] = .2
			for e in on_line(r[0], r[1], .5): Combat.damage(e, make_hit(power() * .12, e.center(), Vector3.UP, 0.0, .1))

# ---- prisms ----
func _toss() -> void:
	fired(true, .15, "rail_toss"); jolt(-.01, -2.0, 4.0)
	var p := new_target(.9); p.color = color2; world().add_child(p); p.global_position = player.aim_from() + player.aim_dir() * 1.5 - player.camera.global_basis.x * .3; p.reset_physics_interpolation()
	p.vel = player.aim_dir() * 22.0 + Game.up * 9.0 + player.velocity * .7
	part(WpnKit.gem(.34, .5, .5, 4), WpnMat.make("prism", {"glow": color2, "energy": 1.3}, false), p.spin, Vector3.ZERO, Vector3(90, 0, 0)); part(WpnKit.torus(.62, .025, 32), WpnMat.make("glow", {"glow": color2, "energy": 1.6}, false), p.spin, Vector3.ZERO, Vector3(90, 0, 0))
	prisms.append(p)
	if prisms.size() > 6: var o = prisms.pop_front(); if is_instance_valid(o): o.die()
	p.ticker = func(d: float):
		p.vel = p.vel.lerp(Vector3.ZERO, minf(1, d * 2.2)) if p.age > .25 else p.vel - Game.up * 14.0 * d
		var to := p.global_position + p.vel * d; var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position, to, 1)) if p.vel.length() > .05 else {}
		if r: p.vel = p.vel.bounce(r.normal) * .5
		else: p.global_position = to
		p.spin.rotate_y(d * 9.0); p.spin.rotation.x = sin(p.age * 3.0) * .4
		if p.age > 7.0 * player.stats.v("duration"): prisms.erase(p); FX.hit_spark(p.global_position, Game.up, null); p.die()
	p.hit_by = func(h: Hit):         # other weapons: a small, free ricochet
		if h.source == "rail" or h.depth > 0 or p.age < .05: return
		var e = Combat.nearest_enemy(p.global_position, 50.0, [], true)
		if e: var x := make_hit(h.damage * 1.5, e.center(), (e.center() - p.global_position).normalized(), 6.0, .4); x.depth = 1; FX.beam(p.global_position, e.center(), color2, .15, .2); Combat.damage(e, x)
