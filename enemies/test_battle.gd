extends Node3D
## See test_enemies.gd. Headless friendly. Uses the real Arena and Player.
var ids: Array = []
var _log := {}
var _t := 0.0
var _mode := "battle"
var _cur := ""
var _us := []
var _pos := {}
var _idle := {}
func _ready() -> void:
	Game.new_run({"seed": int(Dev.opt("seed", "5"))}); Game.run.sector = int(Dev.opt("sector", "0")); Game.run.room = int(Dev.opt("room", "0"))
	Game.player = Player.new(); Dev.main.add_child(Game.player); Game.player.give_weapon(str(Dev.opt("weapon", "pulse"))); if Dev.args.has("mortal"): Game.player.stats.add("max_hp", 1e5); Game.player.hp = 1e5
	else: Game.player.god = true
	Dev.bot = true
	Game.arena = Arena.new(); Dev.main.add_child(Game.arena); Game.arena.build(Game.run.sector, "fight", Game.rng, Dev.opt("layout", "")); Game.player.teleport(Game.arena.player_start); Game.state = Game.State.PLAY
	Events.player_hurt.connect(func(a, _f): _log["hurt"] = _log.get("hurt", 0.0) + a; _log["hits"] = _log.get("hits", 0) + 1)
	ids = str(Dev.opt("only", ",".join(EnemyDB.LIST.keys()))).split(","); await get_tree().create_timer(.5).timeout
	if Dev.args.has("load"): _load()
	else: _battle()
func _spawn(id: String, elite := "") -> Enemy:
	var e := EnemyDB.make(id)
	if elite != "": Elites.apply(e, elite if elite != "1" else "")
	e.position = Game.arena.spawn_point(EnemyDB.LIST[id].kind); Game.arena.add_child(e); e.reset_physics_interpolation(); return e
func _battle() -> void:
	var each := float(Dev.opt("each", "8"))
	for id in ids:
		_cur = id; _log = {}; _pos.clear(); _idle.clear(); var n := int(Dev.opt("n", "5")) if EnemyDB.LIST[id].cost < 20 else 1; var hp := 0.0
		for i in n: var e := _spawn(id, str(Dev.opt("elite", ""))); hp = e.max_hp; if not Dev.args.has("kill"): e.max_hp *= 50; e.hp = e.max_hp
		if Dev.args.has("flip"): get_tree().create_timer(each * .4, false).timeout.connect(func(): Game.flip_gravity())
		var states := {}; var t := 0.0; var stuck := 0; var idle_worst := 0.0; var low := 1e9; var us := 0.0; var k := 0
		while t < each:
			await get_tree().create_timer(.25, false).timeout; t += .25
			for e in Game.enemies:
				if not is_instance_valid(e) or e.dead: continue
				states[e.state] = states.get(e.state, 0) + 1; low = minf(low, e.global_position.y)
				if _pos.has(e) and e.global_position.distance_to(_pos[e]) < .12 and e.state == "move" and e.stun <= 0.0 and e.active: _idle[e] = _idle.get(e, 0.0) + .25; idle_worst = maxf(idle_worst, _idle[e])
				else: _idle[e] = 0.0
				if _idle[e] >= 2.0: stuck += 1; _idle[e] = 0.0; print("  STUCK %s at %s state %s floor %s vel %s want %s dist %.0f" % [id, e.global_position.snappedf(.1), e.state, e.is_on_floor(), e.velocity.snappedf(.1), e.moving.snappedf(.1), e.to_player().length()])
				_pos[e] = e.global_position
			us += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0; k += 1
		print("KIND %-10s n=%d hp=%.0f hits=%s hurt=%.0f stuck=%d idle=%.1fs lowest=%.0f physics=%.1fms states=%s mites=%d shots=%d" % [id, n, hp, _log.get("hits", 0), _log.get("hurt", 0.0), stuck, idle_worst, low, us / k, states, Swarm.count(), Shots.list.size()])
		for e in Game.enemies.duplicate(): if is_instance_valid(e): e.die(Hit.make(1.0, "pulse", e.center(), Vector3.FORWARD))
		await get_tree().create_timer(.3, false).timeout
		for e in Game.enemies.duplicate(): if is_instance_valid(e): e.die()
		await get_tree().create_timer(.3, false).timeout
		for e in Game.enemies.duplicate(): if is_instance_valid(e): e.queue_free()
		Shots.clear(); Swarm.clear(); Game.up = Vector3.UP; await get_tree().create_timer(.1, false).timeout
	print("BATTLE done"); OS.kill(OS.get_process_id())
func _load() -> void:
	var n := int(Dev.args.load); var m := int(Dev.opt("mites", "400")); Dev.bot = not Dev.args.has("still"); var base := await _measure(2.0)
	if m: Swarm.spawn(Vector3(0, 10, 0), m / 2, 6.0); Swarm.spawn(Vector3(20, 10, 0), m / 2, 6.0)
	var sw := await _measure(4.0); Swarm.clear(); var k := 0
	while Game.enemies.size() < n: var e := _spawn(ids[k % ids.size()]); e.max_hp = 1e6; e.hp = 1e6; k += 1
	await get_tree().create_timer(1.5, false).timeout; var en := await _measure(6.0)
	print("LOAD base=%.2fms  +%d mites=%.2fms  +%d enemies=%.2fms (physics frame, median %.2f / worst %.2f)  shots=%d" % [base[0], m, sw[0] - base[0], n, en[0] - base[0], en[1], en[2], Shots.list.size()])
	if Dev.args.has("each"):
		for id in ids:
			for e in Game.enemies.duplicate(): e.queue_free()
			Shots.clear(); await get_tree().create_timer(.3, false).timeout
			for i in 20: var e := _spawn(id); e.max_hp = 1e6; e.hp = 1e6
			await get_tree().create_timer(1.2, false).timeout; var r := await _measure(2.5); print("  %-10s %.3f ms each" % [id, (r[0] - base[0]) / 20.0])
	print("LOAD done"); OS.kill(OS.get_process_id())
func _measure(time: float) -> Array:       ## run with --fixed-fps 60: the whole frame as fast as it goes, in ms of real time
	var a := []; var t := 0.0; Foe.prof = [0, 0, 0, 0]; var t0 := Time.get_ticks_usec()
	while t < time: var u := Time.get_ticks_usec(); await get_tree().physics_frame; t += 1.0 / 60.0; a.append((Time.get_ticks_usec() - u) * .001)
	var n := a.size(); var mean := (Time.get_ticks_usec() - t0) * .001 / n; a.sort(); print("    ai %.2f  move %.2f  pose %.2f  rest %.2f ms per frame" % [Foe.prof[0] * .001 / n, Foe.prof[1] * .001 / n, Foe.prof[2] * .001 / n, Foe.prof[3] * .001 / n])
	return [mean, a[n / 2], a[-1]]
