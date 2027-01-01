## Gravity and time.
class tinyhole extends Mod:
	func kill(e, h: Hit) -> void:
		if h.source != "upgrade:tinyhole" and m.lucky(0.04 + 0.06 * n): m.hole(e.center() + Game.up, 9.0 + n, 2.5, m.flat(40.0), id)
class liftoff extends Mod:
	func hit(t, h: Hit) -> void:
		if h.depth == 0 and not t.is_boss and not t.flying and t.is_on_floor() and m.lucky(0.1 + 0.1 * n, h): t.velocity += Game.up * 15.0; t.push += Game.up * 12.0
	func before(t, h: Hit) -> void:
		if is_instance_valid(t) and (t.flying or not t.is_on_floor()): h.damage *= 1.0 + 0.35 * n
class lens extends Mod:
	func foeshot(b: Shot, d: float) -> void:
		if d > 9.0 or not b.parryable: return
		var away := (b.pos - p.center()).normalized(); var sp := b.vel.length()
		if sp > 1.0: b.vel = (b.vel + away * sp * (1.0 - d / 9.0) * 0.09 * (0.5 + 0.5 * n)).normalized() * sp
class nottoday extends Mod:
	var l: Array = []
	func foeshot(b: Shot, d: float) -> void:
		if not p.focusing or d > 20.0 or b.data.has("held") or l.size() > 200: return
		b.data["held"] = b.vel; b.vel = b.vel.normalized() * 0.01; b.life += 30.0; b.homing = 0.0; b.accel = 0.0; b.drop = 0.0; b.on_tick = Callable(); b.color = b.color.lerp(Color(0.6, 0.9, 1), 0.6); l.append(b)
	func focus(on: bool) -> void:
		if on or l.is_empty(): return
		var foes := m.some(12); var k := 0; m.sound("parry"); FX.ring(p.center(), Color(0.6, 0.9, 1), 20.0, 0.4, Game.up)
		for b: Shot in l:
			if b.dead: continue
			k += 1; var t = foes[k % foes.size()] if foes else null
			var d: Vector3 = (t.center() - b.pos).normalized() if t else -b.data.held.normalized()
			b.friendly = true; b.data["up"] = true; b.source = "upgrade:nottoday"; b.damage = b.damage * 3.0 * n; b.depth = 1; b.vel = d * 75.0; b.target = t; b.homing = 6.0; b.age = 0.0; b.life = 4.0; b.color = Color(1, 0.9, 0.3); b.on_hit = Callable(); b.on_end = Callable()
			if m.syn.has("nou"): for i in 2: m.copy(b, b.pos, d.rotated(Game.up, 0.2 * (i * 2 - 1)) * 75.0, 0.7, "nou")
		l.clear()
	func room(_k: String) -> void: l.clear()
class stolen extends Mod:
	func kill(_e, _h: Hit) -> void: p.gain_focus(0.06 * n)
	func tick(_d: float) -> void: m.dyn(id, "damage", 0.2 * n if p.focusing else 0.0)
class ctrlz extends Mod:
	var path: Array = []
	var t := 0.0
	var used := -1
	func _init() -> void: prio = 5
	func tick(d: float) -> void:
		t -= d
		if t <= 0.0: t = 0.1; path.append([p.global_position, p.hp]); if path.size() > 30: path.pop_front()
	func hurt(_a: float, _f: Vector3) -> void:
		if p.hp > 0.0 or used == m.room or path.is_empty(): return
		used = m.room; p.hp = minf(s.v("max_hp"), maxf(path[0][1], 40.0)); p.invuln = 2.0
		FX.glitch(1.0, 0.6); FX.flash(Color(0.4, 0.8, 1), 0.7, 0.5); m.sound("rewind"); Events.announce.emit("CTRL+Z", "That did not happen", Color(0.4, 0.8, 1))
		_back.call_deferred(path[0][0])
	func _back(pos: Vector3) -> void: p.velocity = Vector3.ZERO; p.global_position = pos; p.reset_physics_interpolation(); Shots.clear_enemy(pos, 15.0); path.clear()
	func room(_k: String) -> void: path.clear()
class graze extends Mod:
	var c := 0
	var t := 0.0
	func foeshot(b: Shot, d: float) -> void:
		if d > 2.6 or b.data.has("grazed") or b.data.has("held"): return
		b.data["grazed"] = true; c = mini(8, c + 1); t = 4.0; p.gain_focus(0.03 * n); Style.add(4.0, "GRAZE"); m.sound("graze", null, 1.0 + 0.06 * c)
	func tick(d: float) -> void:
		t -= d
		if t <= 0.0: c = 0
		m.dyn(id, "damage", 0.05 * c * n)
class borrowed extends Mod:
	var l: Array = []
	func volley(w, _alt: bool, shots: Array) -> void:
		if not p.focusing or l.size() > 90: return
		if shots.is_empty():
			var b := m.shoot(p.aim_from() + p.aim_dir() * 1.5 + Vector3(randf_range(-1, 1), randf_range(-0.6, 0.8), randf_range(-1, 1)), p.aim_dir(), w.power() * 0.5, id, w.color, "bolt"); if b: shots = [b]
		for b: Shot in shots:
			b.data["go"] = maxf(60.0, b.vel.length()); b.pos += b.vel.normalized() * randf_range(0.5, 2.5) + p.global_basis.x * randf_range(-1.5, 1.5) + Game.up * randf_range(-0.5, 1.2); b.off = Vector3.ZERO
			b.data["h"] = [b.homing, b.accel, b.drop]; b.vel = b.vel.normalized() * 0.01; b.homing = 0.0; b.accel = 0.0; b.drop = 0.0; b.life += 30.0; l.append(b)
	func focus(on: bool) -> void:
		if on or l.is_empty(): return
		var at := m.aim_point(90.0); m.sound("release"); FX.shake(0.3)
		for b: Shot in l:
			if b.dead: continue
			b.vel = (at - b.pos).normalized() * b.data.go * 1.3; b.damage *= 1.0 + 0.7 * n; b.homing = maxf(b.data.h[0], 1.5); b.accel = b.data.h[1]; b.drop = b.data.h[2]; b.age = 0.0; b.life -= 30.0
		l.clear()
	func room(_k: String) -> void: l.clear()
