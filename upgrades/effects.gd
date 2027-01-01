class_name Effects extends Node
## Runs every upgrade of this run. A child of the player: its signals, things and time tricks all end together with the player.
## Everything here has a budget per physics tick, so that no combination can run away.
const FILES := ["move", "elements", "boom", "bullets", "friends", "time_gravity", "fists", "attitude", "legendary", "corrupted", "core_mods"]
const HOOKS := ["before", "hit", "kill", "mite", "fire", "volley", "shot", "tick", "draw", "hurt", "dash", "land", "jump", "slam", "parry", "melee", "hook", "wall", "slide", "focus", "od", "od_end", "rank",
	"beat", "bar", "room", "clear", "wave", "spawn", "boom", "foeshot", "credits", "arc", "gone"]
const NAMES := {"bass": "slam", "black_hole": "singularity", "coin": "pickup_credits", "crit": "hit_crit", "execute": "punch_hit", "flame": "sun", "freeze": "glass", "ghost": "summon", "glitch": "enemy_charge", "graze": "ui_hover", "jackpot": "card_legendary", "laser": "rail",
	"mark": "ui_click", "moon_hit": "punch_hit", "release": "focus_off", "rewind": "revive", "rocket": "sun", "sonic": "jump_pad", "star": "double_jump", "steam": "shatter", "style_up": "rank_up", "thunder": "arc", "time_stop": "focus_on", "void": "collapse", "zap": "arc"}      ## what we ask for -> what the audio part has
const SHOT_LIMIT := 280          ## our own extra projectiles stop here
static var _classes := {}
var p: Player
var s: Stats
var mods := {}                   ## id -> Mod
var L := {}                      ## hook -> mods that have it
var syn := {}                    ## active synergies
var now := 0.0                   ## game seconds
var room := 0                    ## grows with each room
var fighting := false
var allies: UpAllies
var loss := 0.0                  ## in the hurt hook: the health that this hit really took. Mods that give some back lower it
var deadly := false              ## in the hurt hook: this is a debt or a price, no discount
var cost_ms := 0.0               ## time of our last physics tick, for tests
var _hp := 100.0
var _dyn := {}
var _booms: Array = []           ## waiting explosions
var _holes: Array = []
var _zones: Array = []
var _volleys: Array = []
var _deals := 0
var _arcs := 0
var _shots := 0
var _rank := 0
var _last_credits := 0
var _last_beat := 0.0
var _beat := 0
var _sound := {}
var stat_booms := 0              ## for tests and achievements
var stat_best_boom := 0

static func of(player: Player) -> Effects:
	var e = player.get_node_or_null("Effects")
	if e == null:
		e = Effects.new(); e.name = "Effects"; e.p = player; e.s = player.stats; player.add_child(e)
	return e
static func scale_now() -> float: return 1.0 + 0.075 * Game.depth()
func flat(x: float) -> float: return x * scale_now()
func has(id: String) -> bool: return mods.has(id)
func n(id: String) -> int: return mods[id].n if mods.has(id) else 0

func _ready() -> void:
	process_mode = PROCESS_MODE_PAUSABLE
	for h in HOOKS: L[h] = []
	allies = UpAllies.new(); allies.m = self; add_child(allies)
	Events.before_hit.connect(_before); Events.hit_landed.connect(_landed); Events.enemy_killed.connect(_killed); Events.mite_killed.connect(_mite); Events.enemy_spawned.connect(_spawned)
	Events.player_hurt.connect(_hurt); Events.player_jumped.connect(_jumped); Events.player_landed.connect(_land); Events.player_dashed.connect(_dashed); Events.player_slid.connect(_slid)
	Events.player_wallran.connect(_wallran); Events.player_slammed.connect(_slammed); Events.player_grappled.connect(_grappled); Events.player_parried.connect(_parried); Events.player_meleed.connect(_meleed)
	Events.focus_changed.connect(_focus); Events.weapon_fired.connect(_fired); Events.style_changed.connect(_style); Events.overdrive_started.connect(_od); Events.overdrive_ended.connect(_od_end)
	Events.room_started.connect(_room_started); Events.room_cleared.connect(_cleared); Events.wave_started.connect(_wave); Events.boss_started.connect(_boss); Events.boss_killed.connect(_boss_dead); Events.credits_changed.connect(_credits)
	Events.beat.connect(_on_beat); Events.bar.connect(_on_bar)
