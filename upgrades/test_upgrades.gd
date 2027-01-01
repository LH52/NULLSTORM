extends Node3D
## Headless test: godot --headless --fixed-fps 60 --path . -- --fresh --bot --scene=res://upgrades/test_upgrades.gd [--mode=each|combo|dps|roll] [--n=200] [--only=id,id]
var main
var fails := 0
var base_conn := 0
var base_nodes := 0
var _real := 0.0           # without overkill
var _hits := 0
var _by := {}                 # damage by source
func _ready() -> void:
	main = get_parent(); process_mode = PROCESS_MODE_ALWAYS
	for c in Events.player_died.get_connections(): Events.player_died.disconnect(c.callable)
	Events.hit_landed.connect(func(_t, h): _by[h.source] = _by.get(h.source, 0.0) + h.damage; _hits += 1; _real += maxf(0.0, h.damage + minf(0.0, _t.hp)))
	_all.call_deferred()
func _all() -> void:
	await _frames(3)
	var mode: String = Dev.opt("mode", "all")
	await _start({}, 0); await _stop(); base_conn = _connections(); base_nodes = get_tree().get_node_count()
	if mode in ["all", "roll"]: _roll()
	if mode in ["all", "each"]: await _each()
	if mode in ["all", "combo"]: await _combo(int(Dev.opt("n", "200")))
	if mode == "dps": await _dps()
	if mode in ["all", "special"]: await _special()
	print("TEST done, fails=%d" % fails); OS.kill(OS.get_process_id())
func _frames(k: int) -> void: for i in k: await get_tree().physics_frame
func _fail(t: String) -> void: fails += 1; print("FAIL ", t)
func _connections() -> int:
	var k := 0
	for x in Events.get_signal_list(): k += Events.get_signal_connection_list(x.name).size()
	return k
func _start(ups: Dictionary, sector: int, core := "vanguard", weapon := "pulse") -> void:
	Game.new_run({"seed": randi(), "weapon": weapon, "core": core}); Game.run.sector = sector; Game.run.credits = 300
	Game.player = Player.new(); main.add_child(Game.player); Cores.apply(core, Game.player); Game.player.give_weapon(weapon)
	Game.arena = Arena.new(); main.add_child(Game.arena); Game.arena.build(sector, "fight", Game.rng); Game.player.teleport(Game.arena.player_start)
	Game.state = Game.State.PLAY; Events.run_started.emit()
	for id in ups: for i in ups[id]: UpgradeDB.take(id)
	Game.player.hp = Game.player.stats.v("max_hp"); Events.room_started.emit(sector, 0, "fight"); Events.wave_started.emit(1, 3)
func _stop() -> void:
	Shots.clear(); Swarm.clear(); FX.clear()
	Game.arena.free(); Game.arena = null; Game.player.free(); Game.player = null; Game.enemies.clear(); Game.state = Game.State.MENU; Style.reset()
	await _frames(3)
func _foes(k: int) -> void:
	while Game.enemies.size() < k:
		var ids := EnemyDB.LIST.keys().filter(func(i): return EnemyDB.LIST[i].weight > 0.0)
		var e := EnemyDB.make(ids.pick_random()); e.position = Game.arena.spawn_point("ground") if randf() < 0.5 else Game.player.global_position + Vector3(randf_range(-14, 14), 1, randf_range(-14, 14)); if randf() < 0.1: Elites.apply(e)
		Game.arena.add_child(e); e.reset_physics_interpolation()
