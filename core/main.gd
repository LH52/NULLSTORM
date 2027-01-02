extends Node3D
## The flow of the game: menu, rooms, choices, bosses, endings.
const ROOM_KINDS := {
	"fight": {"title": "BREACH", "text": "Standard fight. Choose 1 of 3 upgrades.", "color": Color(0, 1, 1), "icon": "fight", "weight": 5.0},
	"elite": {"title": "APEX", "text": "Elite enemies. Better upgrades.", "color": Color(1, 0.35, 0.1), "icon": "elite", "weight": 3.0},
	"horde": {"title": "FLOOD", "text": "A sea of mites. Double credits.", "color": Color(0.6, 1, 0.1), "icon": "horde", "weight": 2.5},
	"trial": {"title": "CORRUPTION", "text": "Short but brutal. A forbidden upgrade with a price.", "color": Color(0.8, 0.1, 1), "icon": "trial", "weight": 2.0},
	"armory": {"title": "ARMORY", "text": "Standard fight. Choose a weapon.", "color": Color(1, 0.85, 0.2), "icon": "weapon", "weight": 3.0},
	"shop": {"title": "BLACK MARKET", "text": "No fight. Spend your credits.", "color": Color(0.3, 0.5, 1), "icon": "shop", "weight": 2.0},
	"boss": {"title": "THE WARDEN", "text": "End of the sector.", "color": Color(1, 0, 0.25), "icon": "boss", "weight": 0.0},
}
const ROOMS_PER_SECTOR := 3
var ui: UI
var director: Director
var training: Training         ## the tutorial, while it runs
var token := 0                 ## grows with each run, so that an old run's waiting code stops
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	ui = load("res://ui/ui.gd").new(); add_child(ui)
	director = Director.new(); director.process_mode = PROCESS_MODE_PAUSABLE; add_child(director)
	add_child(Mastery.new())
	Events.request_start_run.connect(start_run); Events.request_resume.connect(func(): pause(false)); Events.request_abandon.connect(abandon); Events.request_menu.connect(menu)
	Events.player_died.connect(_died)
	Events.enemy_killed.connect(_pay)
	get_tree().auto_accept_quit = true
	if DisplayServer.get_name() != "headless" and (not Dev.on or Dev.args.has("warm")): var w := Warmup.new(); add_child(w); await w.done; w.queue_free()
	menu()
	Dev.main_ready(self)
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		if Game.state == Game.State.PLAY: pause(true); get_viewport().set_input_as_handled()
		elif Game.state == Game.State.PAUSED: pause(false); get_viewport().set_input_as_handled()
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and Game.state == Game.State.PLAY and not Dev.on: pause(true)
func state(s: Game.State) -> void:
	Game.state = s; get_tree().paused = s == Game.State.PAUSED or s == Game.State.CHOICE
	if not Dev.on: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if s == Game.State.PLAY else Input.MOUSE_MODE_VISIBLE
func pause(on: bool) -> void:
	if on != (Game.state == Game.State.PLAY): return
	state(Game.State.PAUSED if on else Game.State.PLAY); ui.show_pause(on)
func menu() -> void:
	token += 1; _wipe(); state(Game.State.MENU); ui.show_hud(false); ui.show_menu(); Audio.music("menu")
func _wipe() -> void:
	if is_instance_valid(training): training.queue_free(); training = null
	director.stop(); Shots.clear(); Swarm.clear(); FX.clear()
	if is_instance_valid(Game.arena): Game.arena.queue_free(); Game.arena = null
	if is_instance_valid(Game.player): Game.player.queue_free(); Game.player = null
	Game.enemies.clear(); Game.up = Vector3.UP
