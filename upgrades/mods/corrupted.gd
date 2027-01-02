## Huge power, real price.
class upsidedown extends Mod:
	var t := 9.0
	var back := 0.0
	func tick(d: float) -> void:
		if back > 0.0:
			back -= d
			if back <= 0.0: _flip()
			return
		if not m.fighting: return
		t -= d
		if t <= 0.0: t = 9.5; back = 1.5; _flip(); m.sound("gravity_flip")
	func _flip() -> void: Game.flip_gravity(); FX.glitch(0.4, 0.3); FX.ring(p.center(), Color(0.8, 0.2, 1), 12.0, 0.5, Game.up)
	func _stop() -> void: if back > 0.0: back = 0.0; _flip()
	func clear() -> void: _stop()
	func room(_k: String) -> void: back = 0.0; t = 9.0            # main already put gravity back
	func gone() -> void: if back > 0.0: Game.up = Vector3.UP
class hyperhell extends Mod:
	func spawn(e) -> void: if not e.is_boss: e.speed *= 1.4
class friendlyfire extends Mod:
	func size_up() -> float: return 2.5
	func shot(b: Shot) -> void: if b.blast > 0.0: b.damage *= 2.5
	func boom(pos: Vector3, r: float, _dmg: float, _c: Color, _depth: int, _from: String) -> void:
		var d := p.center().distance_to(pos)
		if d < minf(r, 9.0) and p.can_be_hit(): p.impulse((p.center() - pos).normalized() * 9.0 + Game.up * 3.0); p.hurt(7.0 * (1.2 - d / 9.0), pos, "FRIENDLY FIRE")
class bloodammo extends Mod:
	var t := 0.0
	func fire(_w, _a: bool) -> void: t = 0.25
	func tick(d: float) -> void: if t > 0.0: t -= d; m.bleed(4.0 * d, "BLOOD FOR BULLETS")
class skulldice extends Mod:
	func _init() -> void: prio = -5
	func before(_t, h: Hit) -> void: if h.depth == 0: h.damage *= randf() * 4.0
	func hurt(_a: float, _f: Vector3) -> void:
		if not m.deadly: var x := m.loss * (1.0 - randf() * 2.5); p.hp = minf(s.v("max_hp"), p.hp + x); m.loss -= x
class hunted extends Mod:
	var paid := -1
	var prey: Array = []
	func wave(_i: int) -> void: _spawn.call_deferred()
	func _spawn() -> void:
		if not is_instance_valid(Game.arena) or not Game.playing(): return
		var pool := EnemyDB.LIST.keys().filter(func(k): return EnemyDB.LIST[k].weight > 0.0 and EnemyDB.LIST[k].from <= Game.depth() + 2.0)
		if pool.is_empty(): return
		var k: String = pool.pick_random(); var e := EnemyDB.make(k); Elites.apply(e); e.credits *= 2; e.position = Game.arena.spawn_point(EnemyDB.LIST[k].kind); Game.arena.add_child(e); e.reset_physics_interpolation(); prey.append(e)
		Events.announce.emit("HUNTER", "It knows your name", Color(1, 0.05, 0.3))
	func kill(e, _h: Hit) -> void:
		if not e in prey: return
		prey.erase(e)
		if paid != m.room: paid = m.room; m.gift.call_deferred(1, 1, "BOUNTY")
	func room(_k: String) -> void: prey.clear()
class halflife extends Mod:
	var c := 0
	func room(_k: String) -> void: c += 1; s.pct("damage", 0.14); s.mul("max_hp", 0.95); p.hp = minf(p.hp, s.v("max_hp"))
class payday extends Mod:
	var t := 1.0
	func first() -> void: Game.add_credits(400)
	func tick(d: float) -> void:
		if not m.fighting: return
		t -= d
		if t > 0.0: return
		t = 1.0
		if Game.run.credits >= 3: Game.add_credits(-3)
		else: m.bleed(3.0, "PAYDAY LOAN", true)
class bleedall extends Mod:
	func tick(d: float) -> void: if m.fighting: m.bleed(2.5 * d, "EVERYTHING BLEEDS")
	func kill(_e, _h: Hit) -> void: p.heal(5.0)
	func hit(t, h: Hit) -> void: if h.depth == 0 and m.lucky(0.6, h): m.burn(t, m.raw(h, t) * 0.35)
class jetrecoil extends Mod:
	func fire(w, _a: bool) -> void:
		var k := clampf(9.0 / maxf(1.0, w.rate), 0.25, 9.0) * (1.6 if not p.is_on_floor() else 0.8)
		if p.velocity.length() < 75.0: p.impulse(-p.aim_dir() * k)
class multiply extends Mod:
	var c := 0
	var k := 0
	func kill(e, _h: Hit) -> void:
		c = mini(150, c + 3); m.dyn(id, "damage", c * 0.01); k += 1
		if k % 3 == 0 and not e.is_boss and m.fighting and Game.enemies.size() < 40: _again.call_deferred(e.global_position)
	func _again(at: Vector3) -> void:
		if not Game.playing() or not is_instance_valid(Game.arena): return
		var x := EnemyDB.make("husk"); x.position = at + Game.up; Game.arena.add_child(x); x.reset_physics_interpolation()
	func room(_k: String) -> void: c = 0; m.dyn(id, "damage", 0.0)
class soulfoundry extends Mod:
	func first() -> void: m.gift.call_deferred(3, 2, "SOUL FOUNDRY")
class lavafloor extends Mod:
	var t := 0.0
	func tick(d: float) -> void:
		var on := p.is_on_floor(); t = t + d if on else 0.0
		m.more_dyn(id, 1.0 if on else 2.0)
		if t > 0.6 and m.fighting: m.bleed(8.0 * d, "THE FLOOR", true); if Engine.get_physics_frames() % 6 == 0: FX.trail_puff(p.global_position, Color(1, 0.3, 0), 0.8)
