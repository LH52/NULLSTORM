## Clones, moons and things that fight for you.
const GHOST := Color(0.35, 0.75, 1)
class echo extends Mod:
	var path: Array = []           # ring of [pos, dir]
	var k := 0
	var tape: Array = []           # [time, pos, dir, power, color, shots]
	var acc := 0.0
	func volley(w, _alt: bool, shots: Array) -> void:
		if tape.size() > 120: return
		var l := []
		for b: Shot in shots.slice(0, 8): l.append([b, b.vel])
		tape.append([m.now, p.aim_from(), p.aim_dir(), w.power(), w.color, l, 0])
	func tick(_d: float) -> void:
		if path.size() < 181: path.append([p.center(), p.aim_dir()])
		else: path[k] = [p.center(), p.aim_dir()]
		k = (k + 1) % 181
		var two := m.syn.has("paradox")
		for x in tape:
			if two and x[6] == 0 and m.now - x[0] >= 1.5: x[6] = 1; _play(x)
			if m.now - x[0] >= 3.0: x[6] = 2; _play(x)
		if tape and tape[0][6] == 2: tape = tape.filter(func(x): return x[6] < 2)
	func _play(x: Array) -> void:
		var part := 0.25 + 0.2 * n; var aim: Vector3 = x[2]
		var t = Combat.nearest_enemy(x[1] + aim * 18.0, 26.0)      # the ghost is a better shot than you
		if t: aim = (t.center() - x[1]).normalized()
		if x[5]:
			for q in x[5]: var b := m.copy(q[0], x[1] + aim * 0.7, aim * q[1].length(), part, id); if b: b.color = GHOST
		else: var b := m.shoot(x[1] + aim * 0.7, aim * 120.0, x[3] * part, id, GHOST, "bolt", 2.0); if b: b.radius = 0.35
		FX.muzzle(x[1] + aim * 0.6, GHOST, aim)
	func draw(_d: float) -> void:
		if path.size() < 181: return
		_ghost(path[k])
		if m.syn.has("paradox"): _ghost(path[(k + 90) % 181])
	func _ghost(x: Array) -> void: m.allies.you.put(x[0], UpCrowd.look(x[1] - Game.up * x[1].dot(Game.up) * 0.7), GHOST)
	func room(_k: String) -> void: path.clear(); k = 0; tape.clear()
