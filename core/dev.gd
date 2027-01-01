extends Node
## Test tools. After "--" on the command line:
##  --fresh              do not read or write the save file
##  --start              start a run at once; with --sector=0..4 --room=0..2 --kind=boss|fight|horde|elite|trial|shop --weapon=pulse --core=vanguard --seed=7 --layout=name
##  --upgrades=a,b:3     give upgrades; --weapons=a,b gives weapons
##  --bot                plays by itself (moves, aims, fires, dashes); --god cannot die
##  --shots=3,8,15       saves pictures at these seconds to --out=dir (default user://shots)
##  --quit=20            ends after this many seconds and prints a report
##  --event=name         starts a world event after 4 seconds
##  --scene=res://x.gd   instead of the game: adds this Node3D/Node script to an empty scene (own test rooms)
var on := false
var args := {}
var bot := false
var main
var _t := 0.0
var _shots: Array = []
var _frames := 0
var _worst := 0.0
var _jump := 0.0
var _strafe := 1.0
var _room_t := 0.0
var _hurt := 0.0
func opt(k: String, d = null): return args.get(k, d)
func _enter_tree() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1); args[p[0]] = p[1] if p.size() > 1 else "1"
	on = not args.is_empty() and not (args.size() == 1 and args.has("fresh")); bot = args.has("bot")
	for s in str(opt("shots", "")).split(",", false): _shots.append(float(s))
func main_ready(m) -> void:
	main = m
	if args.has("check"): _check(); return
	if args.has("log"):
		Events.room_started.connect(func(a, b, k): _room_t = _t; print("LOG %5.0fs room %d.%d %s  hp=%.0f dmg x%.2f up=%d weapons=%s" % [_t, a, b, k, Game.player.hp, Game.player.stats.v("damage"), Game.run.upgrades.size(), ",".join(Game.player.weapons.map(func(w): return w.id + str(w.level)))]))
		Events.room_cleared.connect(func(): print("LOG %5.0fs cleared after %.0fs, hurt %.0f, credits %d, rank %d" % [_t, _t - _room_t, _hurt, Game.run.credits, Style.rank]); _hurt = 0.0)
		Events.boss_killed.connect(func(b): print("LOG %5.0fs boss %s dead after %.0fs, hurt %.0f" % [_t, b.title, _t - _room_t, _hurt]); _hurt = 0.0)
		Events.before_hit.connect(func(_a, _b): pass)
		Events.player_hurt.connect(func(a, _p): _hurt += a)
		Events.run_ended.connect(func(w): print("LOG %5.0fs ended won=%s by %s kills=%d stardust=%d" % [_t, w, Game.run.killed_by, Game.run.kills, Game.run.stardust]))
	if args.has("scene"):
		m.ui.queue_free(); var n: Node = load(args.scene).new(); m.add_child(n); return
	if args.has("start") or bot: _go.call_deferred()
func _go() -> void:
	await get_tree().create_timer(0.2).timeout
	var c := {"weapon": opt("weapon", "pulse"), "core": opt("core", "vanguard"), "seed": int(opt("seed", "7")), "sector": int(opt("sector", "0")), "room": int(opt("room", "0")), "kind": opt("kind", "fight"), "collapse": int(opt("collapse", "0"))}
	Events.run_started.connect(_gifts, CONNECT_ONE_SHOT); Events.request_start_run.emit(c)
func _gifts() -> void:
	await get_tree().process_frame
	for w in str(opt("weapons", "")).split(",", false): Game.player.give_weapon(w)
	for u in str(opt("upgrades", "")).split(",", false):
		for i in (int(u.get_slice(":", 1)) if ":" in u else 1): UpgradeDB.take(u.get_slice(":", 0))
	Game.player.god = args.has("god")
	for w in Game.player.weapons: w.level = int(opt("level", str(w.level)))
	if args.has("pausetest"):
		await get_tree().create_timer(9.0).timeout; main.pause(true); await get_tree().process_frame; var a := _where(); await get_tree().create_timer(3.0).timeout; var b := _where()
		print("LOG pause: %d things, %s" % [a.size(), "all still" if a == b else "MOVED"]); main.pause(false); await get_tree().create_timer(1.0).timeout; print("LOG after pause: %s" % ("moving again" if _where() != a else "STUCK"))
	if args.has("event"): get_tree().create_timer(4.0).timeout.connect(func(): Game.arena.start_event(args.event))
