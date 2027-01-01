## Bullets with opinions. They work from hits, so that they also fit weapons without projectiles.
class split extends Mod:
	func hit(t, h: Hit) -> void:
		if h.depth > 0 or not m.lucky(1.0, h): return
		var o = Combat.nearest_enemy(t.center(), 30.0, [t]); var to: Vector3 = (o.center() - t.center()).normalized() * 2.0 if o else h.dir
		for i in 1 + n:
			var d := (to + Vector3(randf_range(-1, 1), randf_range(-0.3, 1), randf_range(-1, 1)) * 0.8).normalized()
			var b := m.shoot(t.center() + d * (t.radius + 0.2), d * 55.0, m.raw(h, t) * 0.3, id, Color(0.3, 1, 0.8), "shard", 12.0, 1, h.element)
			if b: b.life = 1.2; if not t.dead: b.hit_list.append(t)
class boomerang extends Mod:
	func hit(t, h: Hit) -> void:
		if h.depth > 0 or not m.lucky(1.0, h): return
		var d: Vector3 = p.center() - t.center(); var b := m.shoot(t.center() + d.normalized() * (t.radius + 0.3), d.normalized() * 60.0, m.raw(h, t) * 0.45 * (0.6 + 0.4 * n), id, Color(0.2, 0.9, 1), "ring", 0.0, 1, h.element)
		if b == null: return
		b.pierce = 1 + 2 * n; b.radius = 0.6; b.life = 1.6; b.size = 1.3; b.homing = 9.0; b.target = Combat.nearest_enemy(p.center(), 40.0, [t]); if not t.dead: b.hit_list.append(t)
		if m.syn.has("fractalloop"):
			b.on_hit = func(q: Shot, v, pos: Vector3, _nn):
				if v and is_instance_valid(m): var c := m.shoot(pos + Game.up, Game.up * 30.0, q.damage * 0.5, "fractalloop", Color(0.2, 1, 0.8), "shard", 7.0, 2); if c: c.life = 1.5
class holding extends Mod:
	var l: Array = []
	func volley(w, _alt: bool, shots: Array) -> void:
		if l.size() >= 10 + 8 * n or not m.lucky(0.2): return
		var b := m.shoot(p.center(), Vector3.UP * 0.01, (shots[0].damage if shots else w.power()) * (0.8 + 0.2 * n), id, w.color, "star", 0.0, 1)
		if b: b.life = 8.0; b.trail = false; b.radius = 0.5; b.pierce = 1; b.data["t"] = 3.0; l.append(b)
	func tick(d: float) -> void:
		if l.is_empty(): return
		var i := 0
		for b: Shot in l:
			i += 1; b.data.t -= d
			if b.data.t > 0.0:
				var a := m.now * 4.0 + i * TAU / maxf(6.0, l.size()); var want := p.center() + Vector3(cos(a) * 3.2, 0.5 * sin(a * 2.0 + i), sin(a) * 3.2)
				b.vel = (want - b.pos) * 14.0
			else:
				var t = Combat.nearest_enemy(b.pos, 70.0); b.trail = true; b.pierce = 0; b.target = t; b.homing = 9.0; b.vel = ((t.center() - b.pos).normalized() if t else p.aim_dir()) * 65.0
		l = l.filter(func(b): return b.data.t > 0.0 and not b.dead)
	func room(_k: String) -> void: l.clear()
class pinball extends Mod:
	func shot(b: Shot) -> void:
		var old := b.on_hit; var k := 0.4 * n
		b.on_hit = func(q: Shot, v, pos: Vector3, nn: Vector3):
			if old.is_valid(): old.call(q, v, pos, nn)
			if v == null and q.bounce > 0 and not q.dead and q.damage < b.data.get("base", INF) * 6.0:
				if not q.data.has("base"): q.data["base"] = q.damage
				q.damage *= 1.0 + k; q.age = minf(q.age, q.life * 0.5); q.target = Combat.nearest_enemy(pos + nn, 45.0); if q.target: q.homing = maxf(q.homing, 11.0)
class snowball extends Mod:
	func before(t, h: Hit) -> void:
		if h.depth == 0 and is_instance_valid(t): h.damage *= 1.0 + minf(t.center().distance_to(p.center()) * 0.015, 0.9) * n
class holeround extends Mod:
	var c := 0.0
	func hit(t, h: Hit) -> void:
		if h.depth > 0: return
		c += h.proc * s.v("proc")
		if c >= 30.0: c = 0.0; m.hole(t.center() + Game.up, 8.0 + n, 2.0, m.flat(35.0) * (0.5 + 0.5 * n), id)