func _exit_tree() -> void:
	for x in L.gone: x.gone()
	mods.clear(); L.clear(); syn.clear(); _booms.clear(); _holes.clear(); _zones.clear()      # the mods point back at us: break the circle

# ---- taking upgrades ----
static func classes() -> Dictionary:
	if _classes.is_empty():
		for f in FILES:
			var c: Dictionary = load("res://upgrades/mods/%s.gd" % f).get_script_constant_map()
			for k in c: if c[k] is GDScript: _classes[k] = c[k]
	return _classes
func take(id: String) -> void:
	for q in UpgradeDB.LIST[id].get("stats", []): s.call(q[0], q[1], q[2])
	activate(id)
	check_synergies()
## Starts (or strengthens) the behavior with this name. Also used by the cores
func activate(id: String) -> void:
	if not classes().has(id): return
	var x: Mod = mods.get(id)
	if x == null:
		x = classes()[id].new(); x.m = self; x.p = p; x.s = s; x.id = id; mods[id] = x
		for h in HOOKS:
			if x.has_method(h): L[h].append(x); L[h].sort_custom(func(a, b): return a.prio < b.prio)
		x.n = 1
		if x.has_method("first"): x.call("first")
	else: x.n += 1
	if x.has_method("taken"): x.call("taken")
func check_synergies() -> void:
	var have: Dictionary = Game.run.upgrades
	for k in UpgradeDB.SYNERGIES:
		if syn.has(k): continue
		var y: Dictionary = UpgradeDB.SYNERGIES[k]
		if y.needs.all(func(a): return Array(a.split("|")).any(func(b): return have.has(b))):
			syn[k] = true; Save.meta.seen["syn:" + k] = true
			Events.announce.emit.call_deferred("SYNERGY", y.title + ": " + y.text, y.color)
			sound("evolve"); FX.flash(y.color, 0.35, 0.5); FX.ring(p.center(), y.color, 14.0, 0.7, Game.up)
## A number that changes all the time: sets the percent bonus of this source
func dyn(id: String, key: String, x: float) -> void:
	var k := id + key; var old: float = _dyn.get(k, 0.0)
	if absf(x - old) < 0.005 and (x != 0.0 or old == 0.0): return
	_dyn[k] = x; s.pct(key, x - old)

## The same for a plain addition, and for a multiplier
func add_dyn(id: String, key: String, x: float) -> void:
	var k := id + "+" + key; var old: float = _dyn.get(k, 0.0)
	if absf(x - old) > 0.004 or (x == 0.0 and old != 0.0): _dyn[k] = x; s.add(key, x - old)
func more_dyn(id: String, x: float) -> void:
	var old: float = _dyn.get(id + "*", 1.0)
	if absf(x - old) > 0.004: _dyn[id + "*"] = x; s.mul("damage", x / old)
## Free upgrades
func gift(min_rarity: int, count: int, title: String) -> void:
	if p.dead: return
	var names := []
	for id in UpgradeDB.roll(count, {"min_rarity": min_rarity}):
		if id.begins_with("evolve:") or id == "mystery": id = UpgradeDB._pick("upgrade", min_rarity, [id, "mystery"], [], {})
		if id == "": continue
		names.append(UpgradeDB.LIST[id].title); UpgradeDB.take(id)
	if names: Events.announce.emit(title, " + ".join(names), Color(1, 0.85, 0.2)); sound("evolve")

# ---- tools for the mods ----
## Is this hit allowed to start new effects?
func ok(h: Hit) -> bool: return h.depth <= 2
func lucky(chance: float, h: Hit = null) -> bool: return randf() < chance * s.v("proc") * (h.proc if h else 1.0)
## The hit without the multipliers that Combat would put on a second time
func raw(h: Hit, t) -> float:
	var d := h.damage / maxf(0.01, s.v("damage"))
	if h.element != "": d /= maxf(0.01, s.v("element_damage"))
	if is_instance_valid(t) and t.is_boss: d /= maxf(0.01, s.v("boss_damage"))
	return d
func deal(t, dmg: float, id: String, element := "", depth := 1, crit := false, knock := Vector3.ZERO) -> float:
	if _deals >= 70 or not is_instance_valid(t) or t.dead: return 0.0
	_deals += 1
	var h := Hit.make(dmg, "upgrade:" + id, t.center(), knock.normalized() if knock else Vector3.UP); h.element = element; h.depth = depth; h.crit = crit; h.can_crit = crit; h.proc = 0.4; h.knock = knock.length()
	return Combat.damage(t, h)
