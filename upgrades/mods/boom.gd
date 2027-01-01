## Explosions that bring friends.
class volatile extends Mod:
	func kill(e, h: Hit) -> void:
		if h.depth <= 2 and m.lucky(0.1 + 0.2 * n): m.boom(e.center(), 5.0 + e.radius, e.max_hp * 0.35 / maxf(1.0, s.v("damage")) + m.flat(10.0), id, Color(1, 0.35, 0.05), "", h.depth + 1, 0.06)
class cluster extends Mod:
	func boom(pos: Vector3, _r: float, dmg: float, color: Color, depth: int, from: String) -> void:
		if from == "upgrade:cluster" or from == id or depth > 1: return
		for i in 2 + n:
			var b := m.shoot(pos + Game.up * 0.5, Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(5, 13) + Game.up * randf_range(8, 15), dmg * 0.25, id, color, "orb", 0.0, 2)
			if b: b.drop = 30.0; b.blast = 3.0; b.life = 1.6
class aftershock extends Mod:
	func boom(pos: Vector3, r: float, dmg: float, color: Color, depth: int, from: String) -> void:
		if from != id and depth <= 1: m.boom(pos, r * 1.15 / s.v("area"), dmg * (0.25 + 0.25 * n), id, color.lerp(Color(0.7, 0.2, 1), 0.5), "", 2, 0.4)
class rocketround extends Mod:
	var c := 0
	func fire(w, _alt: bool) -> void:
		c += 1
		if c < 9: return
		c = 0; var b := m.shoot(p.aim_from() + p.aim_dir(), p.aim_dir() * 60.0, m.flat(60.0) * (0.6 + 0.4 * n), id, Color(1, 0.5, 0.1), "rocket", 2.5)
		if b: b.blast = 5.0; b.accel = 60.0; b.size = 1.6; b.off = w.muzzle.global_position - b.pos; m._hook_blast(b); m.sound("rocket")
class sticky extends Mod:
	func hit(t, h: Hit) -> void:
		if h.crit and h.depth <= 1 and m.lucky(1.0, h): m.boom(h.pos if h.pos else t.center(), 5.0, m.raw(h, t) * 0.9 * (0.5 + 0.5 * n), id, Color(1, 0.2, 0.5), "", h.depth + 1, 1.0)
class chainletter extends Mod:
	var c := 0
	var last := -9.0
	func size_up() -> float: return 1.0 + (minf(0.06 * c * n, 0.3 + 0.3 * n) if m.now - last < 2.0 else 0.0)
	func boom(_pos: Vector3, _r: float, _dmg: float, _c: Color, _depth: int, _from: String) -> void:
		c = c + 1 if m.now - last < 2.0 else 0; last = m.now