## The tutorial: one chapter in the practice place. Nothing is saved; leaving is just menu()
func start_training(chapter: String) -> void:
	token += 1; var me := token
	await ui.fade(true, 0.3)
	if me != token: return
	_wipe(); Game.new_run({}); Game.run["training"] = true
	Game.player = Player.new(); Game.player.process_mode = PROCESS_MODE_PAUSABLE; add_child(Game.player); Cores.apply("vanguard", Game.player)
	if chapter != "range": Game.player.give_weapon("pulse")
	Game.player.god = true; Game.player.hp = Game.player.stats.v("max_hp"); ui.show_hud(true); Events.run_started.emit()
	Game.arena = Arena.new(); Game.arena.process_mode = PROCESS_MODE_PAUSABLE; add_child(Game.arena); Game.arena.build(0, "rest", Game.rng, "training")
	Game.player.teleport(Training.start_point(chapter)); training = Training.new(); training.main = self; training.chapter = chapter; add_child(training)
	state(Game.State.PLAY); Audio.music("shop"); ui.fade(false, 0.5)
func next_chapter(now: String) -> void: start_training({"move": "fight", "fight": "range"}.get(now, "move"))
func start_run(config: Dictionary) -> void:
	token += 1; var me := token
	await ui.fade(true, 0.3)
	if me != token: return
	_wipe(); Game.new_run(config)
	Game.player = Player.new(); Game.player.process_mode = PROCESS_MODE_PAUSABLE; add_child(Game.player); Cores.apply(Game.run.core, Game.player); Game.player.give_weapon(Game.run.weapon)
	Game.player.hp = Game.player.stats.v("max_hp")
	ui.show_hud(true); Events.run_started.emit()
	Game.run.sector = config.get("sector", 0); Game.run.room = config.get("room", 0)
	_run(me, config.get("kind", "fight"))
func _run(me: int, kind: String) -> void:
	var first := true
	while me == token:
		if Game.run.room == 0 or first: Events.sector_started.emit(Game.run.sector); Audio.music("sector%d" % Game.run.sector)
		first = false
		await _room(me, kind)
		if me != token: return
		if kind == "boss":
			if Game.run.sector == Game.SECTORS.size() - 1:
				if Game.run.loop == 0:
					Game.run["won"] = true
					await get_tree().create_timer(3.0, true, false, true).timeout
					if me != token: return
					finish(true); return
				Game.run.loop += 1; Game.run.sector = 0
			else: Game.run.sector += 1
			Game.run.room = 0; kind = "fight"
			continue
		Game.run.room += 1
		if Game.run.room >= ROOMS_PER_SECTOR: kind = await _portals(me, ["boss"])
		else: kind = await _portals(me, _options())
## endless mode after the win
func continue_run() -> void:
	token += 1; Game.run.loop += 1; Game.run.sector = 0; Game.run.room = 0; state(Game.State.PLAY); ui.show_hud(true); _run(token, "fight")
func _options() -> Array:
	var out := []; var pool := ROOM_KINDS.keys().filter(func(k): return ROOM_KINDS[k].weight > 0.0)
	while out.size() < 3:
		var t := 0.0
		for k in pool: t += ROOM_KINDS[k].weight
		var r := Game.rng.randf() * t
		for k in pool:
			r -= ROOM_KINDS[k].weight
			if r <= 0.0: out.append(k); pool.erase(k); break
	return out
func _portals(me: int, kinds: Array) -> String:
	var o := []
	for k in kinds: o.append(ROOM_KINDS[k].duplicate())
	Game.arena.open_portals(o)
	var i: int = await Game.arena.portal_entered
	if me != token: return ""
	return kinds[clampi(i, 0, kinds.size() - 1)]
