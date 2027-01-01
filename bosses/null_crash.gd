class_name NullCrash extends CanvasLayer
## The Null "crashes" the game: the picture freezes, a polite message lies to you, then the screen itself breaks and falls.
var t := 0.0
var pic: TextureRect
var box: Panel
var bar: ColorRect
var text: Label
var m: ShaderMaterial
func _ready() -> void:
	layer = 90; process_mode = PROCESS_MODE_ALWAYS; var img: Image = null
	if DisplayServer.get_name() != "headless": img = get_viewport().get_texture().get_image()
	pic = TextureRect.new(); pic.set_anchors_preset(Control.PRESET_FULL_RECT); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.mouse_filter = Control.MOUSE_FILTER_IGNORE; m = BossFX.mat("shards"); pic.material = m; add_child(pic)
	if img: pic.texture = ImageTexture.create_from_image(img)
	box = Panel.new(); var s := StyleBoxFlat.new(); s.bg_color = Color(.02, .01, .04, .96); s.border_color = Color(.8, .7, 1); s.set_border_width_all(2); s.border_width_top = 26; box.add_theme_stylebox_override("panel", s); box.set_anchors_preset(Control.PRESET_CENTER); box.size = Vector2(620, 220); box.position = -box.size / 2.0 + Vector2(960, 540); box.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(box)
	text = Label.new(); text.position = Vector2(34, 52); text.add_theme_font_size_override("font_size", 25); text.text = "NULLSTORM has stopped responding.\n\nLooking for reality ..."; box.add_child(text); bar = ColorRect.new(); bar.position = Vector2(34, 172); bar.size = Vector2(0, 14); bar.color = Color(.8, .7, 1); box.add_child(bar); box.hide()
func _process(d: float) -> void:
	t += d / maxf(Engine.time_scale, .001); if Game.state == Game.State.MENU or Game.state == Game.State.DEAD: queue_free(); return
	var v := get_viewport().get_visible_rect().size; box.position = (v - box.size) * .5
	m.set_shader_parameter("gray", clampf(t * 3.0, 0, .85)); box.visible = t > .3 and t < 1.75; bar.size.x = 552.0 * minf(1.0, floorf((t - .3) * 9.0) / 10.0)
	if t > 1.25: text.text = "NULLSTORM has stopped responding.\n\nReality not found.   I SEE YOU."; box.position += Vector2(randf_range(-9, 9), randf_range(-4, 4)) * float(t > 1.5)
	if t > 1.75: m.set_shader_parameter("go", clampf((t - 1.75) / 1.3, .002, 1.0))
	if t > 3.05: queue_free()
