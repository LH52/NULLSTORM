class_name UiRecords extends UiScreen
## Best results and totals
func build() -> void: first = null
func set_active(x: bool) -> void:
	super(x)
	if x and ui.back: ui.back.goal = Vector2(1.5, 0.35); ui.back.near = 1.5
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0, 0.03, 0.55)); head("RECORDS", "THE NULL REMEMBERS", UiKit.GOLD)
	var m := Save.meta; var b: Dictionary = m.best; var x := margin(); var w := size.x - 2 * x; var big := [["DEEPEST ROOM", str(b.get("depth", 0)), "depth", UiKit.CYAN], ["FASTEST WIN", UiKit.clock(b.get("time", INF)), "time", UiKit.GOLD], ["WINS", str(m.wins), "crown", UiKit.MAGENTA], ["KILLS", UiKit.num(m.kills), "skull", UiKit.RED]]
	var cw := (w - 60) / 4
	for i in 4:
		var k := clampf(t * 3.0 - i * 0.25, 0, 1); var r := Rect2(x + i * (cw + 20), 236 + (1 - k) * 40, cw, 250); UiKit.panel(self, r, big[i][3], k); UiIcons.draw(self, big[i][2], Rect2(r.position + Vector2(28, 30), Vector2(64, 64)), UiKit.a(big[i][3], k))
		UiKit.text(self, r.position + Vector2(26, 180), big[i][1], UiKit.fit(big[i][1], cw - 50, 72, UiKit.ITALIC), UiKit.a(UiKit.ICE, k), UiKit.ITALIC); UiKit.label(self, r.position + Vector2(29, 220), big[i][0], 16, UiKit.a(UiKit.DIM, k))
	var rows := [["Runs", str(m.runs)], ["Time in the storm", UiKit.clock(m.time)], ["Best style", Style.RANKS[clampi(int(b.get("rank", 0)), 0, 5)]], ["Top speed", "%d m/s" % roundi(b.get("speed", 0))], ["Wardens reached", "%d of 5" % int(b.get("sector", 0))], ["Highest collapse open", str(int(m.collapse))], ["Weapons unlocked", "%d of %d" % [WeaponDB.LIST.keys().filter(func(q): return ui.unlocked("weapon", q)).size(), WeaponDB.LIST.size()]], ["Cores unlocked", "%d of %d" % [Cores.LIST.keys().filter(func(q): return ui.unlocked("core", q)).size(), Cores.LIST.size()]]]
	var half := (w - 20) / 2
	for i in rows.size():
		var q := Vector2(x + (i % 2) * (half + 20), 530 + (i / 2) * 68); UiKit.fill(self, UiKit.shape(Rect2(q, Vector2(half, 58)), 12), Color(0.05, 0.05, 0.14, 0.6)); UiKit.text(self, q + Vector2(28, 37), rows[i][0], 23, UiKit.DIM, UiKit.BODY); UiKit.text(self, q + Vector2(half - 28, 38), rows[i][1], 24, UiKit.ICE, UiKit.BOLD, UiKit.R)
	UiKit.foot(self, size, x, [["ESC", "Back"]])
func _input(e: InputEvent) -> void:
	super(e)
	if on and t > 0.2 and e.is_action_pressed("ui_accept"): get_viewport().set_input_as_handled(); back()
