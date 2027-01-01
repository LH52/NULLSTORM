extends Node
## Plays the menus of the real game with fake keys: godot --headless --path . res://ui/test_flow.tscn -- --fresh
var m: Node
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; m = load("res://core/main.gd").new(); get_parent().add_child.call_deferred(m); await _w(1.0)
	_say("title with notice"); await _key(KEY_ENTER); _say("title, flash %s" % Save.setting("flash"))
	await _key(KEY_DOWN); await _key(KEY_ENTER); _say("loadout"); await _key(KEY_ESCAPE); await _key(KEY_UP); await _key(KEY_ENTER); await _w(2.5); _say("in the run")
	await _key(KEY_ESCAPE); _say("paused"); await _key(KEY_DOWN); await _key(KEY_ENTER); _say("settings"); await _key(KEY_ESCAPE); _say("paused again"); await _key(KEY_ESCAPE); _say("playing")
	var got := [-5]; var f := func(): got[0] = await m.ui.choose("EVOLVE", UpgradeDB.roll(3).map(UpgradeDB.card), {"skip": true, "reroll": func(): return UpgradeDB.roll(3).map(UpgradeDB.card)})
	m.state(Game.State.CHOICE); f.call(); await _key(KEY_2); _say("early key, result %d" % got[0]); await _w(0.8); await _key(KEY_R); await _w(1.2); await _key(KEY_3); await _w(0.8); _say("picked %d" % got[0]); m.state(Game.State.PLAY)
	Game.player.god = false; Game.player.invuln = 0.0; Game.player.stats.add("revives", -9.0); Game.player.hurt(9999.0, Vector3.ZERO, "test"); await _w(3.6); _say("dead"); await _key(KEY_R); await _w(2.5); _say("again")
	await _key(KEY_ESCAPE); await _key(KEY_UP); await _key(KEY_ENTER); await _key(KEY_ENTER); await _w(1.0); _say("gave up"); m.finish(true); await _w(1.0); _say("won"); await _key(KEY_ENTER); await _w(2.5); _say("loop %d" % Game.run.loop)
	get_tree().quit()
func _say(s: String) -> void: print("FLOW ", s, " | ", m.ui.stack.map(func(x): return x.get_script().get_global_name()), " state ", Game.State.keys()[Game.state], " paused ", get_tree().paused, " hud ", m.ui.hud.shown)
func _w(x: float) -> void: await get_tree().create_timer(x, true, false, true).timeout
func _key(k: Key) -> void:
	for on in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e); await _w(0.08)
	await _w(0.25)
