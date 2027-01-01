## Movement turned into damage.
const VOLT := Color(0.55, 0.2, 1)
class blackdash extends Mod:
	var t := 0.0
	var last := Vector3.ZERO
	func dash(pos: Vector3, _d: Vector3) -> void: t = 0.35; last = pos + Game.up * 0.8; m.sound("zap")
	func tick(d: float) -> void:
		if t <= 0.0: return
		t -= d; var c := p.center()
		if c.distance_to(last) > 3.5 or (t <= 0.0 and c.distance_to(last) > 0.5):
			m.zone(last, c, 1.8, 3.0, m.flat(96.0) * (0.5 + 0.5 * n), "blackdash", "bolt")
			if m.syn.has("teslacoffin"): m.chain(c, null, 3, m.flat(24.0) * n, "teslacoffin", 1, 18.0, VOLT)
			last = c
class kinetic extends Mod:
	func tick(_d: float) -> void: m.dyn(id, "damage", minf(p.velocity.length(), 70.0) * 0.013 * n)
class inherit extends Mod:
	func shot(b: Shot) -> void:
		b.vel += p.velocity
	func before(t, h: Hit) -> void:
		if h.depth > 0 or not is_instance_valid(t): return
		h.damage *= 1.0 + clampf(p.velocity.dot((t.center() - p.center()).normalized()) / 30.0, 0.0, 1.0) * 0.5 * n
class wallcharge extends Mod:
	var c := 0.0
	var on := false
	var spark := 0.0
	func wall(x: bool) -> void:
		if x: on = true
		elif on: _go()
	func tick(d: float) -> void:
		if not on: return
		c = minf(c + d, 3.0); spark -= d
		if spark <= 0.0: spark = 0.12; FX.lightning(p.center(), p.center() + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * (1.0 + c), Color(0.4, 0.8, 1), 0.1)
		if p.is_on_floor(): _go()
	func _go() -> void:
		on = false
		if c > 0.25: m.nova(8.0 + c * 3.0, m.flat(70.0) * c * (0.6 + 0.4 * n), id, Color(0.4, 0.8, 1), "shock"); m.sound("explode_small"); m.chain(p.center(), null, 2 + n, m.flat(30.0) * c, id)
		c = 0.0
class crater extends Mod:
	func land(v: float) -> void:
		if v < 9.0: return
		var k := clampf(v / 14.0, 1.0, 3.0) * (3.0 if m.syn.has("asteroid") else 1.0)
		m.nova(5.0 + minf(v * 0.12, 5.0) + n, m.flat(40.0) * k * (0.5 + 0.5 * n), id, Color(1, 0.6, 0.15)); FX.shake(minf(0.1 + v * 0.008, 0.5)); m.sound("explode_small", null, 0.7)
		if m.syn.has("asteroid"): m.zone(p.global_position, p.global_position + p.velocity.limit_length(3.0), 5.0, 3.0, m.flat(40.0), id)
class hotsoles extends Mod:
	var last := Vector3.INF
	func tick(_d: float) -> void:
		if not p.sliding: last = Vector3.INF; return
		if last == Vector3.INF: last = p.global_position
		elif last.distance_to(p.global_position) > 3.0: m.zone(last, p.global_position, 1.6, 2.5, m.flat(30.0) * (0.5 + 0.5 * n), id); last = p.global_position
class decoy extends Mod:
	var l: Array = []
	func dash(pos: Vector3, d: Vector3) -> void:
		if l.size() < 6: l.append([pos + Game.up * 0.95, d, 1.0])
	func tick(d: float) -> void:
		if l.is_empty(): return
		for x in l:
			x[2] -= d
			if x[2] <= 0.0: m.boom(x[0], 6.0, m.flat(75.0) * (0.5 + 0.5 * n), id, Color(0.3, 1, 1))
		l = l.filter(func(x): return x[2] > 0.0)
	func draw(_d: float) -> void:
		for x in l: m.allies.you.put(x[0], UpCrowd.look(x[1]).scaled(Vector3.ONE * (1.0 + 0.12 * sin(x[2] * 40.0) * (1.0 - x[2]))), Color(0.3, 1, 1).lerp(Color(1, 0.3, 0.1), 1.0 - x[2]))
	func room(_k: String) -> void: l.clear()
class harpoon extends Mod:
	func hook(pos: Vector3, _t) -> void:
		m.hole(pos, 11.0, 0.6, m.flat(20.0), id, _end)
	func _end(pos: Vector3) -> void: m.boom(pos, 6.5, m.flat(90.0) * (0.5 + 0.5 * n), id, Color(0.7, 0.3, 1))
class airtime extends Mod:
	var t := 0.0
	func tick(d: float) -> void:
		t = maxf(0.0, t - d * 12.0) if p.is_on_floor() else minf(5.0, t + d)
		m.dyn(id, "damage", t * 0.09 * n)
class phase extends Mod:
	var t := 0.0
	var seen: Array = []
	func dash(_pos: Vector3, _d: Vector3) -> void: t = 0.3; seen.clear()
	func tick(d: float) -> void:
		if t <= 0.0: return
		t -= d
		for e in m.near(p.center(), 2.0):
			if e in seen: continue
			if seen.is_empty(): p.dash_charges = minf(p.dash_charges + 1.0, s.v("dashes"))
			seen.append(e); m.deal(e, m.flat(85.0) * n, id, "", 1, true, p.velocity.normalized() * 10.0); FX.sphere(e.center(), Color(0.2, 1, 1), 2.0, 0.25); m.sound("glass", e.center())
class bunny extends Mod:
	func jump(_k: String) -> void: m.star_burst(p.center(), 4 + 2 * n, 26.0, m.flat(14.0), id, Color(1, 0.5, 0.9)); m.sound("star")
class redline extends Mod:
	func tick(_d: float) -> void:
		var on := p.velocity.length() > 24.0
		m.dyn(id, "fire_rate", 0.35 if on else 0.0)
		if on and p.weapon: p.weapon.heat = minf(p.weapon.heat, 0.3)
class sonic extends Mod:
	var cool := 0.0
	var armed := true
	func tick(d: float) -> void:
		cool -= d; var v := p.velocity.length()
		if v < 21.0: armed = true
		if v < 26.0 or cool > 0.0 or not (armed or m.syn.has("machten")): return
		armed = false; cool = 0.7 if m.syn.has("machten") else 2.0
		m.nova(12.0, m.flat(90.0) * (0.4 + 0.6 * n), id, Color(0.8, 1, 1), "", 18.0); FX.distort(p.center(), 10.0, 0.4); FX.shake(0.25); m.sound("sonic")