## Does everything a player can do, all the time
func _play(f: int) -> void:
	var p := Game.player; var c := p.center()
	match f % 60:
		3: Events.player_jumped.emit("jump"); p.velocity += Game.up * 12.0
		10: Events.player_dashed.emit(p.global_position, p.aim_dir()); p.velocity = p.aim_dir() * 45.0
		18: Events.player_landed.emit(22.0)
		22: Events.player_wallran.emit(true)
		30: Events.player_wallran.emit(false)
		34: Events.player_slammed.emit(p.global_position, 1.3); Combat.blast(c, 8.0, Hit.make(60, "slam", c))
		38: Events.player_grappled.emit(c + p.aim_dir() * 12.0, null)
		42: p.focusing = true; Events.focus_changed.emit(true)
		54: p.focusing = false; Events.focus_changed.emit(false)
		46:
			var k := Shots.reflect(c, 9.0, p.aim_dir()); Events.player_parried.emit(c, maxi(k, 1))
		50:
			Events.player_meleed.emit(c); var e = Combat.nearest_enemy(c, 99.0); if e: Combat.damage(e, Hit.make(50, "melee", e.center(), p.aim_dir()))
	if f % 25 == 7 and not p.dead and p.hp > 0.0: p.invuln = 0.0; p.hurt(12.0, c + Vector3.ONE, "TEST")
	if f % 90 == 45: Style.charge = 1.0; Style.add(400.0); Style.overdrive()
	if f % 20 == 0: for e in Game.enemies.slice(0, 6): if is_instance_valid(e) and not e.dead: e.shoot_at(c)
	if f % 70 == 5: Swarm.spawn(Game.arena.spawn_point("ground"), 30)
	if f % 8 == 0 and p.hp > 0.0 and f % 200 < 150: p.hp = p.stats.v("max_hp")
func _sane(what: String) -> void:
	var s := Game.player.stats
	for k in ["max_hp", "speed", "fire_rate", "damage", "jump", "area", "shot_speed", "duration", "focus_max", "proc", "dash_recharge", "crit_mult"]:
		if s.v(k) <= 0.02 or is_nan(s.v(k)) or is_inf(s.v(k)): _fail("%s: stat %s = %s" % [what, k, s.v(k)])
	if s.v("dashes") < 0.0 or s.v("heat") < 0.0: _fail(what + ": dashes/heat")
	if is_nan(Game.player.hp) or is_nan(Game.player.velocity.x) or is_nan(Game.player.global_position.x): _fail(what + ": nan")
func _clean(what: String) -> void:
	if _connections() != base_conn: _fail("%s: %d connections, was %d" % [what, _connections(), base_conn])
	if get_tree().get_node_count() > base_nodes + 4: _fail("%s: %d nodes, was %d" % [what, get_tree().get_node_count(), base_nodes])
	if Game.up != Vector3.UP: _fail(what + ": gravity")
	for k in Game._slow: if str(k).begins_with("up:"): _fail(what + ": slow " + k)
func _run(ups: Dictionary, frames: int, foes: int, what: String, core := "vanguard") -> Array:
	_by.clear(); _hits = 0; await _start(ups, 2, core, WeaponDB.LIST.keys().pick_random() if Dev.args.has("arms") else "pulse"); _foes(foes); var t := PackedFloat32Array(); var last := Time.get_ticks_usec(); var shots := 0; var ours := 0.0; var our_max := 0.0
	for f in frames:
		if f == int(frames * 0.6): Events.room_cleared.emit(); Events.room_started.emit(2, 1, "fight"); Events.wave_started.emit(1, 3)
		if f % 15 == 0: _foes(foes)
		_play(f); await get_tree().physics_frame
		var n := Time.get_ticks_usec(); if f > 5: t.append((n - last) / 1000.0); last = n; ours += Effects.of(Game.player).cost_ms; our_max = maxf(our_max, Effects.of(Game.player).cost_ms); shots = maxi(shots, Shots.list.size())
		if f % 20 == 0: _sane(what)
		if Game.player.dead: break
	var d: float = Game.run.damage; var kills: int = Game.run.kills
	await _stop(); _clean(what); t.sort()
	var sum := 0.0
	for x in t: sum += x
	return [sum / maxf(1, t.size()), t[int(t.size() * 0.98)] if t else 0.0, d, kills, shots, t[-1] if t else 0.0, ours / frames, our_max, float(_hits) / frames]
