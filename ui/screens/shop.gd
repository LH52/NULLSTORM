class_name UiShop extends UiScreen
## The black market. The Broker talks too much
signal done
const LINES := ["Everything here fell out of a dead universe. Mostly.", "No refunds. No receipts. No survivors.", "I knew someone like you. I sold his boots.", "Take your time. I already took everyone else's.", "It only screams when you drop it.", "The price is fair. Fair is extinct.", "You smell like gunpowder and bad decisions. Welcome.", "Touch it and it's yours. Look at it too long and you're its."]
const BOUGHT := ["A pleasure. Yours, mostly.", "Oh, that one. Good luck. Really.", "It likes you. Do not encourage it.", "Sold! The voices stop after a week.", "My favorite customer. Still breathing and everything.", "I was hoping someone stupid would buy that."]
const POOR := ["Credits, darling. Not hope.", "Come back richer, or not at all.", "I don't do charity. I ate charity."]
const EMPTY := ["You bought everything. I feel naked."]
var items: Array = []
var tiles: Array[UiButton] = []
var out: UiButton
var _line := ""
var _lt := 0.0
var _blink := 0.0
var _nextb := 2.0
var _eye := Vector2.ZERO
var _mad := 0.0
var _joy := 0.0
var _credits := 0.0
var _over := false
func build() -> void:
	mood = Color(0.15, 0.2, 0.7); dark = 0.8; _credits = Game.run.credits
	for it in items: var b := UiButton.new("", "plain"); b.sound = ""; b.paint = _tile.bind(it); b.pressed.connect(buy.bind(it)); add_child(b); tiles.append(b)
	out = UiButton.new("LEAVE", "box", Vector2(300, 66)); out.pressed.connect(finish); add_child(out); first = tiles[0] if tiles else out; say(LINES.pick_random()); Audio.play("ui_open")
func layout() -> void:
	var w := minf(size.x - 160, 1900.0); var x0 := (size.x - w) / 2 + 560; var gw := w - 560; var n := ceili(tiles.size() / 2.0); var tw := (gw - (n - 1) * 20) / maxf(n, 1); var th := minf(372.0, (size.y - 400) / 2)
	for i in tiles.size(): tiles[i].size = Vector2(tw, th); tiles[i].position = Vector2(x0 + (i % n) * (tw + 20), 196 + (i / n) * (th + 20))
	out.position = Vector2(x0 + gw - 300, size.y - 122)
func say(s: String) -> void: _line = s; _lt = 0.0
func buy(it: Dictionary) -> void:
	if t < 0.35 or _over: return
	if it.sold: Audio.play("ui_deny"); return
	if it.buy.call(): it.sold = true; Audio.play("ui_buy"); _joy = 1.0; say(EMPTY[0] if items.all(func(i): return i.sold) else BOUGHT.pick_random())
	else: Audio.play("ui_deny"); _mad = 1.0; say(POOR.pick_random())
func buy_all() -> void:
	for it in items: if not it.sold and Game.run.credits >= it.price: it.buy.call(); it.sold = true
func finish() -> void:
	if _over: return
	_over = true; ui.stack.erase(self); ui._mood(); leave(); done.emit()
func back() -> void: finish()
func tick(rt: float) -> void:
	_lt += rt; _nextb -= rt; _blink = move_toward(_blink, 0.0, rt * 6.0); _mad = UiKit.ease_to(_mad, 0.0, rt, 1.2); _joy = UiKit.ease_to(_joy, 0.0, rt, 1.5); _credits = move_toward(UiKit.ease_to(_credits, Game.run.credits, rt, 9.0), Game.run.credits, rt * 3)
	if _nextb < 0.0: _nextb = randf_range(1.5, 5.0); _blink = 1.0
	if _lt > 12.0: say(LINES.pick_random())
	var f := get_viewport().gui_get_focus_owner(); var to := Vector2.ZERO
	if f: to = ((f.global_position + f.size / 2 - Vector2(size.x * 0.17, size.y * 0.42)) / size).limit_length(0.8)
	_eye = _eye.lerp(to, 1.0 - exp(-rt * 7.0))
