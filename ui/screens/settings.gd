class_name UiSettings extends UiScreen
## All settings. Everything works at once; saved when the page closes
const PAGES := ["GAME", "VIDEO", "SOUND", "CONTROLS"]
const ROWS := {
	"pace": ["Pace", "list", "CALM: slower, fewer enemies, less shaking. INSANE: everything at once. New enemies follow it at once.", ["CALM", "FAST", "INSANE"]],
	"fov": ["Field of view", "slider", "Wider feels faster.", 80.0, 130.0, 1.0], "crosshair": ["Crosshair", "list", "The mark in the middle.", ["CROSS", "DOT", "RING", "CLAW", "FRAME"]],
	"damage_numbers": ["Damage numbers", "switch", "Show the numbers that fly off enemies."], "shake": ["Camera shake", "slider", "How hard explosions shake the picture.", 0.0, 1.5, 0.05],
	"flash": ["Flashes and strobing", "slider", "For light-sensitive people: turn this down to remove bright flashes, strobing and glitches. 0% turns them off.", 0.0, 1.0, 0.05],
	"motion_blur": ["Motion blur", "switch", "Blurs the picture at high speed."], "speed_lines": ["Speed lines", "switch", "Streaks at the edge of the screen when you are fast."],
	"quality": ["Quality", "list", "Particles, lights, fog and edge smoothing. Lower it first when the game is not smooth.", ["LOW", "MEDIUM", "HIGH", "INSANE"]], "render_scale": ["Render scale", "slider", "Under 100%: faster, sharpened with FSR. Over 100%: smoother picture, much slower.", 0.5, 1.5, 0.05],
	"fullscreen": ["Fullscreen", "switch", "Off: in a window."], "vsync": ["Vertical sync", "switch", "On: no tearing. Off: the fastest reaction."], "max_fps": ["Frame rate limit", "list", "A limit keeps the computer cooler and quieter.", ["OFF", "60", "120", "144", "165", "240"]],
	"master": ["Main volume", "slider", "Everything together.", 0.0, 1.0, 0.05], "music": ["Music", "slider", "The storm moves with it.", 0.0, 1.0, 0.05], "sfx": ["Effects", "slider", "Weapons, hits, explosions.", 0.0, 1.0, 0.05],
	"sens": ["Mouse speed", "slider", "How far a hand movement turns you.", 0.1, 4.0, 0.05], "pad_sens": ["Gamepad speed", "slider", "How fast the right stick turns you.", 0.2, 3.0, 0.05], "invert_y": ["Invert up and down", "switch", "Like an airplane."],
}
const SETS := [["pace", "fov", "crosshair", "damage_numbers", "shake", "flash", "motion_blur", "speed_lines"], ["quality", "render_scale", "fullscreen", "vsync", "max_fps"], ["master", "music", "sfx"], ["sens", "pad_sens", "invert_y"]]
const FPS := [0, 60, 120, 144, 165, 240]
var page := 0
var tabs: Array[UiButton] = []
var rows: Array[UiButton] = []
var binds := {}                       ## action -> button
var reset_b: UiButton
var _listen := ""                     ## waiting for a key for this action
var _note := ""
var _note_t := 0.0

func build() -> void:
	dark = 0.8
	for i in PAGES.size():
		var b := UiButton.new(PAGES[i], "tab", Vector2(230, 54)); b.font_size = 20; b.pressed.connect(show_page.bind(i)); add_child(b); tabs.append(b)
	show_page(page); first = tabs[0]
func set_active(x: bool) -> void:
	super(x)
	if x and ui.back: ui.back.goal = Vector2(1.45, 0.3); ui.back.near = 1.35
func show_page(i: int) -> void:
	page = i
	for b in rows: b.visible = false; b.queue_free()
	rows.clear(); binds.clear(); _listen = ""
	for k in tabs.size(): tabs[k].selected = k == i
	for id in SETS[i]:
		var d: Array = ROWS[id]; var r := UiRow.new(d[0], d[1]); r.help = d[2]; r.value = Save.setting(id)
		if d[1] == "slider":
			r.lo = d[3]; r.hi = d[4]; r.step = d[5]; r.value = float(r.value)
			if id == "fov": r.show_as = func(v): return "%d°" % roundi(v)
			if id in ["sens", "pad_sens"]: r.show_as = func(v): return "%.2f" % v
		elif d[1] == "list": r.names = d[3]; r.value = maxi(FPS.find(int(r.value)), 0) if id == "max_fps" else int(r.value)
		else: r.value = bool(r.value)
		r.changed.connect(func(v): Save.set_setting(id, FPS[v] if id == "max_fps" else v)); add_child(r); rows.append(r)
	if i == 3:
		for a in Controls.NAMES:
			var b := UiButton.new(Controls.NAMES[a], "plain", Vector2(10, 46)); b.paint = _paint_bind.bind(a); b.pressed.connect(func(): _listen = a; _note = ""); add_child(b); rows.append(b); binds[a] = b
		reset_b = UiButton.new("RESET KEYS", "box", Vector2(260, 46)); reset_b.font_size = 18; reset_b.color = UiKit.GOLD; reset_b.pressed.connect(func(): Save.set_setting("binds", {}); say("All keys are back to normal.")); add_child(reset_b); rows.append(reset_b)
	layout()