func _each() -> void:
	var b := await _run({}, 150, 14, "nothing"); print("EACH base avg=%.2f p98=%.2f damage=%.0f" % [b[0], b[1], b[2]])
	for c in Cores.LIST: var r := await _run({}, 150, 14, "core " + c, c); print("EACH core:%s avg=%.2f p98=%.2f damage=%.0f kills=%d" % [c, r[0], r[1], r[2], r[3]])
	var only: Array = str(Dev.opt("only", "")).split(",", false)
	for id in UpgradeDB.LIST:
		if (only and not id in only) or UpgradeDB.LIST.keys().find(id) < int(Dev.opt("from", "0")): continue
		var ups := {}
		for q in UpgradeDB.LIST[id].get("needs", []).slice(0, 2): if UpgradeDB.LIST.has(q): ups[q] = 1
		ups[id] = mini(3, UpgradeDB.LIST[id].max)
		var r := await _run(ups, 400, 16, id); print("EACH %s avg=%.2f ours=%.2f/%.1f kills=%d shots=%d %s" % [id, r[0], r[6], r[7], r[3], r[4], _sources()])
	for k in UpgradeDB.SYNERGIES:
		if only and not k in only: continue
		var ups := {}
		for q in UpgradeDB.SYNERGIES[k].needs: ups[q.get_slice("|", 0)] = 1
		var r := await _run(ups, 400, 16, k); print("EACH syn:%s avg=%.2f ours=%.2f/%.1f kills=%d shots=%d %s" % [k, r[0], r[6], r[7], r[3], r[4], _sources()])
func _sources() -> String:
	var o := ""
	for k in _by: if k.begins_with("upgrade:"): o += "%s=%.0f " % [k.trim_prefix("upgrade:"), _by[k]]
	return o
func _combo(n: int) -> void:
	var worst := 0.0; var all := []
	for i in n:
		var ups := {}; var ids := UpgradeDB.LIST.keys(); var k := 0
		while k < 30:
			var id: String = ids.pick_random()
			if ups.get(id, 0) < UpgradeDB.LIST[id].max: ups[id] = ups.get(id, 0) + 1; k += 1
		var r := await _run(ups, 120, 30, "combo%d" % i); all.append([r[1], r[0], r[2], r[4], r[5], ups, r[6], r[7], r[8]]); print("COMBO %d ours=%.2f/%.1f avg=%.2f p98=%.1f shots=%d hits/frame=%.1f nodes=%d" % [i, r[6], r[7], r[0], r[1], r[4], r[8], get_tree().get_node_count()]); worst = maxf(worst, r[1])
	all.sort_custom(func(a, b): return a[1] > b[1]); var sum := 0.0
	for x in all: sum += x[1]
	print("COMBO n=%d mean=%.2fms worst p98=%.2fms" % [n, sum / n, worst])
	for x in all.slice(0, 5): print("SLOW ours=%.2f/%.1f avg=%.2f p98=%.2f max=%.1f damage=%.0f shots=%d %s" % [x[6], x[7], x[1], x[0], x[4], x[2], x[3], " ".join(x[5].keys())])
func _roll() -> void:
	Game.new_run({"seed": 5}); Game.player = Player.new(); main.add_child(Game.player); var c := [0, 0, 0, 0, 0]; Effects.of(Game.player)
	for i in 1500:
		Game.run.sector = i % 5
		for o in [{}, {"min_rarity": 1}, {"kind": "boss", "min_rarity": 2}, {"kind": "corrupted"}]:
			var l := UpgradeDB.roll(3, o); var u := {}
			for x in l:
				u[x] = 1; var r: int = UpgradeDB.LIST[x].rarity
				if o.is_empty(): c[r] += 1
				if r < o.get("min_rarity", 0) or (r == 4) != (o.get("kind", "") == "corrupted"): _fail("roll %s gave %s" % [o, x])
				if UpgradeDB.card(x).text.length() > 90: _fail("text too long " + x)
			if u.size() != 3: _fail("roll %s: %s" % [o, l])
	print("ROLL rarities ", c)
	var wins := {}; 
	for i in 300:                                       # does a build keep its theme?
		Game.run.upgrades = {"ignite": 2, "wildfire": 1}; var l := UpgradeDB.roll(3, {})
		if l.any(func(x): return "fire" in UpgradeDB.LIST[x].tags): wins[i] = 1
	print("ROLL fits %d of 300" % wins.size()); Game.player.free(); Game.player = null