func _process(_delta: float) -> void:
	if not on: return
	var real := _delta / maxf(Engine.time_scale, 0.001); _t += real; _frames += 1
	if _t > 3.0: _worst = maxf(_worst, real)
	if _shots and _t >= _shots[0]: _snap(_shots.pop_front())
	if args.has("quit") and _t >= float(args.quit):
		print("REPORT t=%.0f frames=%d avg=%.1fms worst=%.0fms state=%s sector=%s room=%s hp=%s kills=%s enemies=%d mites=%d shots=%d nodes=%d rank=%d physics=%.1fms process=%.1fms" % [_t, _frames, _t * 1000.0 / _frames, _worst * 1000, Game.State.keys()[Game.state], Game.run.get("sector"), Game.run.get("room"), snappedf(Game.player.hp, 1) if is_instance_valid(Game.player) else "-", Game.run.get("kills"), Game.enemies.size(), Swarm.count(), Shots.list.size(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Style.rank, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PROCESS) * 1000])
		set_process(false); OS.kill(OS.get_process_id())      # a normal quit sometimes hangs in the hidden test display
func _snap(t: float) -> void:
	await RenderingServer.frame_post_draw
	var d: String = opt("out", "user://shots"); DirAccess.make_dir_recursive_absolute(d)
	get_viewport().get_texture().get_image().save_png(d.path_join("shot_%05.1f.png" % t))
func _physics_process(delta: float) -> void:
	if not bot or not Game.playing() or not is_instance_valid(Game.player) or Game.player.dead: return
	var p := Game.player; var goal = null
	var e = Combat.nearest_enemy(p.center(), 200.0, [], true)
	if e == null: e = Combat.nearest_enemy(p.center(), 300.0)
	if e: goal = e.center()
	elif Swarm.count() > 0: goal = Swarm.position_of(0)
	else:
		var portals := get_tree().get_nodes_in_group("portal")
		if portals: goal = portals[0].global_position
	_jump -= delta
	if _jump < 0.0:
		_jump = randf_range(0.4, 1.6); _strafe = [-1.0, 1.0].pick_random()
		_tap(["jump", "jump", "dash", "slide", "grapple", "melee"].pick_random())
		if Style.charge >= 1.0: _tap("overdrive")
		if randf() < 0.15: _tap("next_weapon")
		if randf() < 0.2: _tap("alt")
	if goal == null: return
	var d: Vector3 = goal - p.aim_from(); var l := d * (1.0 if Game.up.y > 0 else -1.0)
	p.yaw = lerp_angle(p.yaw, atan2(-d.x, -d.z), minf(1, delta * 10)); p.pitch = lerpf(p.pitch, atan2(l.y, Vector2(d.x, d.z).length()), minf(1, delta * 10))
	var far := d.length() > (14.0 if Game.enemies or Swarm.count() else 0.0)
	_hold("forward", far); _hold("back", not far); _hold("left", _strafe < 0); _hold("right", _strafe > 0); _hold("fire", not Game.enemies.is_empty() or Swarm.count() > 0)
func _hold(a: String, o: bool) -> void:
	if o: Input.action_press(a)
	else: Input.action_release(a)
func _tap(a: String) -> void:
	Input.action_press(a); await get_tree().create_timer(0.1).timeout; Input.action_release(a)
func _where() -> Array:
	return [Game.player.position, Game.player.hp] + Game.enemies.filter(func(e): return is_instance_valid(e)).map(func(e): return e.position) + range(Swarm.count()).map(func(i): return Swarm.position_of(i))
func _check() -> void:
	var n := 0; var bad := 0
	for f in _all("res://"):
		n += 1; var s = load(f)
		if s == null or (s is GDScript and not s.can_instantiate() and not s.is_abstract()): bad += 1; print("CHECK BAD ", f)
	print("CHECK %d files, %d bad" % [n, bad]); get_tree().quit(1 if bad else 0)
func _all(d: String) -> Array:
	var o := []
	for f in DirAccess.get_files_at(d): if f.get_extension() in ["gd", "gdshader", "tscn"]: o.append(d.path_join(f))
	for s in DirAccess.get_directories_at(d): if not s.begins_with("."): o += _all(d.path_join(s))
	return o
