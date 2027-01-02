class_name UiLoadout extends UiScreen
## Choose core and weapon, buy permanent power, set the collapse level and the daily seed
const TABS := ["CORE", "WEAPON", "POWER"]
var tab := 0
var tabs: Array[UiButton] = []
var tiles: Array[UiButton] = []
var ids: Array = []
var look := ""                        ## shown in the details
var _ask := ""
var _ask_t := 0.0
var _pop := 0.0
var _show := 0.0
var collapse: UiRow
var daily: UiRow
var go: UiButton
var _power = null                     ## the Meta class, when it exists
func build() -> void:
	if ResourceLoader.exists("res://upgrades/meta.gd"): _power = load("res://upgrades/meta.gd")
	for i in TABS.size():
		if i == 2 and _power == null: continue
		var b := UiButton.new(TABS[i], "tab", Vector2(230, 54)); b.font_size = 20; b.pressed.connect(show_tab.bind(i)); add_child(b); tabs.append(b)
	var l := ui.loadout(); var names := []
	for i in mini(int(Save.meta.collapse), 9) + 1: names.append(str(i))
	collapse = UiRow.new("Collapse level", "list"); collapse.names = names; collapse.value = mini(l.collapse, names.size() - 1); collapse.color = UiKit.RED; collapse.changed.connect(func(v): ui.set_loadout("collapse", v)); add_child(collapse)
	daily = UiRow.new("Storm of the day", "switch"); daily.value = l.daily; daily.color = UiKit.GOLD; daily.changed.connect(func(v): ui.set_loadout("daily", v)); add_child(daily)
	go = UiButton.new("START", "box", Vector2(340, 130)); go.color = UiKit.MAGENTA; go.font_size = 46; go.sound = "portal_enter"; go.pressed.connect(func(): ui.start(); go.disabled = true); add_child(go)
	show_tab(0)
func set_active(x: bool) -> void:
	super(x)
	if x and ui.back: ui.back.goal = Vector2(0.9, -0.5); ui.back.near = 0.72
func leave() -> void: super(); Save.store()
func show_tab(i: int) -> void:
	tab = i; _ask = ""; _show = 0.0
	for b in tiles: b.visible = false; b.queue_free()
	tiles.clear(); ids = [Cores.LIST, WeaponDB.LIST, _power.LIST if _power else {}][i].keys()
	for k in tabs.size(): tabs[k].selected = k == i
	for id in ids:
		var b := UiButton.new("", "plain"); b.sound = ""; b.paint = _tile.bind(id); b.pressed.connect(_press.bind(id)); b.focused.connect(func(): look = id; _show = 0.0; if _ask != id: _ask = ""); add_child(b); tiles.append(b)
	var l := ui.loadout(); look = [l.core, l.weapon, ids[0] if ids else ""][i]; var at := maxi(ids.find(look), 0)
	first = tiles[at] if tiles else tabs[0]; layout()
	if is_inside_tree() and on and t > 0.1: first.quiet = true; first.grab_focus()
func layout() -> void:
	var x := margin(); var w := size.x - 2 * x; for i in tabs.size(): tabs[i].position = Vector2(x + i * 240, 216)
	var gw := w - 640.0; var cols := 4 if gw > 900 else 3
	if tab == 0: cols = 3
	var rowsn := ceili(tiles.size() / float(cols)); var tw := (gw - (cols - 1) * 18) / cols; var th := minf(226.0, (size.y - 306 - 226 - (rowsn - 1) * 18) / maxf(rowsn, 1))
	for i in tiles.size(): tiles[i].size = Vector2(tw, th); tiles[i].position = Vector2(x + (i % cols) * (tw + 18), 300 + (i / cols) * (th + 18))
	var y := size.y - 206; go.position = Vector2(x + w - 340, y); var rw := w - 340 - 24
	collapse.size = Vector2(rw, 60); collapse.position = Vector2(x, y); daily.size = Vector2(rw, 60); daily.position = Vector2(x, y + 70)