func _tile(b: UiButton, it: Dictionary) -> void:
	var c: Dictionary = it.card; var col: Color = c.color if c.get("color") is Color else UiKit.RARITY[clampi(c.get("rarity", 0), 0, 4)]; var r := Rect2(Vector2.ZERO, b.size); var s := UiKit.shape(r, 22); var sold: bool = it.sold; var can: bool = Game.run.credits >= it.price; var k := 0.28 if sold else 1.0
	UiKit.fill(b, s, UiKit.a(col.darkened(0.6).lerp(UiKit.INK, 0.5 - 0.3 * b.h), 0.94), Color(0.015, 0.008, 0.045, 0.94)); UiKit.outline(b, s, UiKit.a(col, (0.35 + 0.65 * b.h) * k), 2.0 + b.h * 1.5)
	if b.push > 0.02: UiKit.fill(b, s, UiKit.a(Color.WHITE if can else UiKit.RED, b.push * 0.4))
	var q := minf(96.0, r.size.y * 0.3); UiIcons.draw(b, c.get("icon", c.id), Rect2(28, 28 - b.h * 4, q, q), UiKit.a(col.lightened(0.4), k), c.get("tags", []))
	UiKit.label(b, Vector2(r.size.x - 26, 48), UiKit.RARITY_NAME[clampi(c.get("rarity", 0), 0, 4)] if c.get("tags", []) else "SERVICE", 13, UiKit.a(col.lightened(0.3), k), UiKit.R, 0.1)
	var y := 28 + q + 44; UiKit.text(b, Vector2(28, y), c.title, UiKit.fit(c.title, r.size.x - 56, 25, UiKit.DISP), UiKit.a(Color.WHITE, k), UiKit.DISP)
	var fs := 20; while fs > 15 and UiKit.para(b, Vector2.ZERO, c.text, r.size.x - 56, fs, UiKit.ICE, UiKit.BODY, UiKit.L, -1, false) > r.size.y - y - 76: fs -= 1
	UiKit.para(b, Vector2(28, y + 12), c.text, r.size.x - 56, fs, UiKit.a(UiKit.ICE, 0.85 * k)); var fy := r.size.y - 26
	if sold: UiKit.text(b, Vector2(28, fy), "SOLD", 30, UiKit.a(UiKit.RED, 0.9), UiKit.ITALIC)
	else: UiIcons.draw(b, "coin", Rect2(28, fy - 25, 28, 28), UiKit.GOLD if can else UiKit.RED); UiKit.text(b, Vector2(66, fy), UiKit.num(it.price), 30, UiKit.GOLD if can else UiKit.RED, UiKit.DISP)
func _draw() -> void:
	var w := minf(size.x - 160, 1900.0); var x0 := (size.x - w) / 2; UiKit.text(self, Vector2(x0 + 560, 122), "BLACK MARKET", 62, UiKit.ICE, UiKit.ITALIC); draw_line(Vector2(x0 + 562, 150), Vector2(x0 + w, 150), UiKit.a(UiKit.VIOLET, 0.5), 1.5); draw_line(Vector2(x0 + 562, 150), Vector2(x0 + 742, 150), UiKit.VIOLET, 4.0)
	var cw := UiKit.text(self, Vector2(x0 + w, 122), UiKit.num(roundf(_credits)), 44, UiKit.GOLD, UiKit.DISP, UiKit.R); UiIcons.draw(self, "coin", Rect2(x0 + w - cw - 58, 86, 42, 42), UiKit.GOLD)
	_broker(Vector2(x0 + 250, size.y * 0.42))
	var r := Rect2(x0, size.y * 0.42 + 250, 510, 150); UiKit.panel(self, r, UiKit.VIOLET, 1.0); UiKit.fill(self, PackedVector2Array([r.position + Vector2(230, 1), r.position + Vector2(250, -22), r.position + Vector2(270, 1)]), UiKit.VIOLET)
	UiKit.label(self, r.position + Vector2(26, 36), "THE BROKER", 14, UiKit.VIOLET.lightened(0.4)); UiKit.para(self, r.position + Vector2(26, 52), _line.left(int(_lt * 45)), 458, 23, UiKit.ICE)
