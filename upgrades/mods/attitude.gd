## Heat, blood, money, criticals, style, music, luck.
class meltdown extends Mod:
	var was := false
	func tick(_d: float) -> void:
		var w := p.weapon; var on := w != null and w.overheated
		if on and not was: _go(w)
		was = on and w.overheated
	func _go(w) -> void:
		var k := m.syn.has("reactor")
		m.nova(13.0, m.flat(180.0) * (0.5 + 0.5 * n), id, Color(1, 0.4, 0.05), "fire", 20.0); FX.shake(0.5); FX.explosion(p.center(), Color(1, 0.4, 0.05), 5.0); m.sound("explode_big")
		for e in m.near(p.center(), 13.0): m.burn(e, m.flat(20.0) * n)
		if k: m.zone(p.global_position, p.global_position, 7.0, 4.0, m.flat(40.0), id); m.boom(p.center(), 12.0, m.flat(150.0) * n, id, Color(0.6, 1, 0.2), "fire", 1, 0.5); w.heat = 0.0; w.overheated = false
class hothands extends Mod:
	func tick(_d: float) -> void: m.dyn(id, "damage", p.weapon.heat * 0.45 * n if p.weapon else 0.0)
class vent extends Mod:
	func dash(_pos: Vector3, _d: Vector3) -> void:
		var w := p.weapon
		if w == null or w.heat < 0.1: return
		var d := p.aim_dir(); var c := p.center(); FX.explosion(c + d * 3.0, Color(1, 0.45, 0.1), 2.0 + w.heat * 2.0); m.sound("flame")
		for e in m.near(c, 15.0):
			if (e.center() - c).normalized().dot(d) > 0.6: m.deal(e, m.flat(120.0) * w.heat * (0.5 + 0.5 * n), id, "fire"); m.burn(e, m.flat(15.0) * n)
		w.heat = 0.0; w.overheated = false
class lastlight extends Mod:
	func tick(_d: float) -> void: m.dyn(id, "damage", 0.8 * n * (1.0 - clampf(p.hp / s.v("max_hp"), 0.0, 1.0)))
	func hurt(_a: float, _f: Vector3) -> void:
		if m.syn.has("onehpclub") and p.hp < s.v("max_hp") * 0.3: p.set_deferred("invuln", 1.2)
class redmist extends Mod:
	func tick(_d: float) -> void:
		var k := 0.3 * n if p.hp < s.v("max_hp") * 0.4 else 0.0
		m.dyn(id, "speed", k); m.dyn(id, "fire_rate", k); m.add_dyn(id, "crit_chance", 0.25 if m.syn.has("onehpclub") and p.hp < s.v("max_hp") * 0.3 else 0.0)
class invoice extends Mod:
	var last := -9.0
	func hurt(_a: float, _f: Vector3) -> void:
		if m.now - last > 0.3: last = m.now; m.star_burst(p.center(), 9 + 5 * n, 36.0, m.flat(30.0), id, Color(1, 0.05, 0.2), "shard", 8.0)
class secondwind extends Mod:
	func kill(_e, _h: Hit) -> void: if p.hp < s.v("max_hp") * 0.4: p.heal(3.0 * n)
class goldgun extends Mod:
	func tick(_d: float) -> void: m.dyn(id, "damage", minf(Game.run.credits / 800.0, 1.0) * n)
class makeitrain extends Mod:
	func kill(e, h: Hit) -> void:
		if h.source == "upgrade:makeitrain" and h.depth >= 2: return
		var l0 := Shots.list.size(); m.star_burst(e.center(), 2 + 2 * n, 30.0, m.flat(14.0), id, Color(1, 0.8, 0.1), "disc", 7.0, clampi(h.depth + 1, 1, 2)); m.sound("coin", e.center())
		if m.syn.has("capitalism"): for i in range(l0, Shots.list.size()): Shots.list[i].blast = 3.0
class insurance extends Mod:
	func _init() -> void: prio = 1
	func hurt(_a: float, _f: Vector3) -> void:
		var pay := minf(m.loss * 0.6, Game.run.credits / 2.0)
		if pay < 0.5 or m.deadly: return
		p.hp += pay; m.loss -= pay; Game.add_credits(-int(ceil(pay * 2.0))); m.sound("coin")
class greed extends Mod:
	func clear() -> void: Game.add_credits(mini(80 * n, int(Game.run.credits * 0.15 * n)))
