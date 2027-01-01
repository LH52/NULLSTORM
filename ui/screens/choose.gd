class_name UiChoose extends UiScreen
## Pick one of three. Emits done(index), -1 for skip
signal done(i: int)
var title := "EVOLVE"
var cards: Array = []
var opts := {}
var list: Array[UiCard] = []
var reroll: UiButton
var skip: UiButton
var _closing := -1.0
var _result := -1
var _lock := 0.35                     ## no accidental clicks out of a fight
var corrupt := false

func build() -> void:
	corrupt = opts.get("kind", "") == "corrupted"; mood = Color(0.7, 0.02, 0.15) if corrupt else Color(0.7, 0.45, 0.1) if opts.get("kind", "") == "boss" else Color(0.08, 0.3, 0.7); dark = 0.66
	for i in cards.size():
		var c := UiCard.new(cards[i]); c.index = i; c.delay = 0.05 + i * 0.09; c.from_rot = [-0.6, 0.15, 0.6][i % 3]; c.at = Vector2(size.x / 2, size.y + 700); c.pressed.connect(pick.bind(i)); add_child(c); list.append(c)
	if opts.has("reroll"): reroll = UiButton.new("", "box", Vector2(300, 58)); reroll.icon = "reroll"; reroll.color = UiKit.CYAN; reroll.font_size = 22; reroll.pressed.connect(do_reroll); add_child(reroll); _count()
	if opts.get("skip", false):
		skip = UiButton.new("SKIP  +25" if opts.get("kind", "") != "weapon" else "SKIP", "box", Vector2(300, 58)); skip.icon = "coin" if opts.get("kind", "") != "weapon" else ""; skip.color = UiKit.GOLD; skip.font_size = 22; skip.pressed.connect(pick.bind(-1)); add_child(skip)
	first = list[mini(1, list.size() - 1)]
func layout() -> void:
	var gap := 462.0; var cy := size.y * 0.5 + 8
	for i in list.size(): list[i].pos = Vector2(size.x / 2 + (i - (list.size() - 1) / 2.0) * gap, cy); list[i].rescale()
	var b := [reroll, skip].filter(func(x): return x != null); var x0 := size.x / 2 - (b.size() * 330 - 30) / 2.0
	for i in b.size(): b[i].position = Vector2(x0 + i * 330, cy + 364)
func _count() -> void:
	var n: int = Game.run.get("rerolls", 0); reroll.text = "REROLL  ×%d" % n; reroll.disabled = n <= 0
func locked() -> bool: return t < _lock or _closing >= 0.0 or list.any(func(c): return not c.swap.is_empty())
func pick(i: int, force := false) -> void:
	if (locked() and not force) or _closing >= 0.0 or i >= list.size(): return
	_result = i; _closing = 0.0
	if i >= 0: Audio.play("ui_open"); ui.split = 0.012
	for k in list.size():
		if k == i: list[k].leave_as("picked"); list[k].pos = Vector2(size.x / 2, size.y / 2)
		else: list[k].leave_as("dropped"); list[k].pos.y += 190
	for b in [reroll, skip]: if b: b.visible = false
func do_reroll() -> void:
	if locked(): return
	var fresh: Array = opts.reroll.call()
	if fresh.is_empty(): Audio.play("ui_deny"); return
	Audio.play("reroll"); cards = fresh
	for i in mini(list.size(), fresh.size()): list[i].flip_to(fresh[i], i * 0.07)
	_count()
func tick(rt: float) -> void:
	if _closing >= 0.0:
		_closing += rt
		if _closing > 0.42 and not gone: gone = true; ui.stack.erase(self); ui._mood(); leave(); done.emit(_result)
func wants_back() -> bool: return false
func _input(e: InputEvent) -> void:
	super(e)
	if not on or not e.is_pressed() or e.is_echo(): return
	for i in list.size():
		if e is InputEventKey and (e.physical_keycode == KEY_1 + i or e.physical_keycode == KEY_KP_1 + i): get_viewport().set_input_as_handled(); pick(i); return
	if reroll and ((e is InputEventKey and e.physical_keycode == KEY_R) or (e is InputEventJoypadButton and e.button_index == JOY_BUTTON_X)): get_viewport().set_input_as_handled(); reroll.press()
func _draw() -> void:
	var cx := size.x / 2; var k := 1.0 - pow(1.0 - clampf(t * 2.5, 0, 1), 4.0); var c := UiKit.RED if corrupt else UiKit.GOLD if opts.get("kind", "") == "boss" else UiKit.CYAN; var y := size.y * 0.5 - 388; var out := clampf(1.0 - _closing * 5.0, 0, 1) if _closing >= 0 else 1.0
	var off := Vector2.ZERO; if corrupt and fmod(t, 1.3) < 0.12: off = Vector2(randf_range(-12, 12), 0) * UiKit.flash()
	var fs := 66; var w := UiKit.width(title, fs, UiKit.ITALIC)
	if corrupt: UiKit.text(self, Vector2(cx - 6, y) + off, title, fs, UiKit.a(UiKit.CYAN, 0.5 * out), UiKit.ITALIC, UiKit.C); UiKit.text(self, Vector2(cx + 6, y) - off, title, fs, UiKit.a(UiKit.RED, 0.8 * out), UiKit.ITALIC, UiKit.C)
	UiKit.text(self, Vector2(cx, y), title, fs, UiKit.a(UiKit.ICE, k * out), UiKit.ITALIC, UiKit.C)
	for s: float in [-1.0, 1.0]: draw_line(Vector2(cx + s * (w / 2 + 50), y - 24), Vector2(cx + s * (w / 2 + 50 + 340 * k), y - 24), UiKit.a(c, 0.8 * out), 3.0); UiKit.fill(self, UiKit.diamond(Vector2(cx + s * (w / 2 + 34), y - 24), 8), UiKit.a(c, out))
	var sub: String = {"corrupted": "Power now. The price never leaves.", "boss": "Take what it no longer needs.", "weapon": "You can carry four. Take one again to level it up."}.get(opts.get("kind", ""), "Take one. Break the run.")
	UiKit.text(self, Vector2(cx, y + 36), sub, 22, UiKit.a(UiKit.DIM, k * out), UiKit.BODY, UiKit.C)
	for i in list.size():
		if list[i].delay < -0.35 and _closing < 0: UiKit.key(self, list[i].at + Vector2(-17, 312), str(i + 1), 34, list[i].tone(), list[i].has_focus())
	if reroll and _closing < 0: UiKit.key(self, reroll.position + Vector2(-46, 12), "R", 34, UiKit.CYAN)
