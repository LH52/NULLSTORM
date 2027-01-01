## The passives of the six cores. Class names start with core_.
class core_vanguard extends Mod:
	var c := 0
	var t := 0.0
	func kill(_e, _h: Hit) -> void: c = mini(10, c + 1); t = 4.0
	func tick(d: float) -> void:
		t -= d
		if t <= 0.0 and c > 0: c -= 1; t = 0.4
		m.dyn(id, "damage", 0.025 * c); m.dyn(id, "speed", 0.015 * c)
class core_berserk extends Mod:
	func tick(_d: float) -> void: m.more_dyn(id, 1.5 if p.hp < s.v("max_hp") * 0.5 else 1.0)
	func kill(e, h: Hit) -> void:
		if h.source == "melee" or h.source == "slam": p.heal(8.0); m.boom(e.center(), 5.0, m.flat(40.0), id, Color(1, 0.1, 0.15), "", 1)
class core_chrono extends Mod:
	func kill(_e, _h: Hit) -> void: p.gain_focus(0.05)
	func tick(_d: float) -> void: m.more_dyn(id, 1.3 if p.focusing else 1.0)
class core_graviton extends Mod:
	var c := 0
	func kill(e, h: Hit) -> void:
		if h.source == "upgrade:core_graviton": return
		c += 1
		if c >= 10: c = 0; m.hole(e.center() + Game.up, 10.0, 2.5, m.flat(35.0), id)
	func slam(pos: Vector3, _p: float) -> void: m.hole(pos + Game.up * 2.0, 10.0, 0.7, m.flat(25.0), id)
class core_oracle extends Mod:
	var chosen = null
	var t := 0.0
	func before(t_, h: Hit) -> void:
		if chosen != null and is_instance_valid(chosen) and t_ == chosen: h.crit = true
	func hit(_t, h: Hit) -> void:
		if h.crit and h.depth == 0: p.gain_focus(0.004)
	func kill(e, _h: Hit) -> void:
		if e == chosen: chosen = null; s.add("crit_mult", 0.03); m.sound("mark", e.center()); FX.ring(e.center(), Color(1, 0.9, 0.3), 6.0, 0.4, Game.up)
	func tick(d: float) -> void:
		t -= d
		if not is_instance_valid(chosen) or chosen.dead:
			chosen = null
			if t <= 0.0: t = 0.4; chosen = Combat.nearest_enemy(p.center() + p.aim_dir() * 15.0, 80.0)
		elif t <= 0.0: t = 0.35; FX.ring(chosen.center(), Color(1, 0.85, 0.2), chosen.radius * 1.9, 0.4, (p.center() - chosen.center()).normalized()); FX.beam(chosen.center() + Game.up * (chosen.radius + 1.0), chosen.center() + Game.up * (chosen.radius + 5.0), Color(1, 0.85, 0.2), 0.12, 0.4)
class core_glitch extends Mod:
	const S := ["damage", "fire_rate", "speed", "area", "crit_mult", "element_damage"]
	var a := ""
	var b := ""
	func room(_k: String) -> void:
		if a != "": m.dyn(id, a, 0.0); m.dyn(id, b, 0.0)
		var l := S.duplicate(); l.shuffle(); a = l[0]; b = l[1]; m.dyn(id, a, 0.6); m.dyn(id, b, -0.2); FX.glitch(0.6, 0.4)
		if m.room % 2 == 0: m.gift.call_deferred(0, 1, "GL1TCH")
		else: Events.announce.emit("GL1TCH", "+60%% %s, -20%% %s" % [a.replace("_", " "), b.replace("_", " ")], Color(0.3, 1, 0.5))
