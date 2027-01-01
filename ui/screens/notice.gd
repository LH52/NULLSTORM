class_name UiNotice extends UiScreen
## First start: this game flashes a lot. One click makes it calm
var a: UiButton
var b: UiButton
func build() -> void:
	a = UiButton.new("FULL STORM", "box", Vector2(400, 72)); b = UiButton.new("REDUCED FLASHES", "box", Vector2(400, 72)); b.color = UiKit.GREEN
	a.pressed.connect(_go.bind(1.0)); b.pressed.connect(_go.bind(0.15)); add_child(b); add_child(a); first = b
func layout() -> void: b.position = Vector2(size.x / 2 - 420, size.y / 2 + 130); a.position = Vector2(size.x / 2 + 20, size.y / 2 + 130)
func wants_back() -> bool: return false
func _go(f: float) -> void: Save.set_setting("flash", f); Save.meta.seen["light_notice"] = true; Save.store(); ui.pop()
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.005, 0.0, 0.02, 0.8)); var c := size / 2; UiKit.panel(self, Rect2(c - Vector2(520, 250), Vector2(1040, 490)), UiKit.GOLD, 1.0, 26)
	UiIcons.draw(self, "sun", Rect2(c + Vector2(-36, -212), Vector2(72, 72)), UiKit.GOLD); UiKit.text(self, c + Vector2(0, -88), "THIS GAME IS BRIGHT", 46, UiKit.ICE, UiKit.ITALIC, UiKit.C)
	UiKit.para(self, c + Vector2(-400, -50), "NULLSTORM is full of flashing lights and fast patterns. They can cause seizures in people with photosensitive epilepsy.\nReduced flashes keeps the speed, and removes strobing and glitches. You can change it later: Settings, Game.", 800, 23, UiKit.ICE, UiKit.BODY, UiKit.C)