func boom(pos: Vector3, radius: float, dmg: float, id: String, color := Color(1, 0.45, 0.1), element := "", depth := 1, delay := 0.0, knock := 9.0) -> void:
	if _booms.size() < 90 and depth <= 3: _booms.append([delay, pos, radius * s.v("area"), dmg, id, color, element, depth, knock])
## A shockwave around the player that looks different from an explosion
func nova(radius: float, dmg: float, id: String, color: Color, element := "", knock := 12.0, pos = null) -> void:
	var c: Vector3 = p.center() if pos == null else pos; var r := radius * s.v("area")
	FX.ring(c - Game.up * 0.7, color, r, 0.45, Game.up); FX.sphere(c, color, r * 0.6, 0.3)
	var h := Hit.make(dmg, "upgrade:" + id, c); h.element = element; h.depth = 1; h.knock = knock; h.proc = 0.4; h.can_crit = false
	Combat.blast(c, r, h, 0.3)
## Lightning that jumps from enemy to enemy
func chain(from: Vector3, skip, jumps: int, dmg: float, id: String, depth := 1, reach := 15.0, color := Color(0.5, 0.85, 1)) -> void:
	if _arcs >= 9 or depth > 3: return
	_arcs += 1
	var seen := [skip]; var at := from; sound("zap", from)
	while jumps > 0:
		jumps -= 1
		var t = Combat.nearest_enemy(at, reach, seen)
		if t == null: return
		seen.append(t); var c: Vector3 = t.center(); var q := dmg
		FX.lightning(at, c, color, 0.18); at = c
		if has("superconduct") and t.status.has("freeze"): q *= 2.0; if seen.size() < 12: jumps += 1 + n("superconduct")
		t.add_status("shock", 2.0, 1.0)
		deal(t, q, id, "shock", depth)
		for x in L.arc: x.arc(t, q, depth)
func burn(t, dps: float, time := 3.0) -> void:
	if not is_instance_valid(t) or t.dead: return
	var old: float = t.status.burn.power if t.status.has("burn") else 0.0
	dps = minf(dps, maxf(dps, flat(8.0)) * 6.0 - old)                # a limit, or fast guns would stack it forever
	t.add_status("burn", time, maxf(0.0, dps))
func chill(t, count := 1) -> void:
	if not is_instance_valid(t) or t.dead or now < t.get_meta("thaw", 0.0): return
	var c: int = (t.get_meta("chill", 0) if t.status.has("freeze") else 0) + count
	if c >= 3:
		t.set_meta("chill", 0); t.set_meta("thaw", now + 4.0); t.add_status("freeze", 1.6, 1.0); FX.sphere(t.center(), Color(0.6, 0.95, 1), t.radius * 1.5, 0.3); sound("freeze", t.center())
	else: t.set_meta("chill", c); t.add_status("freeze", 2.5, 0.2 * c)
func burning(t) -> bool: return t.status.has("burn")
func chilled(t) -> bool: return t.status.has("freeze")
## One of our projectiles. Returns null when there are too many
func shoot(pos: Vector3, vel: Vector3, dmg: float, id: String, color: Color, look := "orb", homing := 0.0, depth := 1, element := "") -> Shot:
	if _shots >= 40 or Shots.list.size() >= SHOT_LIMIT: return null
	_shots += 1
	var b := Shot.new(); b.friendly = true; b.pos = pos; b.vel = vel; b.damage = dmg; b.source = "upgrade:" + id; b.color = color; b.look = look; b.homing = homing; b.depth = depth; b.element = element; b.proc = 0.35; b.life = 3.0; b.size = 0.8; b.data["up"] = true
	return Shots.fire(b)
## The same shot again, from somewhere else
func copy(o: Shot, pos: Vector3, vel: Vector3, part: float, id: String, depth := 1) -> Shot:
	var b := shoot(pos, vel, o.damage * part, id, o.color, o.look, o.homing, depth, o.element)
	if b: b.radius = o.radius; b.size = o.size * 0.8; b.life = minf(o.life, 4.0); b.drop = o.drop; b.pierce = o.pierce; b.bounce = mini(o.bounce, 3); b.blast = o.blast * 0.8; b.trail = o.trail
	return b