func _broker(c: Vector2) -> void:     # a hood full of eyes
	c.y += sin(t * 1.1) * 9.0; var v := UiKit.VIOLET.lerp(UiKit.RED, _mad).lerp(UiKit.GOLD, _joy * 0.7); var tr := 1.0 + _mad * 0.05
	for i in 7: var a := t * 0.25 + i * TAU / 7; var q := c + Vector2(cos(a) * 250, sin(a) * 62 + 30); if sin(a) < 0: UiIcons.draw(self, ["skull", "coin", "eye", "gem", "heart", "dice", "star"][i], Rect2(q - Vector2(17, 17), Vector2(34, 34)), UiKit.a(v, 0.35))
	var hood := PackedVector2Array([Vector2(0, -215), Vector2(92, -150), Vector2(138, -30), Vector2(118, 78), Vector2(212, 190), Vector2(0, 232), Vector2(-212, 190), Vector2(-118, 78), Vector2(-138, -30), Vector2(-92, -150)]); var face := PackedVector2Array([Vector2(0, -142), Vector2(62, -92), Vector2(84, -6), Vector2(54, 82), Vector2(0, 122), Vector2(-54, 82), Vector2(-84, -6), Vector2(-62, -92)])
	var m := Transform2D(0, Vector2(tr, tr), 0, c); UiKit.fill(self, m * hood, Color(0.1, 0.04, 0.24, 0.97), Color(0.02, 0.01, 0.06, 0.6)); UiKit.outline(self, m * hood, UiKit.a(v, 0.85), 3.0)
	for i in range(1, 4): UiKit.outline(self, m * (Transform2D(0, Vector2.ONE * (1.0 + i * 0.13), 0, Vector2.ZERO) * face), UiKit.a(v, 0.32 / i), 1.5)
	UiKit.fill(self, m * face, Color(0.0, 0.0, 0.01, 1)); UiKit.outline(self, m * face, UiKit.a(v, 0.6), 2.0)
	for s: float in [-1.0, 1.0]: draw_polyline(m * PackedVector2Array([Vector2(s * 118, 78), Vector2(s * 70, 150), Vector2(0, 232)]), UiKit.a(v, 0.5), 2.0, true); draw_polyline(m * PackedVector2Array([Vector2(s * 212, 190), Vector2(s * 120, 168), Vector2(s * 70, 150)]), UiKit.a(v, 0.3), 2.0, true)
	var eyes := [[Vector2(0, -58), 1.15, 0.0], [Vector2(-34, -4), 0.9, 0.12], [Vector2(34, -4), 0.9, 0.2], [Vector2(-17, 42), 0.55, 0.3], [Vector2(17, 42), 0.55, 0.05]]
	for e in eyes:
		var open := clampf(1.0 - sin(clampf(_blink * 1.4 - e[2], 0, 1) * PI) * 1.05, 0.04, 1.0) * (1.0 - _joy * 0.45) * (1.0 - _mad * 0.3); var p: Vector2 = c + e[0] + _eye * 7.0; var z: float = e[1] * 17.0
		var lid := PackedVector2Array([p + Vector2(-z * 1.35, 0), p + Vector2(-z * 0.5, -z * 0.75 * open), p + Vector2(z * 0.5, -z * 0.75 * open), p + Vector2(z * 1.35, 0), p + Vector2(z * 0.5, z * 0.75 * open), p + Vector2(-z * 0.5, z * 0.75 * open)])
		UiKit.fill(self, lid, v.lightened(0.55)); if open > 0.4: draw_circle(p + _eye * z * 0.8, z * 0.34, Color(0.02, 0, 0.05), true, -1, true)
	for i in 7: var a := t * 0.25 + i * TAU / 7; var q := c + Vector2(cos(a) * 250, sin(a) * 62 + 30); if sin(a) >= 0: UiIcons.draw(self, ["skull", "coin", "eye", "gem", "heart", "dice", "star"][i], Rect2(q - Vector2(23, 23), Vector2(46, 46)), v.lightened(0.3))