func _info(id: String) -> Dictionary: return [Cores.LIST, WeaponDB.LIST, _power.LIST if _power else {}][tab].get(id, {})
func _kind() -> String: return ["core", "weapon", "meta"][tab]
func _has(id: String) -> bool: return tab == 2 or ui.unlocked(_kind(), id)
func _price(id: String) -> int: return _power.cost(id) if tab == 2 else int(_info(id).get("unlock", 0))
func _equipped(id: String) -> bool: var l := ui.loadout(); return (tab == 0 and l.core == id) or (tab == 1 and l.weapon == id)
func _color(id: String) -> Color: return _info(id).get("color", UiKit.GOLD)
func _icon(id: String) -> String: return "weapon:" + id if tab == 1 else _info(id).get("icon", id)
func _press(id: String) -> void:
	if _has(id) and tab < 2: ui.set_loadout(_kind(), id); Audio.play("ui_click"); _pop = 1.0; return
	var c := _price(id)
	if c < 0: Audio.play("ui_deny"); return
	if Save.meta.stardust < c: Audio.play("ui_deny"); _ask = ""; return
	if _ask != id: _ask = id; _ask_t = 3.0; Audio.play("ui_click"); return
	_ask = ""
	if tab == 2: _power.buy(id)
	else: Save.meta.stardust -= c; Save.meta.unlocks[_kind() + ":" + id] = true; ui.set_loadout(_kind(), id); Save.store()
	Audio.play("ui_buy"); _pop = 1.0; ui.split = 0.01
func tick(rt: float) -> void:
	_pop = UiKit.ease_to(_pop, 0.0, rt, 4.0); _show = minf(_show + rt * 5.0, 1.0); _ask_t -= rt
	if _ask_t <= 0.0: _ask = ""
