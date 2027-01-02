extends Weapon
## TWIN PULSARS: left, right, left, right. Alt burns the stored heat in one merged beam, which also pushes you (aim down to fly).
var side := 0
var guns: Array[Dictionary] = []
var over := -1.0               ## time in the overload, -1 = off
var fuel := 0.0
var beams: Array[WpnBeam] = []
var _bt := 0.0
var spin := 0.0
var pairs: Array = []          ## evolved: [left shot, right shot, beam]
var pool: Array[WpnBeam] = []
var _pt := 0
func _init() -> void: damage = 11.5; rate = 13.0; heat_per_shot = 0.023; alt_time = 5.0; color2 = Color(1, 0.15, 0.8)

func build() -> void:
	guns.clear()
	var hull := mat("hull", {"base": Color(0.05, 0.07, 0.12), "veins": 0.5, "heat_from": 0.12, "heat_to": 0.6})
	var pale := mat("hull", {"base": Color(0.34, 0.38, 0.46), "edge": 0.5, "heat_from": 0.2, "heat_to": 0.55})
	var gl := mat("glow", {"energy": 1.5}); var pink := mat("glow", {"glow": color2, "energy": 1.4}); var star := mat("glow", {"glow2": color2, "flow": 30.0, "energy": 1.5, "hot": .8}); var aura := mat("field", {"glow2": color2, "flow": 22.0, "energy": 0.9})
	var n := 4 if evolved else 3; var big := 1.25 if evolved else 1.0
	for s in 2:
		var g := pivot(Vector3(0 if s == 1 else -2.0 * _hx(), 0, 0)); var m := 1.0 if s == 1 else -1.0
		part(WpnKit.plate([-.13, .0, -.1, .05, .0, .078, .1, .07, .17, .035, .175, -.01, .1, -.04, .03, -.045, -.0, -.06, -.035, -.15, -.085, -.15, -.07, -.05], .05, .012), hull, g)
		part(WpnKit.plate([-.09, .052, -.02, .088, .1, .08, .2, .045, .1, .058, 0, .06], .064, .006), pale, g)                 # top shell
		for x in [-1.0, 1.0]:
			part(WpnKit.plate([-.16, .035, -.05, .05, .14, .035, .17, .01, .05, -.012, -.06, .0], .014, .005), pale, g, Vector3(.036 * x, 0, 0), Vector3(0, -4 * x, 0))
			part(WpnKit.plate([-.1, .024, .1, .022, .12, .014, -.08, .012], .004, .001), gl, g, Vector3(.0455 * x, 0, 0), Vector3(0, -4 * x, 0))
		part(WpnKit.lathe([.15, .0, .15, .035, .16, .042, .18, .042, .19, .034, .205, .02, .205, 0], 12, false), hull, g, Vector3(0, .012, 0))
		var core := pivot(Vector3(0, .012, -.275), Vector3.ZERO, g)
		var st := part(WpnKit.ball(.034 * big, 24), star, core); part(WpnKit.ball(.058 * big, 24), aura, core)
		var jet := part(WpnKit.lathe([-.13, .0, -.03, .006, .03, .006, .17, .0], 8), gl, core)
		var r1 := part(WpnKit.arc(.07 * big, .081 * big, .016, 0, 1, 40, .003), pale, core); var r2 := part(WpnKit.arc(.056 * big, .063 * big, .012, 0, .8, 32, .003), pink, core)
		var r3: MeshInstance3D = part(WpnKit.arc(.1, .108, .012, 0, .92, 40, .003), gl, core) if evolved else null
		var claws: Array[Node3D] = []
		for i in n:
			var h := pivot(Vector3(0, .012, -.17), Vector3(0, 0, 360.0 * i / n + 90 + (45 if evolved else 0)), g); var c := pivot(Vector3.ZERO, Vector3.ZERO, h)
			part(WpnKit.plate([-.02, .03, .03, .072 * big, .1, .1 * big, .17, .094 * big, .235 + .07 * (big - 1) * 4, .04, .2, .068, .15, .082 * big, .1, .084 * big, .05, .06 * big, .0, .02], .018, .005), pale if i % 2 == 0 else hull, c)
			part(WpnKit.plate([.05, .061 * big, .1, .084 * big, .15, .082 * big, .19, .07, .15, .078 * big, .1, .08 * big], .02, .001), gl, c); claws.append(c)
		part(WpnKit.tube([Vector3(.022 * m, -.03, .03), Vector3(.05 * m, -.045, -.04), Vector3(.045 * m, -.03, -.13), Vector3(.015 * m, -.012, -.17)], .005, 7), pink, g)
		var tp := pivot(Vector3(0, .012, -.46), Vector3.ZERO, g)
		guns.append({"node": g, "star": st, "r1": r1, "r2": r2, "r3": r3, "claws": claws, "tip": tp, "kick": 0.0, "core": core, "jet": jet})
	tip = guns[1].tip
	if beams.is_empty():
		for i in 3: var b := WpnBeam.new(); add_child(b); beams.append(b)