class cascade extends Mod:
	var q: Array = []                # [target, damage, times left, when]
	func hit(t, h: Hit) -> void:
		if h.source == "upgrade:cascade" or not h.crit: return
		if m.syn.has("overkill") and t.dead:
			for e in m.near(t.center(), 18.0, 2, t): FX.beam(t.center(), e.center(), Color(1, 0.1, 0.35), 0.2, 0.2); m.deal(e, m.raw(h, t) * 0.8, "overkill", "", h.depth + 1)
		elif not t.dead and q.size() < 30: q.append([t, m.raw(h, t) * 0.7, 5, m.now + 0.07])
	func tick(_d: float) -> void:
		if q.is_empty(): return
		for x in q:
			if m.now < x[3]: continue
			if x[2] <= 0 or not is_instance_valid(x[0]) or x[0].dead or randf() > 0.35 + 0.15 * n: x[2] = -1; continue
			FX.sphere(x[0].center(), Color(1, 0.15, 0.4), x[0].radius * (1.0 + 0.25 * (5 - x[2])), 0.15); m.sound("crit", x[0].center(), 1.0 + 0.12 * (5 - x[2]))
			m.deal(x[0], x[1], id, "", 3); x[1] *= 0.9; x[2] -= 1; x[3] = m.now + 0.07
		q = q.filter(func(x): return x[2] >= 0)
class beyond extends Mod:
	func tick(_d: float) -> void: m.add_dyn(id, "crit_mult", maxf(0.0, s.v("crit_chance") - 0.4) * 2.5 * n)
class meanstreak extends Mod:
	var c := 0
	func kill(_e, _h: Hit) -> void: c = mini(16, c + 1); m.add_dyn(id, "crit_chance", c * 0.015 * n)
	func hurt(_a: float, _f: Vector3) -> void: c = 0; m.add_dyn(id, "crit_chance", 0.0)
class applause extends Mod:
	func rank(r: int) -> void: p.heal(5.0 * n); m.nova(9.0 + 2.0 * r, m.flat(35.0) * r * (0.5 + 0.5 * n), id, Color(1, 0.3, 0.9)); m.sound("style_up")
class showoff extends Mod:
	func tick(_d: float) -> void: m.dyn(id, "damage", 0.06 * n * Style.rank)
class encore extends Mod:
	var more := 0.0
	func od() -> void: more = 10.0
	func kill(_e, _h: Hit) -> void:
		if Style.active and more > 0.0: var x := minf(more, 0.3 * n); more -= x; Style.time_left = minf(Style.time_left + x, Style.time_total)
class stormshow extends Mod:
	func beat(_i: int) -> void:
		if not Style.active: return
		for e in m.some(3 + 2 * n): var c: Vector3 = e.center(); FX.lightning(c + Game.up * 30.0, c, Color(0.7, 0.8, 1), 0.2); m.deal(e, m.flat(50.0), id, "shock"); m.sound("zap", c)
class metronome extends Mod:
	func tick(_d: float) -> void:
		var f: float = Audio.beat_phase(); m.more_dyn(id, 1.0 + 0.6 * n if f < 0.2 or f > 0.87 else 1.0)
class bassdrop extends Mod:
	var c := 0
	func bar(_i: int) -> void:
		if not m.fighting: return
		c += 1; var big := m.syn.has("dropplanet") and c % 4 == 0
		m.nova(22.0 if big else 14.0, m.flat(50.0) * n * (3.0 if big else 1.0), id, Color(1, 0, 0.7)); m.sound("bass")
		if big:
			FX.shake(0.5)
			for e in m.near(p.center(), 24.0): if not e.flying and not e.is_boss: e.velocity += Game.up * 16.0; e.push += Game.up * 10.0
class jackpot extends Mod:
	func before(_t, h: Hit) -> void:
		if h.depth <= 1 and h.source != "upgrade:burn" and m.lucky(0.02 * n, h): h.damage *= 7.77; h.crit = true; Game.add_credits(7); FX.sphere(h.pos, Color(1, 0.85, 0.2), 2.0, 0.3); m.sound("jackpot", h.pos)
class roulette extends Mod:
	const S := {"damage": "DAMAGE", "fire_rate": "FIRE RATE", "speed": "SPEED", "area": "AREA", "crit_mult": "CRITICALS", "element_damage": "ELEMENTS", "credits": "CREDITS", "proc": "CHANCES"}
	var now_ := ""
	func room(_k: String) -> void:
		if now_ != "": m.dyn(id, now_, 0.0)
		now_ = S.keys().pick_random(); m.dyn(id, now_, 0.5 * n); Events.announce.emit("ROULETTE", "+%d%% %s this room" % [50 * n, S[now_]], Color(1, 0.85, 0.2))
	func first() -> void: room("")
	func taken() -> void: if n > 1: room("")
class mystery extends Mod:
	func taken() -> void: _open.call_deferred()
	func _open() -> void: m.gift(1, 2, "MYSTERY BOX")
