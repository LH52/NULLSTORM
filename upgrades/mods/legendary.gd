## The run is now about this.
class allbomb extends Mod:
	func kill(e, h: Hit) -> void: m.boom(e.center(), 6.0 + e.radius, e.max_hp * 0.5 / maxf(1.0, s.v("damage") * 0.6), id, Color(1, 0.5, 0.05), "", mini(2, h.depth + 1), 0.09)
	func mite(pos: Vector3, h: Hit) -> void:
		if h.depth <= 2 and randf() < 0.5: m.boom(pos, 3.5, m.flat(14.0), id, Color(1, 0.7, 0.1), "", 2, 0.09)
class twosuns extends Mod:
	var suns: Array = []
	var grow := 0.0
	var ang := 0.0
	var t := 0.0
	var flare := 3.0
	func first() -> void:
		for i in 2:
			var b := MeshInstance3D.new(); b.mesh = UpLooks.mesh("ball"); b.material_override = UpLooks.mat(UpLooks.SUN); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			var l := OmniLight3D.new(); l.light_color = Color(1, 0.5, 0.15); l.light_energy = 3.0; l.omni_range = 16.0; b.add_child(l); m.allies.add_child(b); suns.append(b)
	func at(c: Vector3, i: int) -> Vector3: var a := ang + PI * i; return c + Vector3(cos(a) * 10.0, 0.0, sin(a) * 10.0) + Game.up * (5.0 + 1.5 * sin(ang * 1.7 + i))
	func kill(_e, _h: Hit) -> void: grow = minf(1.0, grow + 0.03)
	func tick(d: float) -> void:
		ang += d * 1.1; grow = maxf(0.0, grow - d * 0.02); t -= d; flare -= d; var c := p.center(); var r := 7.5 * (1.0 + grow * 0.5)
		if t <= 0.0:
			t = 0.25
			for i in 2:
				var q := Hit.make(m.flat(50.0) * 0.25 * (1.0 + grow), "upgrade:twosuns", at(c, i)); q.element = "fire"; q.depth = 2; q.can_crit = false; q.proc = 0.3; Combat.blast(at(c, i), r * s.v("area"), q, 0.3)
		if flare <= 0.0 and m.syn.has("heatdeath") and m.fighting:
			flare = 3.0
			for i in 2: m.boom(at(c, i), 12.0, m.flat(160.0) * (1.0 + grow), "heatdeath", Color(1, 0.4, 0), "fire")
	func draw(_d: float) -> void: for i in 2: suns[i].position = at(m.eye(), i); suns[i].scale = Vector3.ONE * (0.9 + 0.8 * grow); suns[i].rotation.y = ang
class youbullet extends Mod:
	var seen := {}
	func tick(_d: float) -> void:
		var v := p.velocity.length()
		if v < 18.0: return
		for e in m.near(p.center(), 1.8):
			if m.now < seen.get(e.get_instance_id(), 0.0): continue
			seen[e.get_instance_id()] = m.now + 0.4; e._touch = 0.6
			m.deal(e, m.flat(v * 7.0), id, "", 1, true, p.velocity.normalized() * 22.0); FX.explosion(e.center(), Color(0.2, 1, 1), 2.5); FX.shake(0.2); m.sound("punch", e.center())
		if seen.size() > 200: seen.clear()
		if Swarm.count() > 0: var h := Hit.make(m.flat(v * 2.0), "upgrade:youbullet", p.center()); h.depth = 2; Swarm.blast(p.center(), 2.4, h)
		for e in m.near(p.center(), 4.0): e._touch = maxf(e._touch, 0.2)
class timedebt extends Mod:
	var debt := 0.0
	func _init() -> void: prio = 3
	func hurt(_a: float, _f: Vector3) -> void:
		if m.deadly or m.loss <= 0.0: return
		p.hp += m.loss; debt += m.loss; m.loss = 0.0; FX.glitch(0.25, 0.15)
	func kill(_e, _h: Hit) -> void: debt *= 0.85
	func tick(d: float) -> void:
		if debt <= 0.05: return
		var x := minf(debt, maxf(debt / 8.0, 3.0) * d); debt -= x; m.bleed(x, "TIME DEBT", true)
	func clear() -> void: debt = 0.0
