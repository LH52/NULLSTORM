class_name UI extends CanvasLayer
## The whole interface. The functions main.gd uses are at the top; screens are in ui/screens, the HUD in ui/hud.
var glow: CanvasGroup                 ## everything drawn goes through one glow shader
var root: Control                     ## has the size of the screen, parent of the HUD and the screens
var under: Control                    ## shader backgrounds, without glow
var hud: UiHud
var frost: ColorRect
var back: UiBackdrop                  ## the black hole of the title screen
var fader: ColorRect
var stack: Array[UiScreen] = []
var last_config := {}                 ## for a quick restart
var _frost := 0.0
var _fade_tw: Tween
var _applied := {}

func _ready() -> void:
	layer = 60; process_mode = PROCESS_MODE_ALWAYS
	_nav_keys(); _cursor()
	under = _full(Control.new(), self)
	frost = ColorRect.new(); frost.material = UiKit.shader("frost"); frost.mouse_filter = Control.MOUSE_FILTER_IGNORE; _full(frost, under); frost.visible = false
	glow = CanvasGroup.new(); glow.fit_margin = 60; glow.clear_margin = 60; glow.use_mipmaps = true; glow.material = UiKit.shader("glow"); add_child(glow)
	root = Control.new(); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; glow.add_child(root)
	hud = UiHud.new(); hud.ui = self; root.add_child(hud); hud.visible = false
	fader = ColorRect.new(); fader.material = UiKit.shader("fade"); fader.mouse_filter = Control.MOUSE_FILTER_IGNORE; _full(fader, self); fader.visible = false
	get_viewport().size_changed.connect(_resize); _resize()
	Events.settings_changed.connect(apply_settings); apply_settings()
	Events.request_start_run.connect(func(c): last_config = c.duplicate(); last_config.erase("seed"))
func _full(c: Control, parent: Node) -> Control: parent.add_child(c); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
func _resize() -> void:
	var s := get_viewport().get_visible_rect().size; root.size = s
	for m in [fader.material, hud.warp]: m.set_shader_parameter("screen", s)

# ---- the contract ----
func show_menu() -> void:
	if Dev.args.has("scene") and get_parent() == Dev.main: return      # a test scene replaces the game: do not build the title for it
	close_all(); _wipe_in(); push(UiMenu.new())
	if not Save.meta.seen.has("light_notice") and not Dev.on: push(UiNotice.new())
func show_hud(on: bool) -> void:
	if on: close_all()
	hud.show_it(on)
## cards: see UpgradeDB.card. opts: {reroll: Callable -> Array of new cards, skip: bool, kind}. Returns the index, or -1 for skip
func choose(title: String, cards: Array, opts := {}) -> int:
	if cards.is_empty(): return -1
	var s := UiChoose.new(); s.title = title; s.cards = cards; s.opts = opts; push(s)
	if Dev.bot: get_tree().create_timer(0.5, true, false, true).timeout.connect(func(): if is_instance_valid(s): s.pick(0, true))
	var i: int = await s.done
	return i
func shop(items: Array) -> void:
	var s := UiShop.new(); s.items = items; push(s)
	if Dev.bot: get_tree().create_timer(0.5, true, false, true).timeout.connect(func(): if is_instance_valid(s): s.buy_all(); s.finish())
	await s.done
func show_pause(on: bool) -> void:
	if on: push(UiPause.new())
	else: close_all()
func show_death(run: Dictionary) -> void: close_all(); _wipe_in(); var s := UiEnd.new(); s.run = run; s.won = false; push(s)
func show_win(run: Dictionary) -> void: close_all(); _wipe_in(); var s := UiEnd.new(); s.run = run; s.won = true; push(s)
## Covers the screen (on) or opens it again. Real time, also while paused
func fade(on: bool, time := 0.4) -> void:
	_fade_to(1.0 if on else 0.0, time, 1.0 if on else -1.0)
	await get_tree().create_timer(time, true, false, true).timeout

# ---- loadout, kept in the save file ----
func loadout() -> Dictionary:
	var l: Dictionary = Save.meta.get("loadout", {}); var w: String = l.get("weapon", "pulse"); var c: String = l.get("core", Cores.LIST.keys()[0])
	if not WeaponDB.LIST.has(w) or not unlocked("weapon", w): w = WeaponDB.LIST.keys()[0]
	if not Cores.LIST.has(c) or not unlocked("core", c): c = Cores.LIST.keys()[0]
	return {"weapon": w, "core": c, "collapse": clampi(int(l.get("collapse", 0)), 0, int(Save.meta.collapse)), "daily": bool(l.get("daily", false))}
func set_loadout(k: String, v) -> void: var l := loadout(); l[k] = v; Save.meta["loadout"] = l
func unlocked(kind: String, id: String) -> bool:
	return int((WeaponDB.LIST if kind == "weapon" else Cores.LIST)[id].get("unlock", 0)) == 0 or Save.meta.unlocks.has(kind + ":" + id)
static func daily_seed() -> int: var d := Time.get_date_dict_from_system(); return int(d.year) * 10000 + int(d.month) * 100 + int(d.day)
func start() -> void:
	var l := loadout(); Save.store(); Events.request_start_run.emit({"weapon": l.weapon, "core": l.core, "collapse": l.collapse, "seed": daily_seed() if l.daily else 0})
func restart() -> void:
	if last_config.is_empty(): start()
	else: Events.request_start_run.emit(last_config.duplicate())

# ---- screens ----
func push(s: UiScreen) -> void:
	if stack: stack[-1].set_active(false)
	s.ui = self; stack.append(s); root.add_child(s); s.set_active(true); _mood()
