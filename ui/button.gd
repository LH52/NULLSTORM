class_name UiButton extends Control
## One control for everything that can be pressed. Mouse over = focus, so there is always one highlighted thing.
signal pressed
signal focused
var text := "": 
	set(v): text = v; queue_redraw()
var sub := ""
var icon := ""
var color := UiKit.CYAN
var style := "box"                    ## "box", "menu" (big text, no frame), "tab", "plain" (owner draws with paint)
var paint := Callable()               ## func(button) draws the inside
var font_size := 26
var disabled := false
var selected := false                 ## tabs, chosen tiles
var h := 0.0                          ## 0..1 hover
var push := 0.0
var quiet := false                    ## next focus makes no sound
var t := 0.0
var sound := "ui_click"
var _down := false

func _init(text_ := "", style_ := "box", size_ := Vector2(300, 62)) -> void: text = text_; style = style_; size = size_
func _ready() -> void:
	focus_mode = FOCUS_ALL; mouse_filter = MOUSE_FILTER_STOP; mouse_default_cursor_shape = CURSOR_ARROW
	mouse_entered.connect(func(): if not has_focus(): grab_focus())
	focus_entered.connect(func():
		if not quiet: Audio.play("ui_hover")
		quiet = false; focused.emit())
func enabled_by_screen(x: bool) -> void: focus_mode = FOCUS_ALL if x else FOCUS_NONE; mouse_filter = MOUSE_FILTER_STOP if x else MOUSE_FILTER_IGNORE
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: _down = true
		elif _down:
			_down = false
			if Rect2(Vector2.ZERO, size).has_point(e.position): press()
		accept_event()
	elif e.is_action_pressed("ui_accept") and not e.is_echo(): accept_event(); press()
func press() -> void:
	push = 1.0
	if disabled: Audio.play("ui_deny"); return
	if sound != "": Audio.play(sound)
	pressed.emit()
func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	var rt := UiKit.real(delta); t += rt; h = UiKit.ease_to(h, 1.0 if has_focus() else 0.0, rt, 16.0); push = UiKit.ease_to(push, 0.0, rt, 10.0); queue_redraw()
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var c := color if not disabled else UiKit.FAINT
	match style:
		"menu":
			var x := 26.0 * h; var w := UiKit.width(text, font_size, UiKit.ITALIC)
			if h > 0.01:
				UiKit.fill(self, UiKit.slant(Rect2(-12, size.y * 0.06, (w + 96) * h, size.y * 0.88), 0.25), UiKit.a(c, 0.2 * h + push * 0.5)); UiKit.fill(self, UiKit.slant(Rect2(-12, size.y * 0.06, 9, size.y * 0.88), 0.25), UiKit.a(c, h))
			UiKit.text(self, Vector2(14 + x, size.y * 0.5 + font_size * 0.35), text, font_size, UiKit.DIM.lerp(Color.WHITE, h), UiKit.ITALIC)
			if sub != "" and h > 0.05: UiKit.text(self, Vector2(14 + x + w + 80, size.y * 0.5 + 7), sub, 20, UiKit.a(UiKit.DIM, h), UiKit.BODY)
		"tab":
			var on := selected; var k := 1.0 if on else 0.0
			UiKit.label(self, Vector2(size.x / 2, size.y * 0.5 + font_size * 0.35), text, font_size, UiKit.DIM.lerp(Color.WHITE, maxf(k, h)), UiKit.C, 0.08)
			draw_rect(Rect2(0, size.y - 4, size.x, 4), UiKit.a(c, maxf(k, h * 0.45)))
		"box":
			var s := UiKit.shape(r, 14)
			UiKit.fill(self, s, Color(0.04, 0.03, 0.11, 0.88)); 
			if h > 0.01: UiKit.fill(self, s, UiKit.a(c, (0.9 if not disabled else 0.2) * h), UiKit.a(c.darkened(0.25), (0.9 if not disabled else 0.2) * h))
			if push > 0.02: UiKit.fill(self, s, Color(1, 1, 1, push * 0.6))
			UiKit.outline(self, s, UiKit.a(c, 0.55 + 0.45 * h), 2.0)
			var tc := (UiKit.ICE if not disabled else UiKit.DIM).lerp(UiKit.INK if not disabled else UiKit.ICE, h); var fs := UiKit.fit(text, size.x - 36 - (size.y * 0.7 if icon != "" else 0.0), font_size, UiKit.DISP); var w := UiKit.width(text, fs, UiKit.DISP); var x := size.x / 2
			if icon != "": var q := size.y * 0.5; UiIcons.draw(self, icon, Rect2(x - w / 2 - q * 0.65, (size.y - q) / 2, q, q), tc); x += q * 0.65
			UiKit.text(self, Vector2(x, size.y * 0.5 + fs * 0.35), text, fs, tc, UiKit.DISP, UiKit.C)
	if paint.is_valid(): paint.call(self)
