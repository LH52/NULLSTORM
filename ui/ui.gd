class_name UI extends CanvasLayer
## STUB. The UI agent replaces the inside.
func show_menu() -> void: pass                       ## title screen; emits Events.request_start_run
func show_hud(_on: bool) -> void: pass
func choose(_title: String, cards: Array, _opts := {}) -> int:      ## await it. cards: see UpgradeDB.card. opts: {reroll: Callable -> Array of new cards, skip: bool, kind}. Returns the index, or -1 for skip
	await get_tree().create_timer(0.3).timeout
	return 0 if cards else -1
func shop(_items: Array) -> void: await get_tree().create_timer(0.3).timeout     ## await it until the player leaves. items: [{id, card, price, sold, buy: Callable -> bool}]
func show_pause(_on: bool) -> void: pass
func show_death(_run: Dictionary) -> void: pass      ## emits request_start_run / request_menu
func show_win(_run: Dictionary) -> void: pass
func fade(_on: bool, time := 0.4) -> void: await get_tree().create_timer(time).timeout
