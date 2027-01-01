class_name UiEnd extends UiScreen
## The run is over: lost or won. Counts everything up, one press starts again
const LOST := ["COLLAPSED", "ERASED", "SWALLOWED", "UNMADE", "NULLIFIED"]
const TIPS := ["Speed is armor.", "Punch the shots. Really.", "An empty dash bar is a death wish.", "Overdrive has no heat. Hold the trigger.", "Kill in different ways: the rank climbs faster.", "Slams clear the floor when it gets crowded.", "Dashing makes you untouchable for a moment.", "Stardust buys new weapons in the loadout.", "The grapple also pulls enemies.", "Slow time refills with every kill."]
var run := {}
var won := false
var items: Array[UiButton] = []
var _title := ""
var _tip: String = TIPS.pick_random()
var _bits: Array = []
var _n := 0
var _best: Dictionary = {}
func build() -> void:
	_title = "YOU BROKE THE NULL" if won else LOST.pick_random(); mood = Color(1.0, 0.55, 0.1) if won else Color(0.6, 0.02, 0.12); dark = 0.72 if won else 0.84
	var l := [["CONTINUE INTO THE LOOP", _loop, UiKit.MAGENTA, 560.0], ["MENU", func(): Events.request_menu.emit(), UiKit.CYAN, 260.0]] if won else [["START AGAIN", _again, UiKit.MAGENTA, 460.0], ["LOADOUT", _loadout, UiKit.GOLD, 300.0], ["MENU", func(): Events.request_menu.emit(), UiKit.CYAN, 260.0]]
	for d in l: var b := UiButton.new(d[0], "box", Vector2(d[3], 78)); b.color = d[2]; b.font_size = 30; b.pressed.connect(func(): if t > 0.5: d[1].call()); add_child(b); items.append(b)
	first = items[0]
	if won: for i in 150: _bits.append([Vector2(randf(), randf_range(-1.2, 0.0)), Vector2(randf_range(-0.05, 0.05), randf_range(0.12, 0.45)), randf() * TAU, randf_range(-5, 5), randf_range(7, 20), [UiKit.CYAN, UiKit.MAGENTA, UiKit.GOLD, Color.WHITE, UiKit.VIOLET][i % 5]])
func layout() -> void:
	var x := margin(); for b in items: b.position = Vector2(x, size.y - 176); x += b.size.x + 20
func _again() -> void:
	if not items[0].disabled: items[0].disabled = true; Audio.play("portal_enter"); ui.restart()
func _loadout() -> void: Events.request_menu.emit(); ui.push(UiLoadout.new())
func _loop() -> void: items[0].disabled = true; ui.get_parent().continue_run()
func wants_back() -> bool: return false
func _input(e: InputEvent) -> void:
	super(e)
	if on and not won and t > 0.5 and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_R: get_viewport().set_input_as_handled(); _again()
func _rows() -> Array:
	return [["ROOMS", int(run.get("loop", 0)) * 20 + int(run.get("sector", 0)) * 4 + int(run.get("room", 0)) + 1, "depth", UiKit.CYAN], ["KILLS", run.kills, "skull", UiKit.RED], ["DAMAGE", run.damage, "damage", UiKit.MAGENTA], ["TIME", run.time, "time", UiKit.ICE], ["TOP SPEED", run.top_speed, "boot", UiKit.GREEN], ["PARRIES", run.parries, "shield", UiKit.GOLD], ["BEST STYLE", run.best_rank, "crown", UiKit.RANK[clampi(run.best_rank, 0, 5)]]]
func tick(rt: float) -> void:
	var n := int(clampf((t - 0.7) / 0.13, 0, 7)); if n > _n: _n = n; Audio.play("ui_hover", null, 1.0 + n * 0.08)
	for b in _bits: b[0] += b[1] * rt; b[2] += b[3] * rt; if b[0].y > 1.1: b[0].y = -0.1