func star_burst(pos: Vector3, count: int, speed: float, dmg: float, id: String, color: Color, look := "star", homing := 7.0, depth := 1, element := "") -> void:
	var a := randf() * TAU
	for i in count:
		var d := Vector3(cos(a + TAU * i / count), 0, sin(a + TAU * i / count)) + Game.up * randf_range(0.2, 0.9)
		var b := shoot(pos + d * 0.4, d.normalized() * speed, dmg, id, color, look, homing, depth, element)
		if b == null: return
## A black hole that pulls and hurts. At most 6, more make the nearest one stronger
func hole(pos: Vector3, radius: float, time: float, dps: float, id: String, end := Callable()) -> void:
	radius *= sqrt(s.v("area")); time *= s.v("duration")
	if _holes.size() >= 6:
		var b = _holes[0]
		for h in _holes: if h.pos.distance_squared_to(pos) < b.pos.distance_squared_to(pos): b = h
		b.time = minf(b.time + 0.5, 5.0); b.dps += dps * 0.35; return
	_holes.append({"pos": pos, "r": radius, "time": time, "dps": dps, "id": id, "tick": 0.0, "end": end, "look": FX.black_hole(pos, radius * 0.35, time + 0.3)})
	sound("black_hole", pos); FX.distort(pos, radius, 0.6)
## Ground that hurts: from a to b. look: "fire" or "bolt"
func zone(a: Vector3, b: Vector3, width: float, time: float, dps: float, id: String, look := "fire") -> void:
	if _zones.size() >= 36: _zones.pop_front()
	_zones.append({"a": a, "b": b, "w": width, "time": time * s.v("duration"), "dps": dps, "id": id, "look": look, "tick": randf() * 0.25})
func near(pos: Vector3, radius: float, limit := 99, skip = null) -> Array:
	var out := []
	for e in Game.enemies:
		if e != skip and is_instance_valid(e) and not e.dead and e.center().distance_to(pos) < radius + e.radius: out.append(e); if out.size() >= limit: break
	return out
func some(count: int) -> Array:                    # random living enemies
	var l := Game.enemies.filter(func(e): return is_instance_valid(e) and not e.dead); l.shuffle(); return l.slice(0, count)
## Costs health without the usual protection. The last health point stays, unless deadly
func bleed(x: float, cause: String, deadly := false) -> void:
	if p.god or p.dead: return
	if p.hp - x > 1.0: p.hp -= x; return
	if not deadly: p.hp = minf(p.hp, 1.0); return
	p.hp = 0.01; p.invuln = 0.0; p.shield = 0.0; deadly_hit(cause)
func deadly_hit(cause: String) -> void: deadly = true; p.hurt(9999.0, p.center(), cause); deadly = false
func sound(name_: String, pos = null, pitch := 1.0, volume := -4.0) -> void:      # the same sound at most every 60 ms
	if now - _sound.get(name_, -1.0) < 0.06: return
	_sound[name_] = now; Audio.play(NAMES.get(name_, name_), pos, pitch * randf_range(0.94, 1.06), volume)
func aim_point(far := 60.0) -> Vector3:
	return Combat.ray(p.aim_from(), p.aim_from() + p.aim_dir() * far).point
func eye() -> Vector3: return p.get_global_transform_interpolated().origin + Game.up * 0.95      # smooth, for things that are drawn around the player

# ---- each tick ----
func _physics_process(delta: float) -> void:
	if not Game.playing() or p.dead: return
	var t0 := Time.get_ticks_usec()
	now += delta; _deals = 0; _arcs = 0; _shots = 0; _hp = p.hp
	_scan()
	for x in L.tick: x.tick(delta)
	allies.step(delta)
	if _booms: _run_booms(delta)
	if _holes: _run_holes(delta)
	if _zones: _run_zones(delta)
	if L.foeshot:
		var c := p.center()
		for b: Shot in Shots.list:
			if b.friendly or b.dead: continue
			var d := b.pos.distance_to(c)
			if d < 24.0: for x in L.foeshot: x.foeshot(b, d)
	if now - _last_beat > 2.5 and (L.beat or L.bar):      # no music: keep our own time
		_last_beat = now - 2.5 + 0.47; _beat += 1
		for x in L.beat: x.beat(_beat)
		if _beat % 4 == 0: for x in L.bar: x.bar(_beat / 4)
	_hp = p.hp; cost_ms = (Time.get_ticks_usec() - t0) / 1000.0