func in_left_hand() -> bool: return true
func _gun(s: int) -> Dictionary: return guns[1 if free_hand() > .25 else s]      ## while the left hand is busy the right gun fires for both
func _hx() -> float: return player.hand.position.x if player and player.hand else 0.28

func animate(delta: float) -> void:
	spin += delta * (2.0 + heat * 22.0 + (40.0 if over >= 0.0 else 0.0)); var mg := 0.0
	if over >= 0.0: mg = smoothstep(0.0, 0.22, over) * (1.0 - smoothstep(1.0, 1.15, over))
	for s in 2:
		var g: Dictionary = guns[s]; var m := 1.0 if s == 1 else -1.0; var h := _hx()
		g.kick = maxf(0.0, g.kick - delta * 9.0); var k: float = g.kick * g.kick
		var base := Vector3(0.0 if s == 1 else -2.0 * h, 0, 0); var mid := Vector3(-h, 0.045, 0.02) + Vector3(cos(spin * .5), sin(spin * .5), 0) * m * .1
		g.node.position = base.lerp(mid, mg) + Vector3(0, .012 * k, .07 * k + .02 * sin(t * 1.3 + s * 2) * .15)
		g.node.rotation_degrees = Vector3(7.0 * k, lerpf(3.5 * m, 0.0, mg), lerpf(-8.0 * m, rad_to_deg(spin * .5) * .0 + 90.0 * m, mg))
		if s == 0: var fr := smoothstep(0.0, 1.0, free_hand()); g.node.position += PlayerView.GUN_DOWN * fr; g.node.rotation_degrees.x -= 50.0 * fr
		g.r1.rotation = Vector3(spin, spin * .6, 0); g.r2.rotation = Vector3(-spin * .7, 0, spin * 1.3)
		if g.r3: g.r3.rotation = Vector3(spin * .4, spin * .9, 0)
		g.star.scale = Vector3.ONE * (1.0 + .5 * k + .06 * sin(t * 20) + mg * .5); g.jet.scale = Vector3(1, 1, 1) * (1.0 + k * 1.2 + mg)
		for c in g.claws: c.rotation_degrees.x = 9.0 * k + 12.0 * mg + heat * 5.0 + sin(t * 2.0) * .8
	if over > 0.22 and over < 1.05: _draw_beam()
	else: for b in beams: b.visible = false

func tick(delta: float, fire: bool, _fn: bool, _a: bool, alt_now: bool) -> void:
	_threads()
	if over >= 0.0: _overload(delta); return
	if alt_now and alt_cool <= 0.0:
		over = 0.0; _bt = 0.0; fuel = heat; fired(true, 0.3, "pulse_charge"); return
	if fire and ready_to_fire():
		if evolved: _pair()
		else: _one(side); side = 1 - side
func _one(s: int) -> void:
	var g := _gun(s); tip = g.tip; _place_muzzle(); g.kick = 1.0; var n := shots()
	for i in n: _bolt(spread_dir(0.5, i, n), 1.0)
	fired(false, 0.35); jolt(0.006, .3, .8 if s == 1 else -.8)
func _bolt(dir: Vector3, mult: float) -> Shot:
	var q := projectile(dir, 130.0, power() * mult); q.look = "bolt"; q.size = 1.1 if evolved else .9; q.radius = .3; q.proc = .4; q.knock = 1.5; q.life = 2.5
	if side == 0: q.color = color.lerp(color2, .25)
	var full := q.size; q.size = .15; q.on_tick = func(x: Shot, _d: float): x.size = minf(full, .15 + x.age * 9.0)      # thin at the muzzle: never a white wall in front of the eyes
	return Shots.fire(q)