## Typical runs: 22 normal picks, 2 boss picks, 1 corrupted, chosen from real offers, at the last rooms. How much stronger than bare hands?
func _dps() -> void:
	if Dev.args.has("set"):                 # --set=damage:3,barrels:2;echo:3
		for q in str(Dev.args["set"]).split(";"):
			var u := {}; for x in q.split(",", false): u[x.get_slice(":", 0)] = int(x.get_slice(":", 1))
			for lv in [1, 5]:
				var r := await _measure(u, lv, 4); var o := {}
				for k in _by: o[k] = int(_by[k] * 60 / 700)
				print("DPS set %s lv%d %.0f %s" % [q, lv, r / 11.7, o])
		return
	var base := await _measure({}, 1); var lv := await _measure({}, 5); print("DPS sources ", _by); print("DPS bare=%.0f weapon level 5: x%.1f" % [base, lv / base]); var all := []
	for i in int(Dev.opt("n", "24")):
		await _start({}, 0); var ups := {}
		for k in 25:
			Game.run.sector = int(k / 5.0); Game.run.room = k % 4
			var l := UpgradeDB.roll(3, {"kind": "corrupted"} if k == 12 else {"kind": "boss", "min_rarity": 2} if k in [8, 16] else {})
			if l.is_empty(): continue
			var tags := UpgradeDB.build_tags(); var best = l[0]; var bs := -1.0
			for x in l:
				var q: float = randf() * 4.0 + UpgradeDB.LIST[x].rarity * 2.0
				for g in UpgradeDB.LIST[x].tags: q += minf(tags.get(g, 0.0), 8.0) * 0.5
				if q > bs: bs = q; best = x
			Game.run.upgrades[best] = Game.run.upgrades.get(best, 0) + 1
		ups = Game.run.upgrades.duplicate(); await _stop()
		var d := await _measure(ups, 5); all.append([d / base, ups]); print("DPS x%.1f %s" % [d / base, " ".join(ups.keys())]); var top := _by.keys(); top.sort_custom(func(a, b): return _by[a] > _by[b]); print("DPS    ", top.slice(0, 6).map(func(a): return "%s %d" % [a, _by[a] / 700 * 60]))
	all.sort_custom(func(a, b): return a[0] < b[0]); print("DPS median x%.1f  low x%.1f  top x%.1f" % [all[all.size() / 2][0], all[all.size() / 10][0], all[-1][0]])
func _measure(ups: Dictionary, level: int, sector := -1) -> float:
	await _start(ups, (0 if ups.is_empty() else 4) if sector < 0 else sector); _by.clear(); Game.player.weapon.level = level; Game.player.god = true; Game.run.room = 3; _real = 0.0
	for f in 700:
		if f % 10 == 0:
			while Game.enemies.size() < 14:
				var e := EnemyDB.make(["husk", "lancer", "wisp"].pick_random()); var a := randf() * TAU; e.position = Game.player.global_position + Vector3(cos(a) * randf_range(8, 22), 1, sin(a) * randf_range(8, 22)); Game.arena.add_child(e); e.reset_physics_interpolation()
		if f % 3 == 0: _play(int(f / 3.0))
		await get_tree().physics_frame
	var d := _real; await _stop(); return d
## Things that need an exact situation
func _check(ok: bool, what: String) -> void:
	if ok: print("TEST ok ", what)
	else: _fail(what)