func say(s: String) -> void: _note = s; _note_t = 4.0
func layout() -> void:
	var x := margin(); var w := size.x - 2 * x; for i in tabs.size(): tabs[i].position = Vector2(x + i * 240, 216)
	var y := 306.0; var n := 0
	for b in rows:
		if b is UiRow: b.size = Vector2(minf(w, 1240), 58); b.position = Vector2(x, y); y += 66
		elif b != reset_b: var cw := (w - 40) / 3; b.size = Vector2(cw, 46); b.position = Vector2(x + (n / 7) * (cw + 20), y + 26 + (n % 7) * 52); n += 1
		else: b.position = Vector2(x + w - 260, 222)
func _paint_bind(b: UiButton, a: String) -> void:
	var wait := _listen == a; UiKit.fill(b, UiKit.shape(Rect2(Vector2.ZERO, b.size), 10), UiKit.a(UiKit.MAGENTA, 0.35) if wait else Color(0.05, 0.05, 0.14, 0.4 + 0.3 * b.h)); UiKit.fill(b, UiKit.slant(Rect2(-6, 7, 6, 32), 0.2), UiKit.a(UiKit.CYAN, b.h))
	UiKit.text(b, Vector2(22 + b.h * 6, 30), Controls.NAMES[a], 20, UiKit.DIM.lerp(Color.WHITE, maxf(b.h, 0.35)))
	if wait: UiKit.label(b, Vector2(b.size.x - 20, 30), "PRESS A KEY", 16, UiKit.a(Color.WHITE, 0.6 + 0.4 * sin(t * 9)), UiKit.R)
	else:
		var s := Controls.label(a); var kw := maxf(34, UiKit.width(s, 17) + 24); UiKit.key(b, Vector2(b.size.x - kw - 12, 6), s, 34, UiKit.GOLD if Save.setting("binds").has(a) else UiKit.CYAN)
func _input(e: InputEvent) -> void:
	if _listen != "" and on:
		var code := ""
		if e is InputEventKey and e.pressed and not e.echo:
			if e.physical_keycode == KEY_ESCAPE: _listen = ""; Audio.play("ui_back"); get_viewport().set_input_as_handled(); return
			code = "key:%d" % (e.physical_keycode if e.physical_keycode != 0 else e.keycode)
		elif e is InputEventMouseButton and e.pressed: code = "mouse:%d" % e.button_index
		elif e is InputEventJoypadButton and e.pressed: _listen = ""; return
		if code != "": bind(_listen, code); _listen = ""; get_viewport().set_input_as_handled()
		return
	super(e)
	if on and e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]: show_page(posmod(page + (1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1), 4)); tabs[page].grab_focus()
func bind(a: String, code: String) -> void:
	var b: Dictionary = Save.setting("binds").duplicate(); var old: String = b.get(a, Controls.ACTIONS[a][0])
	if old == code: return
	for o in Controls.NAMES:                  # the key was used: both swap
		if o != a and b.get(o, Controls.ACTIONS[o][0]) == code: b[o] = old; say("%s now uses %s." % [Controls.NAMES[o], _name(old)])
	b[a] = code
	for o in b.keys(): if b[o] == Controls.ACTIONS[o][0]: b.erase(o)
	Save.set_setting("binds", b); Controls.setup(); Audio.play("ui_buy")
func _name(code: String) -> String:
	var n := int(code.get_slice(":", 1)); return OS.get_keycode_string(n as Key).to_upper() if code.begins_with("key") else {1: "LMB", 2: "RMB", 3: "MMB", 4: "WHEEL UP", 5: "WHEEL DOWN"}.get(n, "MOUSE %d" % n)
func tick(rt: float) -> void: _note_t -= rt
func leave() -> void: super(); Save.store()
func _draw() -> void:
	head("SETTINGS"); var f := get_viewport().gui_get_focus_owner(); var s := ""
	if _note_t > 0.0: s = _note
	elif _listen != "": s = "Press the new key or mouse button. ESC: keep the old one."
	elif f is UiRow: s = f.help
	elif page == 3: s = "Choose an action, then press its new key. A key that is already used gets swapped."
	if s != "": UiKit.text(self, Vector2(margin(), size.y - 96), s, 21, UiKit.GOLD if _note_t > 0 else UiKit.ICE, UiKit.BODY)
	UiKit.foot(self, size, margin(), [["ESC", "Back"]])
