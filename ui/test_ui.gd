extends Node
## Test room of the interface: --scene=res://ui/test_ui.gd --page=menu|loadout|weapons|power|records|settings|video|keys|notice|cards|corrupt|legend|weaponcards|shop|pause|death|win|icons
var ui: UI
func _ready() -> void:
	var page: String = Dev.opt("page", "menu"); process_mode = PROCESS_MODE_ALWAYS
	Save.meta.merge({"stardust": 1240, "runs": 37, "wins": 2, "kills": 18342, "time": 41234.0, "collapse": 3, "best": {"depth": 23, "time": 2112.0, "rank": 5, "speed": 71.3, "sector": 5}, "unlocks": {"weapon:swarm": true, "core:berserk": true}}, true)
	Game.new_run({"seed": 4711, "collapse": 2}); Game.run.merge({"sector": 2, "room": 1, "kills": 412, "damage": 184200.0, "time": 1043.0, "top_speed": 63.0, "parries": 17, "best_rank": 4, "credits": 236, "stardust": 184, "killed_by": "void_lancer", "rerolls": 2}, true)
	var c := Camera3D.new(); add_child(c); c.position = Vector3(0, 6, 20); var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.05, 0.02, 0.12); add_child(e)
	for i in 40: var m := MeshInstance3D.new(); m.mesh = BoxMesh.new(); m.mesh.size = Vector3(2, 3 + i % 7 * 2, 2); var s := StandardMaterial3D.new(); s.emission_enabled = true; s.emission = Color.from_hsv(i * 0.08, 0.8, 0.9); m.material_override = s; m.position = Vector3(i % 8 * 6 - 21, 0, -i / 8 * 8); add_child(m)
	var ids := UpgradeDB.LIST.keys(); var n := int(Dev.opt("n", "14")); for i in n: Game.run.upgrades[ids[(i * 7) % ids.size()]] = 1 + (i * i) % 4
	Game.player = Player.new(); add_child(Game.player); Game.player.give_weapon("pulse"); Game.player.process_mode = PROCESS_MODE_DISABLED; c.make_current()
	ui = UI.new(); add_child(ui); await get_tree().process_frame
	var out: String = Dev.opt("out", ""); var list := page.split(",")
	for p in list:
		open(p)
		if list.size() == 1: return
		await get_tree().create_timer(float(Dev.opt("wait", "3.5"))).timeout
		if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(out.path_join(p + ".png")); print("PAGE ", p, " ", Engine.get_frames_per_second(), " fps")
		ui.close_all(); await get_tree().create_timer(0.3).timeout
	OS.kill(OS.get_process_id())
func open(page: String) -> void:
	match page:
		"icons":
			var q := Control.new(); ui.root.add_child(q); q.draw.connect(func(): var i := 0; for k in UiIcons.LIST: UiIcons.draw(q, k, Rect2(40 + (i % 11) * 170, 30 + i / 11 * 170, 104, 104), Color.from_hsv(fmod(i * 0.07, 1), .75, 1)); i += 1)
		"cards": ui.choose("EVOLVE", [_r(0), _r(1), _r(2)], {"reroll": func(): return [_r(3), _r(0), _r(1)], "skip": true})
		"legend": ui.choose("SPOILS OF THE WARDEN", [_r(2), _r(3), _r(3, 1)], {"kind": "boss", "skip": true})
		"corrupt": ui.choose("ACCEPT CORRUPTION", [_r(4), _r(4, 1), _r(4, 2)], {"kind": "corrupted", "skip": true})
		"weaponcards": ui.choose("CHOOSE A WEAPON", WeaponDB.LIST.keys().slice(0, 3).map(func(k): var w: Dictionary = WeaponDB.LIST[k]; return {"id": k, "title": w.title, "text": w.text, "rarity": 2, "tags": ["weapon"], "stacks": 0, "max": 5, "icon": "weapon:" + k, "color": w.color}), {"skip": true, "kind": "weapon"})
		"shop":
			var l := []; for x in [_r(0), _r(1), _r(2), _r(3), {"id": "heal", "title": "REPAIR", "text": "Restore 60 health.", "rarity": 0, "tags": [], "icon": "heal"}, {"id": "reroll", "title": "LOADED DICE", "text": "+2 rerolls.", "rarity": 1, "tags": [], "icon": "reroll"}]: l.append({"id": x.id, "card": x, "price": 60 + l.size() * 47, "sold": l.size() == 1, "buy": func(): return true})
			ui.shop(l)
		"ready", "over":
			Events.run_started.emit(); ui.show_hud(true); Game.state = Game.State.PLAY; Style.value = 1650.0; Style.charge = 1.0; Style.combo = 47; Style._combo_t = 9.0; Game.player.hp = 24.0; Game.player.shield = 30.0
			if page == "over": Style.overdrive()
		"pause": ui.show_pause(true)
		"death": ui.show_death(Game.run)
		"win": ui.show_win(Game.run)
		_:
			ui.show_menu()
			match page:
				"loadout": ui.push(UiLoadout.new())
				"weapons", "power": ui.push(UiLoadout.new()); ui.top().show_tab(1 if page == "weapons" else 2)
				"records": ui.push(UiRecords.new())
				"tutsigns", "tutrun", "tutrange": var tu := UiTutorial.new(); ui.push(tu); tu.items[{"tutsigns": 3, "tutrun": 5, "tutrange": 2}[page]].grab_focus.call_deferred()
				"settings", "video", "keys": ui.push(UiSettings.new()); ui.top().show_page({"settings": 0, "video": 1, "keys": 3}[page])
				"notice": ui.push(UiNotice.new())
func _r(rarity: int, nth := 0) -> Dictionary:
	var l := UpgradeDB.LIST.keys().filter(func(k): return UpgradeDB.LIST[k].rarity == rarity); return UpgradeDB.card(l[(nth * 5 + 3) % l.size()] if l else UpgradeDB.LIST.keys()[nth])