func _die() -> void: Game.player.hp = 5.0; Game.player.invuln = 0.0; Game.player.hurt(60.0, Game.player.center() + Vector3.ONE, "TEST")
func _special() -> void:
	Dev.bot = false
	await _start({"ctrlz": 1}, 1); await _frames(60); _die(); await _frames(3); _check(not Game.player.dead and Game.player.hp >= 40.0, "ctrlz saves")
	Events.room_started.emit(1, 1, "fight"); await _frames(30); _die(); _check(not Game.player.dead, "ctrlz again in the next room"); await _frames(30); _die(); _check(Game.player.dead, "but not twice in one room"); await _stop()
	await _start({"supernova": 1}, 1); _foes(8); await _frames(60); _die(); await _frames(20); _check(not Game.player.dead and _by.get("upgrade:supernova", 0.0) > 0.0, "supernova"); _die(); _check(Game.player.hp > 0.0 or Game.player.dead, "supernova once"); await _stop(); _clean("supernova")
	await _start({"timedebt": 1}, 1); Game.player.hurt(30.0, Vector3.ONE, "T"); var h: float = Game.player.hp; await _frames(240); _check(h > 99.0 and Game.player.hp < 95.0, "debt is paid later: %.0f to %.0f" % [h, Game.player.hp])
	Game.player.hp = 4.0; Game.player.invuln = 0.0; Game.player.hurt(90.0, Vector3.ONE, "T"); await _frames(600); _check(Game.player.dead, "debt can kill"); await _stop()
	await _start({"insurance": 1}, 1); Game.player.hurt(30.0, Vector3.ONE, "T"); _check(Game.run.credits < 300 and Game.player.hp > 80.0, "insurance: %d credits, %.0f hp" % [Game.run.credits, Game.player.hp]); await _stop()
	await _start({"worldstop": 1}, 1); _foes(6); await _frames(60); Game.player.god = true; Style.charge = 1.0; Style.overdrive(); await _frames(30)
	for e in Game.enemies: if not e.dead: e.max_hp = 9999.0; e.hp = 9999.0; Combat.damage(e, Hit.make(50.0, "pulse", e.center()))
	_by.clear(); Style.time_left = 0.01; await _frames(5); _check(_by.get("upgrade:worldstop", 0.0) > 0.0, "world stops, then hits"); await _stop()
	await _start({"meltdown": 1, "hothands": 1}, 1); _foes(8); await _frames(60); for e in Game.enemies: e.global_position = Game.player.global_position + Vector3(4, 0.5, 0)
	_by.clear(); Game.player.weapon.heat = 1.0; Game.player.weapon.overheated = true; await _frames(50); _check(_by.get("upgrade:meltdown", 0.0) > 0.0 and not Game.player.weapon.overheated, "meltdown"); await _stop()
	await _start({"upsidedown": 1}, 1); Game.player.god = true; var t := 0
	while Game.up == Vector3.UP and t < 900: t += 1; await get_tree().physics_frame
	_check(t < 900, "gravity flips"); await _frames(110); _check(Game.up == Vector3.UP, "and comes back"); t = 0
	while Game.up == Vector3.UP and t < 900: t += 1; await get_tree().physics_frame
	await _stop(); _clean("run ends while upside down")
	await _start({"lavafloor": 1}, 1); await _frames(200); _check(Game.player.hp < 99.0, "floor burns: %.0f" % Game.player.hp); await _stop()
	for w in WeaponDB.LIST:
		await _start({}, 1, "vanguard", w); Game.player.weapon.level = 5; var l := UpgradeDB.evolutions(); _check(l == ["evolve:" + w] and UpgradeDB.card(l[0]).title.length() > 10, "evolution " + w)
		UpgradeDB.take(l[0]); await _frames(10); _check(Game.player.weapon.evolved and UpgradeDB.evolutions().is_empty(), "evolved " + w); await _stop()
	Save.meta.stardust = 9999; var sum := 0
	for id in Meta.LIST:
		_check(Meta.LIST[id].cost.size() == Meta.LIST[id].max, "meta prices " + id)
		while Meta.cost(id) >= 0: sum += Meta.cost(id); _check(Meta.buy(id), "buy " + id)
	await _start({}, 0); print("TEST all meta costs %d: hp %.0f damage %.2f rerolls %d credits %d upgrades %d" % [sum, Game.player.stats.v("max_hp"), Game.player.stats.v("damage"), Game.run.rerolls, Game.run.credits, Game.run.upgrades.size()]); await _stop()
