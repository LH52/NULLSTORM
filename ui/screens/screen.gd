class_name UiScreen extends Control
## Base of every full screen page: fades in and out, remembers the focus, real time clock t
var ui: UI
var t := 0.0                          ## seconds since it opened
var on := false                       ## on top of the stack
var vis := 0.0                        ## 0..1
var gone := false
var mood := Color(0.1, 0.25, 0.6)     ## tint of the game behind
var dark := 0.62
var first: Control                    ## gets the focus
var _last: Control

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; modulate.a = 0.0
	build(); resized.connect(layout); layout()
	if on: focus_now()
func build() -> void: pass            ## make the children
func layout() -> void: pass           ## place them for the current size
func tick(_rt: float) -> void: pass
func back() -> void: ui.pop()         ## Escape or B
func set_active(x: bool) -> void:
	on = x
	if x: visible = true
	elif is_inside_tree(): _last = get_viewport().gui_get_focus_owner()
	for b in find_children("*", "", true, false): if b is UiButton: b.enabled_by_screen(x)
	if x and is_node_ready(): focus_now()
func ring(list: Array) -> void:       ## up on the first goes to the last
	for i in list.size(): list[i].focus_neighbor_bottom = list[i].get_path_to(list[(i + 1) % list.size()]); list[i].focus_neighbor_top = list[i].get_path_to(list[i - 1])
func focus_now() -> void:
	var f := _last if is_instance_valid(_last) and is_ancestor_of(_last) else first
	if is_instance_valid(f) and f.is_visible_in_tree():
		if f is UiButton: f.quiet = true
		f.grab_focus()
func leave() -> void:
	gone = true; on = false
	for b in find_children("*", "", true, false): if b is UiButton: b.enabled_by_screen(false)
func _process(delta: float) -> void:
	var rt := UiKit.real(delta); t += rt
	vis = move_toward(vis, 1.0 if on else 0.0, rt * (6.0 if on else 9.0)); modulate.a = vis
	if vis <= 0.0 and not on:
		if gone: queue_free(); return
		visible = false
	tick(rt); queue_redraw()
func _input(e: InputEvent) -> void:
	if not on or t < 0.15: return
	if e.is_action_pressed("ui_cancel") or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B):
		if wants_back(): get_viewport().set_input_as_handled(); Audio.play("ui_back"); back()
	elif e.is_action_pressed("ui_focus_next") or (get_viewport().gui_get_focus_owner() == null and (e.is_action_pressed("ui_down") or e.is_action_pressed("ui_up") or e.is_action_pressed("ui_right") or e.is_action_pressed("ui_left"))):
		if get_viewport().gui_get_focus_owner() == null: focus_now(); get_viewport().set_input_as_handled()
func wants_back() -> bool: return true
## Every page except the title and the cards has the same head
func head(title: String, sub := "", col := UiKit.CYAN) -> void:
	var x := margin(); var k := 1.0 - pow(1.0 - clampf(t * 3.0, 0, 1), 3.0)
	UiKit.text(self, Vector2(x - (1.0 - k) * 60, 128), title, 62, UiKit.ICE, UiKit.ITALIC)
	if sub != "": UiKit.label(self, Vector2(x + 3, 164), sub, 17, UiKit.DIM)
	draw_line(Vector2(x, 186), Vector2(x + (size.x - 2 * x) * k, 186), UiKit.a(col, 0.35), 1.5); draw_line(Vector2(x, 186), Vector2(x + 180 * k, 186), col, 4.0)
func margin() -> float: return maxf(90.0, (size.x - 1740.0) / 2)