func _draw() -> void:
	var x := margin(); var w := size.x - 2 * x; var fl := UiKit.flash(); var c := UiKit.GOLD if won else UiKit.RED; var k := 1.0 - pow(1.0 - clampf(t * 2.2, 0, 1), 4.0)
	if won:
		var mid := Vector2(size.x * 0.5, size.y * 0.2)
		for i in 18: var a := i * TAU / 18 + t * 0.12; var d := size.length(); draw_polygon(PackedVector2Array([mid, mid + Vector2.from_angle(a - 0.07) * d, mid + Vector2.from_angle(a + 0.07) * d]), PackedColorArray([UiKit.a([UiKit.GOLD, UiKit.MAGENTA, UiKit.CYAN][i % 3], 0.16 * k), Color(1, 0.5, 0.1, 0), Color(1, 0.5, 0.1, 0)]))
		for b in _bits: var p: Vector2 = b[0] * size; draw_set_transform(p, b[2], Vector2(1, absf(sin(b[2] * 1.7)) + 0.15)); draw_colored_polygon(PackedVector2Array([Vector2(-b[4], -b[4] * 0.4), Vector2(b[4], 0), Vector2(-b[4] * 0.6, b[4] * 0.6)]), UiKit.a(b[5], 0.8))
		draw_set_transform(Vector2.ZERO)
	# title, torn into slices at first
	var fs := UiKit.fit(_title, w, 150, UiKit.ITALIC); var ty := 212.0; var g := (exp(-t * 3.0) * 60.0 + (14.0 if fmod(t, 2.3) < 0.1 else 0.0)) * (0.2 + 0.8 * fl)
	UiKit.text(self, Vector2(x - 6 - g, ty), _title, fs, UiKit.a(UiKit.CYAN, 0.55 * k), UiKit.ITALIC); UiKit.text(self, Vector2(x + 6 + g, ty + 3), _title, fs, UiKit.a(UiKit.MAGENTA if won else UiKit.RED, 0.75 * k), UiKit.ITALIC); UiKit.text(self, Vector2(x, ty), _title, fs, UiKit.a(UiKit.ICE, k), UiKit.ITALIC)
	draw_rect(Rect2(x, ty + 24, w * k, 3), UiKit.a(c, 0.8)); var by: String = str(run.get("killed_by", "")).replace("_", " ").to_upper(); if by == "": by = "THE NULL" if is_instance_valid(Game.player) and Game.player.dead else "YOURSELF: YOU GAVE UP"
	UiKit.label(self, Vector2(x + 4, ty + 64), "FIVE WARDENS. ALL DEAD. THE STORM IS YOURS." if won else "KILLED BY  " + by, 21, c.lightened(0.3), UiKit.L, 0.12)
	# numbers
	var y := ty + 102; var rows := _rows(); var lw := minf(700.0, w * 0.42); var lh := minf(64.0, (size.y - y - 230) / rows.size())
	for i in rows.size():
		var e := clampf((t - 0.55 - i * 0.13) * 2.2, 0, 1); if e <= 0.0: continue
		var v: float = rows[i][1] * (1.0 - pow(1.0 - e, 3.0)); var s := ""
		match rows[i][0]:
			"TIME": s = UiKit.clock(v)
			"TOP SPEED": s = "%d M/S" % roundi(v)
			"BEST STYLE": s = Style.RANKS[clampi(rows[i][1], 0, 5)]
			_: s = UiKit.num(v)
		var r := Rect2(x + (1 - e) * -40, y + i * lh, lw, lh - 8); UiKit.fill(self, UiKit.shape(r, 12), Color(0.04, 0.03, 0.1, 0.8 * e)); UiKit.fill(self, UiKit.slant(Rect2(r.position, Vector2(6, r.size.y)), 0.0), UiKit.a(rows[i][3], e)); var m := r.position.y + r.size.y / 2
		UiIcons.draw(self, rows[i][2], Rect2(r.position.x + 24, m - 15, 30, 30), UiKit.a(rows[i][3], e)); UiKit.label(self, Vector2(r.position.x + 74, m + 7), rows[i][0], 17, UiKit.a(UiKit.DIM, e)); UiKit.text(self, Vector2(r.end.x - 24, m + 11), s, 30, UiKit.a(UiKit.ICE, e), UiKit.DISP, UiKit.R)
	# stardust and what you carried
	var rx := x + lw + 40; var rw := w - lw - 40; var sk := clampf((t - 1.3) * 1.1, 0, 1); var pr := Rect2(rx, y, rw, 150); UiKit.panel(self, pr, UiKit.GOLD, 1.0, 22); UiKit.label(self, pr.position + Vector2(32, 44), "STARDUST EARNED", 17, UiKit.DIM); var sn := "+" + UiKit.num(roundf(run.stardust * (1.0 - pow(1.0 - sk, 3.0))))
	UiIcons.draw(self, "stardust", Rect2(pr.position + Vector2(30, 64), Vector2(60, 60)), UiKit.GOLD); UiKit.text(self, pr.position + Vector2(106, 118), sn, 64, UiKit.GOLD.lerp(Color.WHITE, 1.0 - sk), UiKit.DISP); UiKit.label(self, Vector2(pr.end.x - 32, pr.position.y + 114), "%s IN TOTAL" % UiKit.num(Save.meta.stardust), 15, UiKit.DIM, UiKit.R)
	var uy := y + 170; var ur := Rect2(rx, uy, rw, rows.size() * lh - 178); UiKit.panel(self, ur, UiKit.MAGENTA, 0.9, 22); UiKit.label(self, ur.position + Vector2(32, 42), "YOUR BUILD", 17, UiKit.DIM); var ids: Array = run.upgrades.keys(); var q := 58.0; var per := int((rw - 60) / q)
	if ids.size() > per * int((ur.size.y - 70) / q): q = 44.0; per = int((rw - 60) / q)
	UiIcons.draw(self, "weapon:" + str(run.weapon), Rect2(ur.end.x - 64, ur.position.y + 18, 36, 36), WeaponDB.LIST.get(run.weapon, {}).get("color", UiKit.CYAN))
	for i in ids.size():
		var b := Rect2(rx + 30 + (i % per) * q, uy + 62 + (i / per) * q, q - 9, q - 9); if b.end.y > ur.end.y - 6: break
		var d: Dictionary = UpgradeDB.LIST.get(ids[i], {}); var uc := UiKit.setting_color(d.get("rarity", 3)); var a := clampf((t - 1.2 - i * 0.03) * 5.0, 0, 1); UiKit.fill(self, UiKit.shape(b, 9), UiKit.a(uc, 0.2 * a)); UiIcons.draw(self, d.get("icon", "evolve"), b.grow(-8), UiKit.a(uc.lightened(0.35), a), d.get("tags", [])); if run.upgrades[ids[i]] > 1: UiKit.text(self, b.end + Vector2(2, 0), "×%d" % run.upgrades[ids[i]], 15, UiKit.a(Color.WHITE, a), UiKit.BOLD, UiKit.R)
	if ids.is_empty(): UiKit.text(self, ur.position + Vector2(32, 92), "Empty hands. Bold.", 22, UiKit.DIM, UiKit.BODY)
	if not won: UiKit.key(self, Vector2(items[0].position.x, size.y - 80), "R", 28, UiKit.DIM); UiKit.text(self, Vector2(items[0].position.x + 42, size.y - 59), "Again. Right now.", 18, UiKit.DIM, UiKit.BODY); UiKit.text(self, Vector2(size.x - x, size.y - 59), _tip, 20, UiKit.DIM, UiKit.BODY, UiKit.R)