func _pair() -> void:          ## both hands at once, linked by a blade of light
	side = 1 - side; var n := shots(); var b := player.camera.global_basis; var ang := randf() * .5 - .25
	for i in n:
		var d := spread_dir(0.3, i, n); var two := []
		for s in 2:
			var g := _gun(s); tip = g.tip; _place_muzzle(); g.kick = 1.0; var q := _bolt(d, .85); q.pos += (b.x.rotated(d, ang) * (1.0 if s == 1 else -1.0)) * .5; q.off = muzzle.global_position - q.pos
			q.vel += b.x.rotated(d, ang) * (1.0 if s == 1 else -1.0) * 5.0; q.color = color if s == 1 else color2; q.pierce += 1; two.append(q)
		if pairs.size() < 24:
			var w: WpnBeam = pool.pop_back() if pool else null
			if w == null: w = WpnBeam.new(); add_child(w)
			pairs.append([two[0], two[1], w, []])
	fired(false, 0.5); cool *= 1.5; jolt(.012, .6)
func _threads() -> void:
	_pt += 1
	for i in range(pairs.size() - 1, -1, -1):
		var p: Array = pairs[i]; var a: Shot = p[0]; var b: Shot = p[1]
		if a.dead or b.dead or a.age > 1.1: p[2].visible = false; pool.append(p[2]); pairs.remove_at(i); continue
		p[2].top_level = true; p[2].line(a.pos, b.pos, color.lerp(color2, .5), .5, null, .25)
		if (_pt + i) % 2: continue
		var back := a.vel * .034
		for e in Game.enemies:
			if not alive(e) or e in p[3]: continue
			var c: Vector3 = e.center(); var m := (a.pos + b.pos) * .5
			if c.distance_squared_to(m) > 120.0: continue
			if Geometry3D.get_closest_point_to_segment(c, a.pos, b.pos).distance_to(c) < e.radius + .5 or Geometry3D.get_closest_point_to_segment(c, m, m - back).distance_to(c) < e.radius + .3:
				p[3].append(e); var h := make_hit(power() * .9, c, a.vel.normalized(), 2.0, .3, "shock"); Combat.damage(e, h); FX.lightning(a.pos, c, color2, .12)
func background(_d: float) -> void: _threads()
func unequipped() -> void: over = -1.0
func equipped() -> void: over = -1.0

func _overload(delta: float) -> void:
	over += delta
	if over < .22: return
	if over > 1.05:
		if over > 1.15: over = -1.0; heat = 0.0; overheated = false
		return
	tip = guns[1].tip; _bt -= delta; var d := player.aim_dir(); heat = maxf(0.0, fuel * (1.05 - over) / .83); _idle = 0.0
	if not player.is_on_floor(): player.impulse(-d * 46.0 * delta)
	if _bt <= 0.0:
		_bt += .07; var w := (.5 + .6 * fuel) * area(); var n := shots(); var h := make_hit(power() * (1.0 + 2.0 * fuel) * (1.5 if evolved else 1.0) * (1.0 + .5 * (n - 1)), Vector3.ZERO, d, 6.0, .4)
		var a := player.aim_from(); var end: Vector3 = wall(a, d, 200.0)
		for e in on_line(a, end, w):
			var x := make_hit(h.damage, e.center(), d, 5.0, .4); Combat.damage(e, x); FX.hit_spark(e.center() - d * e.radius, -d, x)
		FX.impact(end, -d, color); player.recoil(.5); FX.shake(.12); flash = 1.0
		if fmod(over, .21) < .07: sfx("pulse_alt", null, 1.0 + over * .3)
func _draw_beam() -> void:
	var a := (screen_point(_gun(0).tip) + screen_point(guns[1].tip)) * .5; var d := player.aim_dir(); var e := wall(player.aim_from(), d, 200.0); var w := (.5 + .6 * fuel) * area() * (1.3 if evolved else 1.0)
	beams[0].line(a, e, color, w * 2.4 * (1.0 + .15 * sin(t * 60)), null, 0.0, 1.1)
	beams[1].line(a, e, color2, w * 1.0, null, w * 1.6, .9); beams[2].line(a, e, color, w * .8, null, w * 2.0, .9)