func _tile(b: UiButton, id: String) -> void:
	var c := _color(id); var has := _has(id); var eq := _equipped(id); var r := Rect2(Vector2.ZERO, b.size); var s := UiKit.shape(r, 20); var lift := b.h * 6.0; var info := _info(id); var dim := 1.0 if has else 0.45
	UiKit.fill(b, s, c.darkened(0.55).lerp(UiKit.INK, 0.6 - 0.35 * b.h) * Color(1, 1, 1, 0.92), Color(0.015, 0.008, 0.045, 0.92)); UiKit.outline(b, s, UiKit.a(c, (0.3 if has else 0.15) + 0.7 * maxf(b.h, 1.0 if eq else 0.0)), 2.0 + (1.5 if eq else 0.0))
	if b.push > 0.02: UiKit.fill(b, s, UiKit.a(Color.WHITE, b.push * 0.4))
	var q := minf(r.size.y - 94.0, 104.0)
	if tab == 1: UiIcons.draw(b, _icon(id), Rect2(4, 4 - lift, r.size.x - 8, r.size.y - 58), UiKit.a(c, dim))
	else: UiIcons.draw(b, _icon(id), Rect2((r.size.x - q) / 2, (r.size.y - 60 - q) / 2 - lift + 2, q, q), UiKit.a(c.lightened(0.35), dim), [], 0.95)
	var ti: String = info.get("title", id); UiKit.text(b, Vector2(r.size.x / 2, r.size.y - (42 if tab == 1 else 48)), ti, UiKit.fit(ti, r.size.x - 36, 23), UiKit.a(UiKit.ICE, 0.55 + 0.45 * maxf(b.h, dim)), UiKit.BOLD, UiKit.C)
	var fy := r.size.y - (16 if tab == 1 else 20)
	if tab == 2:
		var n: int = _power.level(id); var mx: int = info.max
		for i in mx:
			var d := Vector2(r.size.x / 2 - (mx - 1) * 11 + i * 22, fy - 6)
			if i < n: UiKit.fill(b, UiKit.diamond(d, 8), c)
			else: UiKit.outline(b, UiKit.diamond(d, 7), UiKit.a(c, 0.4), 1.5)
	elif eq: UiKit.label(b, Vector2(r.size.x / 2, fy), "EQUIPPED", 14, c.lightened(0.3), UiKit.C)
	elif not has: UiKit.dust(b, Vector2(r.size.x / 2, fy), _price(id), 19, UiKit.GOLD if Save.meta.stardust >= _price(id) else UiKit.DIM, UiKit.C); UiIcons.draw(b, "lock", Rect2(r.size.x - 42, 14, 24, 24), UiKit.DIM)
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0, 0.03, 0.5)); head("LOADOUT", "", UiKit.MAGENTA); var x := margin(); var xr := size.x - x
	UiKit.dust(self, Vector2(xr, 124), Save.meta.stardust, 38, UiKit.GOLD.lerp(Color.WHITE, _pop), UiKit.R); UiKit.label(self, Vector2(xr, 156), "STARDUST", 13, UiKit.DIM, UiKit.R)
	if look == "": return
	var d := _info(look); var c := _color(look); var r := Rect2(xr - 616, 216, 616, size.y - 216 - 226); UiKit.panel(self, r, c, 1.0, 26); var px := r.position.x + 36 + (1 - _show) * 24; var w := r.size.x - 72; var y := r.position.y; var al := _show
	if tab != 1: UiIcons.draw(self, _icon(look), Rect2(r.end.x - 190, r.end.y - 190, 160, 160), UiKit.a(c, 0.6 * al))
	var ti: String = d.get("title", look)
	UiKit.text(self, Vector2(px, y + 74), ti, UiKit.fit(ti, w, 42, UiKit.ITALIC), UiKit.a(UiKit.ICE, al), UiKit.ITALIC); y += 96
	y += UiKit.para(self, Vector2(px, y), d.get("text", ""), w, 24, UiKit.a(UiKit.ICE, al)) + 20
	if d.has("alt"): draw_line(Vector2(px, y), Vector2(px + w, y), UiKit.a(c, 0.25), 1.5); y += 18; UiKit.key(self, Vector2(px, y), Controls.label("alt"), 30, c); y += UiKit.para(self, Vector2(px + 76, y), d.alt, w - 76, 21, UiKit.a(UiKit.DIM, al)) + 20
	for p: String in d.get("perks", []):
		var bad := p.begins_with("-") or p.contains("less") or p.contains("faster") and p.contains("heat"); UiKit.fill(self, UiKit.diamond(Vector2(px + 8, y + 15), 6), UiKit.RED if bad else c); y += UiKit.para(self, Vector2(px + 30, y), p, w - 30, 21, UiKit.a(UiKit.ICE if not bad else Color(1, 0.65, 0.65), al)) + 10
	if d.has("evolve_title"): draw_line(Vector2(px, y), Vector2(px + w, y), UiKit.a(c, 0.25), 1.5); UiKit.label(self, Vector2(px, y + 34), "EVOLVES AT LEVEL 5: " + d.evolve_title, 15, UiKit.GOLD, UiKit.L, 0.06)
	if tab == 1:                          # the weapon, as large as the text leaves room for
		var top := y + 50.0; var room := Rect2(px - 20, top, w + 40, r.end.y - 62 - top); if room.size.y > 90: UiIcons.draw(self, _icon(look), room, UiKit.a(c, al))
	# what a press does
	var fy := r.end.y - 34.0; var cost := _price(look)
	if tab < 2 and _equipped(look): UiIcons.draw(self, "check", Rect2(px, fy - 22, 26, 26), c); UiKit.label(self, Vector2(px + 40, fy), "EQUIPPED", 20, c.lightened(0.3))
	elif tab < 2 and _has(look): UiKit.label(self, Vector2(px, fy), "PRESS TO EQUIP", 20, UiKit.ICE)
	elif cost < 0: UiKit.label(self, Vector2(px, fy), "COMPLETE", 20, c)
	else:
		var ok: bool = Save.meta.stardust >= cost; var q := UiKit.dust(self, Vector2(px, fy), cost, 32, UiKit.GOLD if ok else UiKit.RED)
		UiKit.label(self, Vector2(px + q + 24, fy - 2), "PRESS AGAIN TO BUY" if _ask == look else "PRESS TO UNLOCK" if ok and tab < 2 else "PRESS TO BUY" if ok else "%d MORE NEEDED" % (cost - Save.meta.stardust), 18, UiKit.ICE if _ask != look else UiKit.GOLD.lerp(Color.WHITE, 0.5 + 0.5 * sin(t * 12)), UiKit.L, 0.08)
	var f := get_viewport().gui_get_focus_owner(); var tip := ""
	if f == collapse: tip = "More enemies, more damage, more stardust. Win a run to open the next level." if collapse.names.size() > 1 else "Win a run to open level 1: harder enemies, more stardust."
	elif f == daily: tip = "The same rooms and choices all day, for everyone. Changes at midnight."
	UiKit.foot(self, size, x, [["ESC", "Back"]]); if tip != "": UiKit.text(self, Vector2(x + 190, size.y - 45), tip, 19, UiKit.ICE, UiKit.BODY)
