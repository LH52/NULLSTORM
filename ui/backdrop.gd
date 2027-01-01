class_name UiBackdrop extends SubViewportContainer
## The black hole behind the title screen. aim() moves it aside for other pages.
var _rect: ColorRect
var _c := Vector2(0.62, 0.02)
var _n := 1.25
var _clock := randf() * 100.0
var goal := Vector2(0.62, 0.02)
var near := 1.0
var rage := 0.0
func _ready() -> void:
	stretch = true; mouse_filter = MOUSE_FILTER_IGNORE; var v := SubViewport.new(); v.disable_3d = true; add_child(v)
	_rect = ColorRect.new(); _rect.material = UiKit.shader("blackhole", {"grain": _noise()}); v.add_child(_rect); _rect.set_anchors_and_offsets_preset(PRESET_FULL_RECT); Events.settings_changed.connect(_quality); _quality()
static var _tex: ImageTexture
static func _noise() -> ImageTexture:
	if _tex: return _tex
	var r := RandomNumberGenerator.new(); r.seed = 7; var a := PackedByteArray(); a.resize(65536); var d := PackedByteArray(); d.resize(131072)
	for i in 65536: a[i] = r.randi() & 255
	for y in 256: for x in 256: d[(y * 256 + x) * 2] = a[y * 256 + x]; d[(y * 256 + x) * 2 + 1] = a[((y + 239) & 255) * 256 + ((x + 219) & 255)]
	_tex = ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_RG8, d)); return _tex
func _quality() -> void:
	var big := get_viewport().get_visible_rect().size.y * get_viewport().get_stretch_transform().get_scale().y > 1300.0
	stretch_shrink = [4, 3, 2 if big else 1, 1][clampi(int(Save.setting("quality")), 0, 3)] if not Dev.on else 2
func _process(delta: float) -> void:
	var rt := UiKit.real(delta); _clock += rt * (1.0 + rage * 4.0); _c = _c.lerp(goal, 1.0 - exp(-rt * 2.6)); _n = UiKit.ease_to(_n, near, rt, 1.8); rage = UiKit.ease_to(rage, 0.0, rt, 1.5)
	var m: ShaderMaterial = _rect.material; var look := (get_global_mouse_position() / get_viewport_rect().size - Vector2(0.5, 0.5)) * 0.05
	m.set_shader_parameter("screen", get_viewport_rect().size); m.set_shader_parameter("center", _c - Vector2(look.x, -look.y)); m.set_shader_parameter("near", _n); m.set_shader_parameter("clock", _clock); m.set_shader_parameter("flashes", UiKit.flash()); m.set_shader_parameter("rage", rage)
