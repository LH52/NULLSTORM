## Parry, slam, melee.
class interest extends Mod:
	func parry(pos: Vector3, _c: int) -> void:
		var k := 0
		for b: Shot in Shots.list.duplicate():
			if b.source != "parry" or b.dead or b.data.has("paid") or k > 10: continue
			b.data["paid"] = true; k += 1
			for i in 2 * n: m.copy(b, b.pos, b.vel.rotated(Game.up, 0.14 * (i - n + 0.5)), 0.5, id)
		if k == 0: m.star_burst(pos, 2 * n, 60.0, m.flat(40.0), id, Color(1, 0.9, 0.3), "orb", 5.0)
class nope extends Mod:
	func parry(pos: Vector3, _c: int) -> void:
		m.nova(11.0, m.flat(110.0) * (0.5 + 0.5 * n), id, Color(1, 0.95, 0.4), "shock", 20.0, pos)
		for e in m.near(pos, 11.0): e.add_status("freeze", 0.8, 0.8); e.add_status("shock", 3.0, 1.0)
class riposte extends Mod:
	var t := 0.0
	func parry(_p: Vector3, _c: int) -> void: t = 5.0
	func tick(d: float) -> void: t -= d; m.dyn(id, "damage", 0.45 * n if t > 0.0 else 0.0)
class guardian extends Mod:
	var cool := 0.0
	func tick(d: float) -> void: cool -= d
	func foeshot(b: Shot, d: float) -> void:
		if cool > 0.0 or d > 3.2 or not b.parryable or b.vel.dot(p.center() - b.pos) < 0.0: return
		cool = 6.0 / n; _go.call_deferred()
	func _go() -> void:
		var c := Shots.reflect(p.center(), 6.0, p.aim_dir(), 4.0); m.sound("parry"); FX.sphere(p.center(), Color(1, 0.9, 0.3), 2.5, 0.25)
		if c > 0: Game.run.parries += c; Events.player_parried.emit(p.center(), c)
class tectonic extends Mod:
	func slam(pos: Vector3, power: float) -> void:
		for i in 1 + n: p.get_tree().create_timer(0.22 * (i + 1), false).timeout.connect(_wave.bind(pos, 9.0 + 4.5 * i, m.room, clampf(power, 0.7, 2.0)))
	func _wave(pos: Vector3, r: float, room: int, k: float) -> void:
		if is_instance_valid(m) and room == m.room: m.nova(r, m.flat(34.0) * k * s.v("slam_damage"), id, Color(1, 0.5, 0.1), "", 14.0, pos); m.sound("explode_small", pos, 0.6)
class gravedigger extends Mod:
	func kill(_e, h: Hit) -> void:
		if h.source == "slam" or h.source == "melee" or h.source in ["upgrade:tectonic", "upgrade:knuckle"]: p.dash_charges = minf(s.v("dashes"), p.dash_charges + 1.0); p.heal(4.0 * n)
class knuckle extends Mod:
	func hit(t, h: Hit) -> void:
		if h.source == "melee": m.boom(t.center(), 5.0, m.flat(70.0) * (0.5 + 0.5 * n) * s.v("melee_damage"), id, Color(1, 0.3, 0.6), "", 1, 0.0, 16.0)
class homerun extends Mod:
	var l: Array = []                 # [enemy, time left, already hit]
	func hit(t, h: Hit) -> void:
		if h.source != "melee" or t.is_boss: return
		t.push = (p.aim_dir() + Game.up * 0.25).normalized() * 65.0
		if not t.dead: l.append([t, 0.8, [t]])
		else: var b := m.shoot(t.center(), p.aim_dir() * 60.0, m.flat(60.0) * n, id, t.color, "star", 2.0); if b: b.size = 2.5; b.radius = 1.2; b.pierce = 9
	func tick(d: float) -> void:
		if l.is_empty(): return
		for x in l:
			x[1] -= d
			if not is_instance_valid(x[0]) or x[0].dead: x[1] = 0.0; continue
			for o in m.near(x[0].center(), x[0].radius + 1.0):
				if o in x[2]: continue
				x[2].append(o); m.deal(o, m.flat(60.0) * n, id, "", 1, true, x[0].push.limit_length(20.0)); m.deal(x[0], m.flat(60.0) * n, id, "", 1, true); m.sound("punch", o.center()); FX.shake(0.15); if not is_instance_valid(x[0]) or x[0].dead: break
		l = l.filter(func(x): return x[1] > 0.0)
class execute extends Mod:
	func hit(t, h: Hit) -> void:
		if (h.source == "melee" or h.source == "slam") and not t.is_boss and not t.dead and t.hp < t.max_hp * (0.2 + 0.1 * n): FX.sphere(t.center(), Color(1, 0, 0.2), 2.5, 0.3); m.sound("execute", t.center()); m.deal(t, t.hp * 50.0, id, "", h.depth + 1)
