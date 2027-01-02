extends Weapon
## SPIKE OF GOD: each shot goes through everything and leaves a nail; the third nail calls the lightning. Alt: hold, one great spike.
var rings: Array[Node3D] = []
var rails: Array[Node3D] = []
var spike: Node3D
var wings: Array[Node3D] = []
var halo: Node3D
var spin := 0.0
var open := 0.0
var stock := 3.0
var ammo: Array[Node3D] = []
var rifts: Array = []          ## evolved: lines that stay [a, b, time, beam, tick]
func _init() -> void: damage = 64.0; rate = 2.2; heat_per_shot = .07; alt_time = 3.0; color2 = Color(1, .72, .2); cool_rate = .3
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
	_rift(delta); stock = 3.0 * (1.0 - alt_cool / alt_time)
	if charge > 0.0 or alt and alt_cool <= 0.0:          # the great spike: hold, it leaves by itself when it is full
		var before := charge; charge = minf(1.0, charge + delta * 1.5 * haste())
		if int(charge * 5) != int(before * 5): sfx("rail_charge", null, .7 + charge * .8)
		if charge >= 1.0 or not alt: _great()
		return
	if fire and ready_to_fire(): _spike()
func background(delta: float) -> void: charge = 0.0; _rift(delta)
func _line(a: Vector3, d: Vector3, h: Hit, look_from: Vector3, c: float) -> void:
	var end := wall(a, d, 400.0); var l := on_line(a, end, .5 * area()); var fin := Combat.shoot(a, d, h, a.distance_to(end), 60, (.3 + .7 * c) * area())
	if fin.distance_to(a) < end.distance_to(a) - 2.0: end = fin
	var w := .12 + .5 * c * c; var par := world()
	WpnBeam.burst(par, look_from, end, color, w * 1.7, .3 + .25 * c); WpnBeam.burst(par, look_from, end, color2, w, .45, .5 * c); FX.beam(look_from, end, color, w * .5, .2); FX.explosion(end, color, 1.0 + 1.5 * c)
	for i in mini(5, int(look_from.distance_to(end) / 9.0)): FX.ring(look_from + d * (4.0 + i * 9.0), color2, 1.0 + c * 1.2, .3, d)
	for e in l: _nail(e, 1)
	if evolved and rifts.size() < 6: var b := WpnBeam.new(); par.add_child(b); b.line(a + d * 2.0, end, color2, .5, null, .15); rifts.append([a, end, 2.2, b, 0.0])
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
func _spike() -> void:
	var d := player.aim_dir(); var a := player.aim_from(); var n := shots(); var h := make_hit(power(), a, d, 12.0, 1.0)
	for i in n: _line(a, d if n == 1 else spread_dir(0.0, i, n), h, screen_point(tip), .45)
	fired(false, 1.1, "rail"); jolt(.085, 9.0); FX.shake(.25); FX.ring(muzzle.global_position, color2, 1.2, .25, d)
func _great() -> void:
	var c := charge; charge = 0.0; var d := player.aim_dir(); var a := player.aim_from(); var h := make_hit(power() * (1.0 + 2.4 * c), a, d, 34.0, 1.0); h.crit = c >= 1.0
	_line(a, d, h, screen_point(tip), .5 + .9 * c); fired(true, 3.0, "rail"); jolt(.16, 16.0); FX.shake(.8); FX.flash(color, .25, .15); FX.punch(.5); sfx("rail_perfect"); Game.hitstop(.08); player.impulse(-d * 9.0)
	for e in on_line(a, wall(a, d, 400.0), 1.2): _nail(e, 3)
## One straight line through everything. Whoever it goes through keeps a nail; three nails call the lightning
func _nail(e, n: int) -> void:
	if not alive(e): return
	var k: int = e.get_meta("nails", 0) + n; var need := 2 if evolved else 3
	if k >= need: k = 0; _smite(e.center(), power() * 1.7, 0.0)
	e.set_meta("nails", k)
