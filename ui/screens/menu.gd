class_name UiMenu extends UiScreen
## Title screen
var items: Array[UiButton] = []
var _vp: SubViewport
var _logo: TextureRect
var _burst := 1.0
var _word: Control
var _beat := 0
func build() -> void:
	_vp = SubViewport.new(); _vp.transparent_bg = true; _vp.disable_3d = true; _vp.size_2d_override = Vector2i(1160, 300); _vp.size_2d_override_stretch = true; _vp.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(_vp)
	_word = Control.new(); _word.size = Vector2(1160, 300); _vp.add_child(_word); _word.draw.connect(func(): UiKit.text(_word, Vector2(580, 206), "NULLSTORM", 148, Color.WHITE, UiKit.DISP, UiKit.C))
	_logo = TextureRect.new(); _logo.texture = _vp.get_texture(); _logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _logo.mouse_filter = MOUSE_FILTER_IGNORE; _logo.material = UiKit.shader("logo"); _logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; add_child(_logo)
	for d in [["START", "", _start], ["TUTORIAL", "Learn to move, fight and use every weapon", func(): ui.push(UiTutorial.new())], ["LOADOUT", "Cores, weapons, permanent power", func(): ui.push(UiLoadout.new())], ["RECORDS", "What you have done so far", func(): ui.push(UiRecords.new())], ["SETTINGS", "", func(): ui.push(UiSettings.new())], ["QUIT", "The Null can wait", _quit]]:
		var b := UiButton.new(d[0], "menu", Vector2(620, 62)); b.sub = d[1]; b.font_size = 42; b.pressed.connect(d[2]); add_child(b); items.append(b)
	items[0].font_size = 58; items[0].size.y = 88; items[0].color = UiKit.MAGENTA; first = items[0]; ring(items); Events.beat.connect(_on_beat)
func _on_beat(i: int) -> void: if i % 16 == 0: _burst = maxf(_burst, 0.5)
func layout() -> void:
	var x := margin(); _logo.size = Vector2(1160, 300); _logo.position = Vector2(x - 74, size.y * 0.5 - 430); var k := clampf(size.x / 1920.0 * get_viewport().get_stretch_transform().get_scale().x * 1.3, 0.8, 2.6)
	_vp.size = Vector2i(Vector2(1160, 300) * k); _vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var y := size.y * 0.5 - 70
	for b in items: b.position = Vector2(x - 14, y); y += b.size.y + 4
	items[0].sub = ""
func set_active(x: bool) -> void:
	super(x)
	if x and ui.back: ui.back.goal = Vector2(0.62, 0.02); ui.back.near = 1.0
func wants_back() -> bool: return false
func _start() -> void:
	if ui.back: ui.back.rage = 2.0; ui.back.near = 0.25; ui.back.goal = Vector2.ZERO
	_burst = 1.0; Audio.play("portal_enter"); ui.start(); for b in items: b.disabled = true
func _quit() -> void: Save.store(); get_tree().quit()
func tick(rt: float) -> void:
	_burst = UiKit.ease_to(_burst, 0.0, rt, 4.0); var m: ShaderMaterial = _logo.material
	m.set_shader_parameter("clock", t); m.set_shader_parameter("burst", _burst); m.set_shader_parameter("strobe", UiKit.flash()); m.set_shader_parameter("reveal", clampf(t * 1.6 - 0.1, 0, 1)); _logo.pivot_offset = _logo.size / 2; var s := 1.0 + pow(1.0 - Audio.beat_phase(), 4.0) * 0.008; _logo.scale = Vector2(s, s)
func _draw() -> void:
	# dark side so that the words stand out from the disk
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.62, 0), Vector2(size.x * 0.5, size.y), Vector2(0, size.y)]), PackedColorArray([Color(0.01, 0, 0.03, 0.72), Color(0.01, 0, 0.03, 0), Color(0.01, 0, 0.03, 0), Color(0.01, 0, 0.03, 0.82)]))
	var x := margin(); var m := Save.meta; UiKit.label(self, Vector2(x + 4, size.y * 0.5 - 146), "REALITY IS FAILING. BE WORSE.", 20, UiKit.a(UiKit.ICE, clampf(t * 2 - 1.2, 0, 1)), UiKit.L, 0.3)
	# what you start with
	var l := ui.loadout(); var w: Dictionary = WeaponDB.LIST[l.weapon]; var c: Dictionary = Cores.LIST[l.core]; var r := Rect2(size.x - x - 400, size.y - 216, 400, 124); UiKit.panel(self, r, UiKit.CYAN, 0.8)
	UiIcons.draw(self, c.get("icon", l.core), Rect2(r.position + Vector2(20, 18), Vector2(38, 38)), c.get("color", UiKit.CYAN)); UiKit.text(self, r.position + Vector2(74, 45), c.title, UiKit.fit(c.title, 300, 22), UiKit.ICE)
	UiIcons.draw(self, "weapon:" + l.weapon, Rect2(r.position + Vector2(20, 68), Vector2(38, 38)), w.color); UiKit.text(self, r.position + Vector2(74, 95), w.title, UiKit.fit(w.title, 300, 22), UiKit.ICE)
	if l.collapse > 0: UiKit.label(self, r.position + Vector2(376, 45), "COLLAPSE %d" % l.collapse, 14, UiKit.RED, UiKit.R)
	UiKit.dust(self, Vector2(size.x - x, 96), m.stardust, 30, UiKit.GOLD, UiKit.R); UiKit.label(self, Vector2(size.x - x, 122), "STARDUST", 13, UiKit.DIM, UiKit.R)
	UiKit.label(self, Vector2(x + 4, size.y - 60), "V%s" % ProjectSettings.get_setting("application/config/version", "1.0"), 13, UiKit.FAINT)
