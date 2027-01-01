class_name UiRow extends UiButton
## A setting: slider, switch or list. Left and right change it, the mouse drags it
signal changed(v)
var kind := "slider"                  ## "slider" "switch" "list"
var value: Variant = 0.0
var lo := 0.0
var hi := 1.0
var step := 0.05
var names := []                       ## list
var show_as := Callable()             ## value -> String
var help := ""
var _drag := false
func _init(text_ := "", kind_ := "slider") -> void: super(text_, "plain", Vector2(1040, 58)); kind = kind_; sound = ""
func _track() -> Rect2: return Rect2(size.x * 0.46, 0, size.x * 0.54 - 120, size.y)
func set_to(v: Variant, snd := true) -> void:
	if kind == "slider": v = clampf(snappedf(v, step), lo, hi)
	if v == value: return
	value = v; changed.emit(v); queue_redraw()
	if snd: Audio.play("ui_hover")
func nudge(d: int) -> void:
	match kind:
		"slider": set_to(float(value) + d * step * (1 if (hi - lo) / step <= 30 else 2 if (hi - lo) / step <= 60 else 5))
		"switch": set_to(not value)
		"list": set_to(posmod(int(value) + d, names.size()))
func press() -> void: push = 1.0; if kind != "slider": nudge(1)
func _gui_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_left", true): nudge(-1); accept_event()
	elif e.is_action_pressed("ui_right", true): nudge(1); accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_drag = e.pressed and kind == "slider"
		if e.pressed:
			if kind == "slider": _at(e.position.x)
			elif kind == "list" and e.position.x > size.x * 0.46: set_to(clampi(int((e.position.x - size.x * 0.46) / (size.x * 0.54) * names.size()), 0, names.size() - 1))
			else: nudge(1)
		accept_event()
	elif e is InputEventMouseMotion and _drag: _at(e.position.x); accept_event()
	elif e.is_action_pressed("ui_accept") and not e.is_echo(): press(); accept_event()
func _at(x: float) -> void: var r := _track(); set_to(lerpf(lo, hi, clampf((x - r.position.x) / r.size.x, 0, 1)), false)
func _draw() -> void:
	var cy := size.y / 2; UiKit.fill(self, UiKit.shape(Rect2(Vector2.ZERO, size), 12), Color(0.04, 0.035, 0.11, 0.78).lerp(Color(0.08, 0.1, 0.24, 0.9), h)); if h > 0.02: UiKit.fill(self, UiKit.slant(Rect2(-6, 8, 6, size.y - 16), 0.2), UiKit.a(color, h))
	UiKit.text(self, Vector2(24 + h * 8, cy + 8), text, 23, UiKit.DIM.lerp(Color.WHITE, maxf(h, 0.35)))
	var x0 := size.x * 0.46; var w := size.x * 0.54 - 24
	match kind:
		"slider":
			var r := _track(); var k := (float(value) - lo) / (hi - lo); UiKit.fill(self, UiKit.slant(Rect2(r.position.x, cy - 4, r.size.x, 8)), UiKit.a(color, 0.2)); UiKit.fill(self, UiKit.slant(Rect2(r.position.x, cy - 4, maxf(r.size.x * k, 2), 8)), color)
			var px := r.position.x + r.size.x * k; UiKit.fill(self, UiKit.slant(Rect2(px - 6, cy - 14 - h * 2, 11, 28 + h * 4), 0.25), Color.WHITE)
			UiKit.text(self, Vector2(size.x - 24, cy + 8), show_as.call(value) if show_as.is_valid() else "%d%%" % roundi(float(value) * 100), 22, UiKit.ICE, UiKit.BOLD, UiKit.R)
		"switch":
			for i in 2: _cell(Rect2(x0 + i * 110, 11, 104, size.y - 22), ["OFF", "ON"][i], bool(value) == (i == 1))
		"list":
			var cw := w / names.size()
			for i in names.size(): _cell(Rect2(x0 + i * cw, 11, cw - 6, size.y - 22), names[i], int(value) == i)
func _cell(r: Rect2, s: String, sel: bool) -> void:
	var p := UiKit.shape(r, 9); UiKit.fill(self, p, UiKit.a(color, 0.92) if sel else UiKit.a(color, 0.08)); UiKit.text(self, r.get_center() + Vector2(0, 6), s, UiKit.fit(s, r.size.x - 12, 17), UiKit.INK if sel else UiKit.DIM, UiKit.BOLD, UiKit.C)