func pop() -> void:
	if stack.is_empty(): return
	var s: UiScreen = stack.pop_back(); s.leave()
	if stack: stack[-1].set_active(true)
	_mood()
func close_all() -> void:
	for s in stack: s.leave()
	stack.clear(); _mood()
func top() -> UiScreen: return stack[-1] if stack else null
func _mood() -> void:
	var menu := stack.any(func(s): return s is UiMenu)
	if menu and back == null: back = UiBackdrop.new(); _full(back, under)
	elif not menu and back: back.queue_free(); back = null
	hud.dim = 0.0 if stack else 1.0
func _process(delta: float) -> void:
	var rt := UiKit.real(delta); var want := 1.0 if stack and back == null else 0.0
	_frost = move_toward(_frost, want, rt * 5.0); frost.visible = _frost > 0.0
	if frost.visible:
		frost.material.set_shader_parameter("amount", smoothstep(0.0, 1.0, _frost))
		var c: Color = stack[-1].mood if stack else Color(0.1, 0.2, 0.5)
		_tint = _tint.lerp(c, 1.0 - exp(-rt * 6.0)); frost.material.set_shader_parameter("tint", _tint); frost.material.set_shader_parameter("dark", stack[-1].dark if stack else 0.5)
	split = UiKit.ease_to(split, 0.0, rt, 5.0); glow.material.set_shader_parameter("split", split)
var _tint := Color(0.1, 0.2, 0.5)
var split := 0.0                      ## color split of the whole interface, falls back to 0
func _fade_to(v: float, time: float, side: float) -> void:
	if _fade_tw: _fade_tw.kill()
	fader.visible = true; var m: ShaderMaterial = fader.material; var now: float = m.get_shader_parameter("cover") if m.get_shader_parameter("cover") != null else 0.0
	if is_equal_approx(now, v) and v == 1.0: return
	m.set_shader_parameter("side", side)
	_fade_tw = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_fade_tw.tween_method(func(x: float): m.set_shader_parameter("cover", x), now, v, maxf(time * 0.95, 0.01))
	if v == 0.0: _fade_tw.tween_callback(func(): fader.visible = false)
func _wipe_in() -> void:
	fader.material.set_shader_parameter("cover", 1.0); _fade_to(0.0, 0.55, -1.0)

# ---- settings ----
func _changed(k: String, v) -> bool:
	if _applied.get(k) == v and _applied.has(k): return false
	_applied[k] = v; return true
func apply_settings() -> void:
	var vp := get_viewport(); var q := clampi(int(Save.setting("quality")), 0, 3); var s := clampf(float(Save.setting("render_scale")), 0.5, 2.0)
	if _changed("scale", s):
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if s < 0.999 else Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = s
	if _changed("quality", q):
		vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
		vp.screen_space_aa = [Viewport.SCREEN_SPACE_AA_DISABLED, Viewport.SCREEN_SPACE_AA_FXAA, Viewport.SCREEN_SPACE_AA_SMAA, Viewport.SCREEN_SPACE_AA_SMAA][q]
		vp.anisotropic_filtering_level = [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_16X][q]
		glow.material.set_shader_parameter("glow", 0.35 if q == 0 else 0.6)
	if _changed("max_fps", int(Save.setting("max_fps"))): Engine.max_fps = int(Save.setting("max_fps"))
	if _changed("binds", str(Save.setting("binds"))): Controls.setup()
	if Dev.on or DisplayServer.get_name() == "headless": return
	if _changed("vsync", bool(Save.setting("vsync"))): DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if Save.setting("vsync") else DisplayServer.VSYNC_DISABLED)
	if _changed("fullscreen", bool(Save.setting("fullscreen"))):
		if Save.setting("fullscreen"): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED); var scr := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
			var size := Vector2i(Vector2(scr.size) * 0.8); DisplayServer.window_set_size(size); DisplayServer.window_set_position(scr.position + (scr.size - size) / 2)
func _nav_keys() -> void:             # WASD also moves through the menus
	for p in [["ui_up", KEY_W], ["ui_down", KEY_S], ["ui_left", KEY_A], ["ui_right", KEY_D]]:
		var e := InputEventKey.new(); e.physical_keycode = p[1]
		if not InputMap.action_has_event(p[0], e): InputMap.action_add_event(p[0], e)
func _cursor() -> void:
	if DisplayServer.get_name() == "headless": return
	var n := 36; var im := Image.create_empty(n, n, false, Image.FORMAT_RGBA8); var tri := PackedVector2Array([Vector2(3, 3), Vector2(27, 14), Vector2(15.5, 16.5), Vector2(11, 28)])
	for y in n: for x in n:
		var p := Vector2(x + 0.5, y + 0.5); var d := INF
		for i in 4: d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, tri[i], tri[(i + 1) % 4])))
		var inside := Geometry2D.is_point_in_polygon(p, tri); var e := clampf(2.1 - d, 0, 1)
		var c := Color(0.03, 0.02, 0.1, 0.85) if inside else Color(0, 0, 0, 0)
		c = c.lerp(Color(0.55, 1, 1, 1), e)
		if not inside: c = c.blend(Color(0.1, 0.9, 1, clampf(0.35 - d * 0.05, 0, 1) * (1 - e))) if d < 7 else c
		im.set_pixel(x, y, c)
	Input.set_custom_mouse_cursor(ImageTexture.create_from_image(im), Input.CURSOR_ARROW, Vector2(3, 3))