class necrostorm extends Mod:
	func kill(e, _h: Hit) -> void: if m.allies.add("ghost", e.center(), 12.0 * (2.0 if m.syn.has("cult") else 1.0), e.color.lerp(Color(0.5, 1, 1), 0.5)): m.sound("ghost", e.center())
class mirrors extends Mod:
	const AT := [Vector3(-3.2, 0.4, 0.6), Vector3(3.2, 0.4, 0.6), Vector3(-5.6, 1.6, 2.2), Vector3(5.6, 1.6, 2.2)]
	var c := 0
	func place(o: Vector3, i: int) -> Vector3: var b := p.global_basis; return o + b.x * AT[i].x + b.z * AT[i].z + Game.up * (AT[i].y + 0.3 * sin(m.now * 2.0 + i))
	func volley(w, _alt: bool, shots: Array) -> void:
		var at := m.aim_point(70.0)
		for i in 4:
			var o := place(p.center(), i) + Game.up * 0.4; var d := (at - o).normalized(); FX.muzzle(o + d * 0.9, w.color, d)
			if shots:
				for b: Shot in shots.slice(0, 5): m.copy(b, o + d * 0.9, d * maxf(20.0, b.vel.length()), 0.3, id)
			else: m.shoot(o + d * 0.9, d * 120.0, w.power() * 0.3, id, w.color, "bolt")
	func draw(_d: float) -> void:
		var e := m.eye()
		for i in 4: m.allies.you.put(place(e, i), UpCrowd.look(p.aim_dir() - Game.up * p.aim_dir().dot(Game.up) * 0.6), Color(1, 0.3, 0.9) if i % 2 else Color(0.2, 1, 1))
class worldstop extends Mod:
	var bank := {}
	var t := 0.0
	var on := false
	func od() -> void: on = true; bank.clear(); t = 0.0; FX.flash(Color(0.8, 0.9, 1), 0.6, 0.4); FX.distort(p.center(), 40.0, 0.8); m.sound("time_stop"); Events.announce.emit("THE WORLD STOPS", "", Color(0.8, 0.95, 1))
	func tick(d: float) -> void:
		if not on: return
		t -= d
		if t <= 0.0:
			t = 0.25
			for e in Game.enemies: if is_instance_valid(e) and not e.dead: e.add_status("freeze", 0.4 / s.v("duration"), 1.0)
		for b: Shot in Shots.list: if not b.friendly and not b.dead: b.pos -= b.vel * d * 0.97; b.age -= d
	func hit(t_, h: Hit) -> void:
		if on and h.source != "upgrade:worldstop" and not t_.dead and (bank.has(t_) or bank.size() < 60): bank[t_] = bank.get(t_, 0.0) + m.raw(h, t_) * 0.5
	func od_end() -> void:
		if not on: return
		on = false; FX.flash(Color(1, 1, 1), 0.5, 0.3); FX.shake(0.6); m.sound("explode_big")
		for e in bank: if is_instance_valid(e) and not e.dead: FX.sphere(e.center(), Color(0.8, 0.95, 1), e.radius * 2.0, 0.3); m.deal(e, bank[e], id, "", 2)
		bank.clear()
	func room(_k: String) -> void: bank.clear()
class maw extends Mod:
	func slam(pos: Vector3, _power: float) -> void: m.hole(pos + Game.up * 3.0, 20.0, 3.5, m.flat(40.0), id, _end)
	func _end(pos: Vector3) -> void: m.boom(pos, 15.0, m.flat(400.0), id, Color(0.6, 0.1, 1), "void", 1, 0.0, 24.0); FX.shake(0.8, pos); FX.distort(pos, 18.0, 0.8); m.sound("explode_big", pos)