func _process(delta: float) -> void:
	if not is_instance_valid(p) or not Game.playing(): return
	for x in L.draw: x.draw(delta)
	allies.draw(delta)
## New projectiles of this tick: age 0, at the end of the list (the player fires before us, Shots moves before the player)
func _scan() -> void:
	var l := Shots.list; var i := l.size() - 1; var fresh := []
	while i >= 0 and l[i].age == 0.0:
		var b: Shot = l[i]; i -= 1
		if not b.friendly or b.data.has("up"): continue
		b.data["up"] = true
		if b.depth == 0 and b.source != "parry": fresh.append(b)
	if fresh:
		fresh.reverse()
		for b in fresh: for x in L.shot: x.shot(b)
		if L.boom: for b in fresh: if b.blast > 0.0: _hook_blast(b)
	for v in _volleys:
		var mine := fresh.filter(func(b): return b.source == v[0].id)
		for x in L.volley: x.volley(v[0], v[1], mine)
	_volleys.clear()
func _hook_blast(b: Shot) -> void:                 # the weapon's own explosions count as explosions
	var old := b.on_end
	b.on_end = func(q, pos):
		if old.is_valid(): old.call(q, pos)
		if is_inside_tree(): for x in L.boom: x.boom(pos, q.blast, q.damage, q.color, 0, q.source)
func _run_booms(delta: float) -> void:
	var todo := []; var rest := []
	for b in _booms:
		b[0] -= delta
		if b[0] > 0.0 or todo.size() >= 5: rest.append(b)
		else: todo.append(b)
	_booms = rest
	for b in todo:
		var pos: Vector3 = b[1]; var r: float = b[2]; var dmg: float = b[3]; var id: String = b[4]
		for x in L.boom: if x.has_method("size_up"): var k: float = x.size_up(); r *= 1.0 + (k - 1.0) * 0.5; dmg *= k
		r = minf(r, 24.0)
		FX.explosion(pos, b[5], r); sound("explode_small", pos)
		var h := Hit.make(dmg, "upgrade:" + id, pos); h.element = b[6]; h.depth = b[7]; h.knock = b[8]; h.proc = 0.35; h.can_crit = false
		var hit := Combat.blast(pos, r, h, 0.4); stat_booms += 1; stat_best_boom = maxi(stat_best_boom, hit)
		if b[7] <= 2: for x in L.boom: x.boom(pos, r, dmg, b[5], b[7], id)
func _run_holes(delta: float) -> void:
	for h in _holes:
		h.time -= delta; h.tick -= delta
		for e in Game.enemies:
			if not is_instance_valid(e) or e.dead or e.is_boss: continue
			var d: Vector3 = h.pos - e.center(); var l := d.length()
			if l < h.r and l > 0.8: e.push += d / l * (1.0 - l / h.r * 0.6) * 130.0 * delta * (1.0 - e.knock_resist * 0.7); e.push = e.push.limit_length(34.0)
		if h.tick <= 0.0:
			h.tick = 0.2; Swarm.pull(h.pos, h.r, 26.0)
			var q := Hit.make(h.dps * 0.2, "upgrade:" + h.id, h.pos); q.element = "void"; q.depth = 3; q.can_crit = false
			Combat.blast(h.pos, h.r * 0.55, q, 0.3)
		if h.time <= 0.0 and h.end.is_valid(): h.end.call(h.pos)
	_holes = _holes.filter(func(h): return h.time > 0.0)
