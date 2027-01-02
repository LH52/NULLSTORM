class_name Director extends Node
## Runs one fight: pays for enemies with a budget, wave after wave.
signal finished
const LIMIT := {"bumper": 2, "titan": 1, "weaver": 2, "seraph": 3, "bulwark": 3, "maw": 2, "obelisk": 2, "glitcher": 2, "juggernaut": 3, "herald": 2}     ## most of one kind in a wave
var kind := "fight"
var waves := 3
var wave := 0
var budget := 0.0
var left: Array = []          ## still to spawn in this wave
var alive_cap := 14
var _t := 0.0
var _quiet := 0.0
var _wave_t := 0.0             ## a slow player gets the next wave anyway: pressure, not waiting
var running := false
var event_wave := -1
func start(kind_: String) -> void:
	kind = kind_; var d := Game.depth()
	waves = {"fight": 3, "horde": 4, "elite": 3, "trial": 2}.get(kind, 3) + int(d / 9.0)
	alive_cap = maxi(6, int((mini(44, int(13 + d * 1.5)) + (8 if kind == "horde" else 0)) * Game.pace.count))
	event_wave = Game.rng.randi_range(1, waves - 1) if d >= 1.0 and waves > 1 else -1
	wave = 0; running = true; _next()
func _next() -> void:
	wave += 1; _wave_t = 0.0; var d := Game.depth()
	budget = (16.0 + d * 6.5) * (0.75 + 0.3 * wave) * (1.35 if kind == "horde" else 1.0) * (1.0 + Game.run.collapse * 0.08) * Game.pace.count
	left.clear(); var pool := []
	for id in EnemyDB.LIST:
		if EnemyDB.LIST[id].weight > 0.0 and EnemyDB.LIST[id].from <= d: pool.append(id)
	# a few kinds per wave, so that each wave has its own character
	var kinds := []
	for i in mini(pool.size(), 2 + int(d / 4.0) + Game.rng.randi_range(0, 1)): kinds.append(_pick(pool, kinds))
	while budget > 0.0:
		var id: String = _pick(kinds, []); var c: float = EnemyDB.LIST[id].cost
		if c > budget and c > 3: 
			if kinds.all(func(k): return EnemyDB.LIST[k].cost > budget): break
			kinds.erase(id); if kinds.is_empty(): break
			continue
		if left.count(id) >= LIMIT.get(id, 99):
			kinds.erase(id)
			if kinds.is_empty(): kinds.append("husk")
			continue
		budget -= c; left.append(id)
	if kind == "elite" and wave == waves:
		for i in 2 + int(d / 6.0): left.append("elite:" + _pick(pool, []))
	elif d >= 3 and Game.rng.randf() < 0.35: left.append("elite:" + _pick(pool, []))
	left.shuffle()
	if d >= 0.5 or kind == "horde": Swarm.spawn(Game.arena.spawn_point("edge"), int((10 + d * 5) * (2.5 if kind == "horde" else 0.6)))
	if wave - 1 == event_wave: Game.arena.start_event()
	Events.wave_started.emit(wave, waves)
func _pick(pool: Array, skip: Array) -> String:
	var t := 0.0
	for id in pool: t += 0.0 if id in skip else EnemyDB.LIST[id].weight
	var r := Game.rng.randf() * t
	for id in pool:
		if id in skip: continue
		r -= EnemyDB.LIST[id].weight
		if r <= 0.0: return id
	return pool[0]
func spawn(id: String, pos = null) -> Enemy:
	var elite := id.begins_with("elite:"); id = id.trim_prefix("elite:")
	var e := EnemyDB.make(id)
	if elite: Elites.apply(e)
	var p: Vector3 = pos if pos != null else Game.arena.spawn_point(EnemyDB.LIST[id].kind)
	e.position = p; Game.arena.add_child(e); e.reset_physics_interpolation(); return e
func _process(delta: float) -> void:
	if not running or not Game.playing(): return
	_t -= delta; _wave_t += delta; var alive := Game.enemies.size()
	# nobody has to search for the last ones: they come to the player, and the last mites scatter
	_quiet = _quiet + delta if left.is_empty() and alive <= 3 else 0.0
	if _quiet > 22.0:
		_quiet = 10.0
		if alive == 0: Swarm.clear()
		for e in Game.enemies:
			if is_instance_valid(e) and not e.dead and e.center().distance_to(Game.player.center()) > 30.0: e.global_position = Game.arena.spawn_point("air" if e.flying else "ground"); e.reset_physics_interpolation(); FX.spawn_in(e.global_position, e.color, e.radius)
	if left and _t <= 0.0 and alive < alive_cap:
		_t = (0.12 if alive < alive_cap * 0.5 else 0.5) / pow(Game.pace.count, 2.0)
		spawn(left.pop_back())
	elif left.is_empty() and ((wave < waves and ((alive <= 2 + wave and Swarm.count() < (70 if kind == "horde" else 30)) or (_wave_t > 40.0 / Game.pace.count and alive < alive_cap * 0.5))) or (alive == 0 and Swarm.count() == 0)):
		if wave < waves: _t = 1.0 / pow(Game.pace.count, 2.0); _next()
		else: running = false; Game.arena.stop_events(); finished.emit()
func stop() -> void: running = false; left.clear()