func _room(me: int, kind: String) -> void:
	await ui.fade(true, 0.25)
	if me != token: return
	Shots.clear(); Swarm.clear(); FX.clear(); Game.up = Vector3.UP
	for e in Game.enemies.duplicate(): if is_instance_valid(e): e.queue_free()
	Game.enemies.clear()
	if is_instance_valid(Game.arena): Game.arena.queue_free()
	await get_tree().process_frame
	Game.arena = Arena.new(); Game.arena.process_mode = PROCESS_MODE_PAUSABLE; add_child(Game.arena)
	Game.arena.build(Game.run.sector, "fight" if kind == "armory" else kind, Game.rng, Dev.opt("layout", ""))
	Game.player.teleport(Game.arena.player_start); Game.player.invuln = 2.0
	state(Game.State.PLAY); Events.room_started.emit(Game.run.sector, Game.run.room, kind)
	ui.fade(false, 0.5)
	await get_tree().create_timer(1.2, false).timeout
	if me != token: return
	match kind:
		"shop": await _shop(me)
		"boss": await _boss(me)
		_:
			director.start(kind); await director.finished
			if me != token: return
			Events.room_cleared.emit(); Shots.clear_enemy(); Game.arena.cleared(); Game.player.heal(12.0)
			await get_tree().create_timer(1.4, false).timeout
			if me != token: return
			if kind == "armory": await weapon_choice(me)
			else: await upgrade_choice(me, {"kind": "corrupted"} if kind == "trial" else {"min_rarity": 1} if kind == "elite" else {})
func _boss(me: int) -> void:
	Game.arena.set_boss_mode(true); Audio.music("final" if Game.run.sector == 4 else "boss")
	var b := BossDB.make(Game.run.sector); b.position = Game.arena.spawn_point("boss"); Game.arena.add_child(b); b.reset_physics_interpolation()
	Events.boss_started.emit(b)
	await b.died
	if me != token: return
	director.stop(); Events.boss_killed.emit(b); Shots.clear_enemy(); Swarm.clear()
	for e in Game.enemies.duplicate(): if is_instance_valid(e) and e != b: e.die()
	Game.arena.stop_events(); Game.arena.cleared(); Game.player.heal(50.0); Game.run.stardust += 20 + Game.run.sector * 15
	Save.meta.best["sector"] = maxi(Save.meta.best.get("sector", 0), Game.run.sector + 1); Save.store()
	await get_tree().create_timer(4.0, false).timeout
	if me != token or Game.run.sector == 4: return
	await upgrade_choice(me, {"min_rarity": 2, "kind": "boss"})
	if me != token: return
	await weapon_choice(me)
func upgrade_choice(me: int, opts: Dictionary) -> void:
	var ids: Array = UpgradeDB.roll(3, opts)
	if ids.is_empty(): return
	state(Game.State.CHOICE)
	var box := [ids]; var reroll := func() -> Array:
		if Game.run.rerolls <= 0: return []
		Game.run.rerolls -= 1; box[0] = UpgradeDB.roll(3, opts); return box[0].map(UpgradeDB.card)
	var title: String = {"corrupted": "ACCEPT CORRUPTION", "boss": "SPOILS OF THE WARDEN"}.get(opts.get("kind", ""), "EVOLVE")
	var i: int = await ui.choose(title, ids.map(UpgradeDB.card), {"reroll": reroll, "skip": true, "kind": opts.get("kind", "upgrade")})
	if me != token: return
	if i >= 0: UpgradeDB.take(box[0][i])
	else: Game.add_credits(25)
	state(Game.State.PLAY)
func weapon_choice(me: int) -> void:
	var ids := WeaponDB.LIST.keys().filter(func(k): return (WeaponDB.LIST[k].unlock == 0 or Save.meta.unlocks.has("weapon:" + k)) or Game.player.weapons.any(func(w): return w.id == k))
	ids = ids.filter(func(k): return not Game.player.weapons.any(func(w): return w.id == k and w.level >= 5))
	if Game.player.weapons.size() >= 4: ids = ids.filter(func(k): return Game.player.weapons.any(func(w): return w.id == k))
	ids.shuffle(); ids = ids.slice(0, 3)
	if ids.is_empty(): return
	state(Game.State.CHOICE)
	var i: int = await ui.choose("CHOOSE A WEAPON", ids.map(weapon_card), {"skip": true, "kind": "weapon"})
	if me != token: return
	if i >= 0: Game.player.give_weapon(ids[i])
	state(Game.State.PLAY)