class onepunch extends Mod:
	var cool := 0.0
	var until := 0.0
	func tick(d: float) -> void: cool -= d
	func before(t, h: Hit) -> void:
		if h.source != "melee" or (cool > 0.0 and m.now > until): return
		if cool <= 0.0:
			cool = 3.0; until = m.now + 0.1; Game.hitstop(0.12); FX.shake(1.0); FX.flash(Color(1, 1, 1), 0.5, 0.2); m.sound("explode_big")
			var d := p.aim_dir(); var c: Vector3 = t.center() if is_instance_valid(t) else p.center()
			for i in 7: m.boom(c + d * (3.0 + 5.5 * i), 5.0 + i * 0.7, m.flat(140.0), id, Color(1, 0.9, 0.6), "", 1, 0.03 * i, 26.0)
		h.damage *= 12.0
class perpetual extends Mod:
	func shot(b: Shot) -> void:
		b.life *= 3.0; var old := b.on_hit
		b.on_hit = func(q: Shot, v, pos: Vector3, nn: Vector3):
			if old.is_valid(): old.call(q, v, pos, nn)
			if v == null and q.bounce > 0: q.damage *= 1.2; q.size = minf(q.size * 1.08, 3.0)
class thundergod extends Mod:
	func hit(t, h: Hit) -> void:
		if h.source == "upgrade:thundergod" or h.depth > 1 or not m.lucky(0.25, h): return
		var c: Vector3 = t.center(); FX.lightning(c + Game.up * 45.0 + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8)), c, Color(1, 0.95, 0.5), 0.25); FX.shake(0.08, c); m.sound("thunder", c)
		m.boom(c, 4.0, m.raw(h, t) * 1.4, id, Color(1, 0.95, 0.5), "shock", h.depth + 1); t.add_status("shock", 2.0, 1.0)
class midas extends Mod:
	var sum := 0
	func credits(x: int) -> void:
		if x <= 0: return
		var a := int(sum / 100.0); sum += x
		if int(sum / 100.0) > a: m.dyn(id, "damage", 0.08 * int(sum / 100.0)); FX.ring(p.center(), Color(1, 0.8, 0.1), 5.0, 0.5, Game.up); m.sound("coin")
class fractal extends Mod:
	var l: Array = []
	func shot(b: Shot) -> void: if l.size() < 80: l.append([b, m.now + 0.07])
	func tick(_d: float) -> void:
		if l.is_empty() or l[0][1] > m.now: return
		for x in l:
			var b: Shot = x[0]
			if x[1] > m.now or b.dead or b.data.has("go") and b.vel.length() < 1.0: continue
			var ax := b.vel.normalized().cross(Vector3(randf(), randf(), randf()) + Vector3.ONE * 0.1).normalized(); b.damage *= 0.6; m.copy(b, b.pos, b.vel.rotated(ax, 0.09), 1.0, id, 0 if b.depth == 0 and randf() < 0.3 else 1); b.vel = b.vel.rotated(ax, -0.09)
		l = l.filter(func(x): return x[1] > m.now)
	func room(_k: String) -> void: l.clear()
class supernova extends Mod:
	var used := false
	func _init() -> void: prio = 9
	func hurt(_a: float, _f: Vector3) -> void:
		if used or p.hp > 0.0: return
		used = true; p.hp = s.v("max_hp"); p.invuln = 3.0; s.pct("damage", 0.5); _go.call_deferred()
	func _go() -> void:
		Events.announce.emit("DIE LOUDER", "+50% damage", Color(1, 0.8, 0.2)); Game.slow("up:supernova", 0.25, 0.8); FX.flash(Color(1, 0.9, 0.6), 1.0, 0.8); FX.shake(1.0); m.sound("explode_big"); Shots.clear_enemy()
		m.nova(70.0, m.flat(900.0), id, Color(1, 0.7, 0.2), "fire", 40.0); for i in 5: m.boom(p.center() + Vector3(cos(i * TAU / 5), 0.2, sin(i * TAU / 5)) * 9.0, 9.0, m.flat(200.0), id, Color(1, 0.6, 0.1), "fire", 1, 0.1 * i)
	func gone() -> void: Game.unslow("up:supernova")