func _run_zones(delta: float) -> void:
	var budget := 5
	for z in _zones:
		z.time -= delta; z.tick -= delta
		if z.tick > 0.0 or budget <= 0: continue
		budget -= 1; z.tick = 0.25; var mid: Vector3 = (z.a + z.b) * 0.5
		if z.look == "bolt": FX.lightning(z.a, z.b, Color(0.55, 0.2, 1), 0.28)
		else: FX.trail_puff(z.a.lerp(z.b, randf()) + Game.up * 0.3, Color(1, 0.4, 0.05), z.w)
		for e in Game.enemies.duplicate():
			if not is_instance_valid(e) or e.dead: continue
			var c: Vector3 = e.center()
			if Geometry3D.get_closest_point_to_segment(c, z.a, z.b).distance_to(c) < z.w + e.radius:
				if z.look == "bolt": FX.lightning(mid, c, Color(0.55, 0.2, 1), 0.2); deal(e, z.dps * 0.25, z.id, "shock", 2); e.add_status("shock", 2.0, 1.0)
				else: deal(e, z.dps * 0.25, z.id, "fire", 2); burn(e, z.dps * 0.15, 1.5)
		if Swarm.count() > 0:
			var q := Hit.make(z.dps * 0.25, "upgrade:" + z.id, mid); q.element = "fire" if z.look == "fire" else "shock"; q.depth = 3; Swarm.blast(mid, z.w + z.a.distance_to(z.b) * 0.5, q)
	_zones = _zones.filter(func(z): return z.time > 0.0)

# ---- signals to hooks ----
func _ours(h: Hit) -> bool: return h != null and h.source != "enemy" and h.source != "world"
func _before(t, h: Hit) -> void: for x in L.before: x.before(t, h)
func _landed(t, h: Hit) -> void:
	if not _ours(h) or h.depth > 2 or h.source == "upgrade:burn": return
	for x in L.hit: x.hit(t, h)
func _killed(e, h: Hit) -> void:
	for b: Shot in Shots.list: if b.hit_list: b.hit_list.erase(e)      # Shots can not stand freed enemies in there
	if p.dead or h == null or h.source == "world": return
	for x in L.kill: x.kill(e, h)
func _mite(pos: Vector3, h: Hit) -> void: if not p.dead: for x in L.mite: x.mite(pos, h)
func _spawned(e) -> void: for x in L.spawn: x.spawn(e)
func _hurt(amount: float, from: Vector3) -> void:
	loss = clampf(_hp - p.hp, 0.0, amount)
	for x in L.hurt: x.hurt(amount, from)
	_hp = p.hp
func _jumped(k: String) -> void: for x in L.jump: x.jump(k)
func _land(v: float) -> void: for x in L.land: x.land(absf(v))
func _dashed(pos: Vector3, d: Vector3) -> void: for x in L.dash: x.dash(pos, d)
func _slid(on: bool) -> void: for x in L.slide: x.slide(on)
func _wallran(on: bool) -> void: for x in L.wall: x.wall(on)
func _slammed(pos: Vector3, power: float) -> void: for x in L.slam: x.slam(pos, power)
func _grappled(pos: Vector3, t) -> void: for x in L.hook: x.hook(pos, t)
func _parried(pos: Vector3, c: int) -> void: for x in L.parry: x.parry(pos, c)
func _meleed(pos: Vector3) -> void: for x in L.melee: x.melee(pos)
func _focus(on: bool) -> void: for x in L.focus: x.focus(on)
func _fired(w, alt: bool) -> void:
	for x in L.fire: x.fire(w, alt)
	if L.volley and _volleys.size() < 6: _volleys.append([w, alt])
func _style(r: int, _v: float) -> void:
	if r != _rank:
		var up := r > _rank; _rank = r
		if up and L.rank: _ranked.call_deferred(r)      # later: a mite kill can raise the rank, and a nova inside that kill would confuse the swarm
func _ranked(r: int) -> void: for x in L.get("rank", []): x.rank(r)
func _od() -> void: for x in L.od: x.od()
func _od_end() -> void: for x in L.od_end: x.od_end()
func _room_started(_s: int, _r: int, kind: String) -> void:
	room += 1; fighting = false; _booms.clear(); _holes.clear(); _zones.clear(); _volleys.clear(); allies.new_room()
	for x in L.room: x.room(kind)
func _cleared() -> void:
	fighting = false
	for x in L.clear: x.clear()
func _wave(i: int, _t: int) -> void:
	fighting = true
	for x in L.wave: x.wave(i)
func _boss(_b) -> void: fighting = true
func _boss_dead(_b) -> void: _cleared()
func _credits(c: int) -> void:
	var d := c - _last_credits; _last_credits = c
	for x in L.credits: x.credits(d)
func _on_beat(i: int) -> void:
	_last_beat = now; if Game.playing(): for x in L.beat: x.beat(i)
func _on_bar(i: int) -> void:
	_last_beat = now; if Game.playing(): for x in L.bar: x.bar(i)
