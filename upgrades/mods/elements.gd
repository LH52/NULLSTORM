## Burn, chill, shock, void, and what happens when they meet.
class ignite extends Mod:
	func hit(t, h: Hit) -> void:
		if m.lucky(0.3, h): m.burn(t, m.raw(h, t) * 0.4 * (0.5 + 0.5 * n), 3.0)
class frost extends Mod:
	func hit(t, h: Hit) -> void:
		if m.lucky(0.17 + 0.08 * n, h): m.chill(t)
class shatter extends Mod:
	func kill(e, h: Hit) -> void:
		if h.depth > 2 or not m.chilled(e): return
		var c: Vector3 = e.center(); FX.sphere(c, Color(0.7, 0.95, 1), 3.0, 0.3); m.sound("glass", c)
		m.star_burst(c, 7 + 3 * n, 42.0, m.flat(22.0), id, Color(0.6, 0.95, 1), "shard", 3.0, h.depth + 1, "ice")
class livewire extends Mod:
	func hit(t, h: Hit) -> void:
		if h.element == "shock" and h.depth > 0: return        # lightning does not make lightning
		if m.lucky(0.14 + 0.06 * n, h): m.chain(t.center(), t, 3, m.raw(h, t) * 0.45 * (0.7 + 0.3 * n), id, h.depth + 1)
class voidmark extends Mod:
	func hit(t, h: Hit) -> void:
		if h.source == "upgrade:voidmark": return
		t.add_status("mark", 4.0, 0.12 * n)
		if not m.lucky(1.0, h): return
		var c: int = t.get_meta("marks", 0) + 1
		if c >= 5:
			c = 0; FX.sphere(t.center(), Color(0.6, 0.1, 1), t.radius * 2.2, 0.35); m.sound("void", t.center())
			m.deal(t, maxf(m.raw(h, t), m.flat(11.0)) * 2.5 * n, id, "void", h.depth + 1)
		t.set_meta("marks", c)
class steam extends Mod:
	func tick(_d: float) -> void:
		for e in Game.enemies:
			if not is_instance_valid(e) or e.dead or e.status.size() < 2 or not m.burning(e) or not m.chilled(e) or m.now < e.get_meta("steam", 0.0): continue
			e.set_meta("steam", m.now + 1.0)
			if not m.syn.has("frostfire"): e.status.erase("burn"); e.status.erase("freeze")
			m.boom(e.center(), 6.0, m.flat(110.0) * (0.5 + 0.5 * n), id, Color(0.8, 0.9, 1)); m.sound("steam", e.center())
	func before(t, h: Hit) -> void:
		if h.source == "upgrade:burn" and m.syn.has("frostfire") and is_instance_valid(t) and m.chilled(t): h.damage *= 2.0
class plasma extends Mod:
	func arc(t, dmg: float, depth: int) -> void:
		if not is_instance_valid(t) or t.dead: return
		if not m.burning(t): m.burn(t, dmg * 0.4)
		else: m.boom(t.center(), 4.0, dmg * 0.8 * n, id, Color(0.9, 0.5, 1), "fire", depth + 1)
class superconduct extends Mod:
	func arc(t, _dmg: float, _depth: int) -> void: if m.lucky(0.35): m.chill(t)      # the rest is in Effects.chain
class wildfire extends Mod:
	func kill(e, _h: Hit) -> void:
		if not m.burning(e): return
		var fire: float = e.status.burn.power; var c: Vector3 = e.center()
		for o in m.near(c, 14.0, 1 + 2 * n, e): FX.beam(c, o.center(), Color(1, 0.4, 0.05), 0.15, 0.25); o.add_status("burn", 3.0, maxf(0.0, fire - (o.status.burn.power if m.burning(o) else 0.0)))
class prism extends Mod:
	const E := ["fire", "ice", "shock", "void"]
	func shot(b: Shot) -> void:
		if b.element == "": b.element = E.pick_random(); b.color = {"fire": Color(1, 0.4, 0.05), "ice": Color(0.5, 0.95, 1), "shock": Color(1, 1, 0.3), "void": Color(0.65, 0.2, 1)}[b.element]
	func before(_t, h: Hit) -> void:
		if h.depth == 0 and h.element == "": h.element = E.pick_random(); h.damage *= s.v("element_damage")
	func hit(t, h: Hit) -> void:
		if h.depth > 0 or not m.lucky(0.2, h): return
		match h.element:
			"fire": m.burn(t, m.raw(h, t) * 0.4)
			"ice": m.chill(t)
			"shock": t.add_status("shock", 3.0, 1.0)
			"void": t.add_status("mark", 4.0, 0.12)
class entropy extends Mod:
	func before(t, h: Hit) -> void:
		if is_instance_valid(t) and t.status: h.damage *= 1.0 + 0.15 * n * t.status.size()
	func hit(t, h: Hit) -> void:
		if not m.syn.has("periodic") or t.status.size() < 3 or m.now < t.get_meta("periodic", 0.0): return
		t.set_meta("periodic", m.now + 2.0); m.boom(t.center(), 6.0, m.flat(200.0), "periodic", Color(0.9, 0.9, 1), "void", h.depth + 1)