class moon extends Mod:
	const COLORS := [Color(0.6, 0.8, 1), Color(1, 0.5, 0.2), Color(0.5, 1, 0.5), Color(1, 0.3, 0.7), Color(1, 0.85, 0.3), Color(0.5, 0.4, 1), Color(0.2, 1, 0.9), Color(1, 0.25, 0.2)]
	var ang := 0.0
	var cools := {}
	var laser := 0.0
	var turn := 0
	func count() -> int: return mini(16, m.n("moon") + (8 if m.has("solarsystem") else 0)) if id == "moon" or not m.has("moon") else 0
	func size() -> float: return (0.75 if id == "moon" else 0.65) * (1.9 if m.syn.has("accretion") else 1.0)
	func spin() -> float: return 4.4 if m.has("tidal") else 2.2
	func at(c: Vector3, i: int, a: float) -> Vector3:
		var ringn := i % 3; var r: float = [4.0, 6.5, 9.5][ringn]; var cn := count(); var per := int(ceil((cn - ringn) / 3.0)); var w := a * (1.0 - ringn * 0.22) * (1.0 if ringn != 1 else -1.0) + TAU * int(i / 3.0) / maxf(1.0, per) + ringn
		var tilt: float = [0.08, 0.35, -0.2][ringn]
		return c + Vector3(cos(w) * r, sin(w) * r * tilt, sin(w) * r)
	func tick(d: float) -> void:
		var c := count(); if c == 0: return
		ang += spin() * d; turn += 1
		var pc := p.center(); var r := size()
		for i in c:
			var pos := at(pc, i, ang)
			for e in Game.enemies.duplicate():
				if not is_instance_valid(e) or e.dead or absf(e.global_position.x - pos.x) > 6.0: continue
				var key: int = e.get_instance_id() * 32 + i
				if e.center().distance_to(pos) < e.radius + r + 0.3 and m.now > cools.get(key, 0.0):
					cools[key] = m.now + 0.45; _smash(e, pos)
			if turn % c == i and Swarm.count() > 0: var h := Hit.make(m.flat(34.0), "upgrade:moon", pos); h.depth = 2; Swarm.blast(pos, r + 0.7, h)
		if cools.size() > 300: cools.clear()
		if m.has("tidal") and turn % 3 == 0:
			for b: Shot in Shots.list:
				if b.friendly or b.dead or b.pos.distance_to(pc) > 9.0: continue
				for i in c: if at(pc, i, ang).distance_to(b.pos) < r + 0.9: b.dead = true; FX.hit_spark(b.pos, Game.up, null); break
		if m.has("deathstar"):
			laser -= d
			if laser <= 0.0:
				laser = 2.0 / (c * m.n("deathstar")); var i := randi() % c; var pos := at(pc, i, ang); var t = Combat.nearest_enemy(pos, 45.0)
				if t: FX.beam(pos, t.center(), Color(0.3, 1, 0.4), 0.16, 0.18); m.sound("laser", pos); m.deal(t, m.flat(45.0), "deathstar", "", 1, true)
	func _smash(e, pos: Vector3) -> void:
		if m.has("solarsystem"): m.boom(pos, 4.0, m.flat(45.0), "solarsystem", COLORS.pick_random(), "", 2)
		if m.syn.has("accretion") and randf() < 0.04: m.hole(pos, 7.0, 1.6, m.flat(30.0), "accretion")
		m.sound("moon_hit", pos); FX.impact(pos, (pos - e.center()).normalized(), Color(0.7, 0.85, 1))
		m.deal(e, m.flat(34.0), "moon", "", 1, false, (e.center() - p.center()).normalized() * 9.0)
	func draw(_d: float) -> void:
		var c := count(); if c == 0: return
		var e := m.eye(); var a := ang + spin() * (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second
		for i in c: m.allies.planets.put(at(e, i, a) - Game.up * 0.8, Basis(Vector3(0.3, 1, 0).normalized(), m.now * (1.0 + i * 0.3)).scaled(Vector3.ONE * size() * (0.48 + 0.09 * (i * 7 % 5))), COLORS[i % 8])
class solarsystem extends moon:
	pass                            # without the little moon it runs the same engine itself
class turncoat extends Mod:
	func kill(e, h: Hit) -> void:
		if h.depth <= 3 and not m.has("necrostorm") and m.lucky(0.05 + 0.1 * n): m.allies.add("ghost", e.center(), 10.0 * (2.0 if m.syn.has("cult") else 1.0), Color(0.5, 0.9, 1)); m.sound("ghost", e.center())
class virus extends Mod:
	var sick := {}                  # enemy -> end time
	var spark := 0.0
	func hit(t, h: Hit) -> void:
		if t.is_boss or sick.has(t) or sick.size() >= 12 or not m.lucky(0.02 + 0.02 * n, h): return
		sick[t] = m.now + 7.0 * s.v("duration"); FX.sphere(t.center(), Color(0.4, 1, 0.3), t.radius * 2.0, 0.4); m.sound("glitch", t.center())
	func tick(d: float) -> void:
		if sick.is_empty(): return
		spark -= d; var show := spark <= 0.0
		if show: spark = 0.5
		for e in sick.keys():
			if not is_instance_valid(e) or e.dead or m.now > sick[e]: sick.erase(e); continue
			if show:                                        # also bites its neighbours, for those that do not shoot
				FX.ring(e.center() + Game.up * (e.radius + 0.5), Color(0.4, 1, 0.3), e.radius + 0.3, 0.5, Game.up)
				var o = Combat.nearest_enemy(e.center(), 9.0, [e]); if o: FX.lightning(e.center(), o.center(), Color(0.4, 1, 0.3), 0.15); m.deal(o, m.flat(22.0) * n, id, "", 2)
		var l := Shots.list; var i := l.size() - 1
		while i >= 0 and l[i].age < 0.03:
			var b: Shot = l[i]; i -= 1
			if b.friendly or b.dead or b.owner_node == null or not is_instance_valid(b.owner_node) or not sick.has(b.owner_node): continue
			var t = Combat.nearest_enemy(b.pos, 50.0, [b.owner_node]); if t == null: continue
			b.friendly = true; b.data["up"] = true; b.source = "upgrade:virus"; b.damage = m.flat(30.0) * n; b.depth = 2; b.color = Color(0.4, 1, 0.3); b.target = t; b.homing = 5.0; b.vel = (t.center() - b.pos).normalized() * maxf(30.0, b.vel.length()); b.hit_list.append(b.owner_node); b.on_hit = Callable(); b.on_end = Callable(); b.on_tick = Callable()
class pets extends Mod:
	func kill(e, _h: Hit) -> void: m.allies.add("pet", e.center(), 9999.0, Color(0.7, 1, 0.15), 14 * n)
	func mite(pos: Vector3, _h: Hit) -> void: if randf() < 0.1: m.allies.add("pet", pos, 9999.0, Color(0.7, 1, 0.15), 14 * n)
	func first() -> void: for i in 4: m.allies.add("pet", p.center(), 9999.0, Color(0.7, 1, 0.15))
class wingman extends Mod:
	func taken() -> void: m.allies.add("drone", p.center(), 9999.0, Color(0.3, 0.9, 1))