func weapon_card(id: String) -> Dictionary:
	var w: Dictionary = WeaponDB.LIST[id]; var lv := 0
	for x in Game.player.weapons: if x.id == id: lv = x.level
	return {"id": id, "title": w.title, "text": w.text if lv == 0 else "Level %d to %d. +25%% damage." % [lv, lv + 1], "rarity": 2, "tags": ["weapon"], "stacks": lv, "max": 5, "icon": "weapon:" + id, "color": w.color}
func _shop(me: int) -> void:
	Audio.music("shop"); var items := []; var price := 1.0 + Game.depth() * 0.09
	for id in UpgradeDB.roll(4, {}):
		var c := UpgradeDB.card(id); items.append(_item(c, int((30 + c.rarity * 28) * price), func(): UpgradeDB.take(id)))
	items.append(_item({"id": "heal", "title": "REPAIR", "text": "Restore 60 health.", "rarity": 0, "tags": [], "icon": "heal"}, int(25 * price), func(): Game.player.heal(60)))
	items.append(_item({"id": "reroll", "title": "LOADED DICE", "text": "+2 rerolls.", "rarity": 1, "tags": [], "icon": "reroll"}, int(30 * price), func(): Game.run.rerolls += 2))
	state(Game.State.CHOICE); await ui.shop(items)
	if me != token: return
	state(Game.State.PLAY); Audio.music("sector%d" % Game.run.sector); Game.arena.cleared()
func _item(card: Dictionary, price: int, act: Callable) -> Dictionary:
	var it := {"id": card.id, "card": card, "price": price, "sold": false}
	it["buy"] = func() -> bool:
		if it.sold or Game.run.credits < it.price: return false
		Game.add_credits(-it.price); it.sold = true; act.call(); return true
	return it
var _change := 0.0             ## parts of a credit, kept for the next kill
func _pay(e, _h) -> void:      ## later sectors have many more enemies, so each one pays less; prices still grow
	_change += e.credits * (2 if Game.arena and Game.arena.kind == "horde" else 1) * Game.player.stats.v("credits") / (1.0 + Game.depth() * 0.12) / Game.pace.count
	var n := int(_change); _change -= n
	if n > 0: Game.add_credits(n)
func _died() -> void:
	Game.state = Game.State.DEAD; Game.slow("death", 0.15, 2.2); token += 1; var me := token; director.stop()
	await get_tree().create_timer(2.4, true, false, true).timeout
	if me == token: finish(false)
func abandon() -> void:
	if Game.run.get("training"): menu(); return
	token += 1; ui.show_pause(false); finish(false)
func finish(won: bool) -> void:
	director.stop(); state(Game.State.WON if won else Game.State.DEAD); get_tree().paused = true; ui.show_hud(false); var r: Dictionary = Game.run; var m: Dictionary = Save.meta
	r.stardust += int(r.kills * 0.12 + Game.depth() * 6) * (1.0 + r.collapse * 0.15) + (150 if won else 0); r.stardust = int(r.stardust)
	m.stardust += r.stardust; m.runs += 1; m.kills += r.kills; m.time += r.time; m.wins += 1 if won else 0
	m.best["depth"] = maxi(m.best.get("depth", 0), int(Game.depth()) + 1); m.best["rank"] = maxi(m.best.get("rank", 0), r.best_rank); m.best["speed"] = maxf(m.best.get("speed", 0), r.top_speed)
	if won: m.collapse = maxi(m.collapse, r.collapse + 1); m.best["time"] = minf(m.best.get("time", INF), r.time)
	Save.store(); Events.run_ended.emit(won); Audio.music("win" if won else "menu")
	if won: ui.show_win(r)
	else: ui.show_death(r)
