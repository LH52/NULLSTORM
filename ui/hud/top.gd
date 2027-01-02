class_name UiHudTop extends UiHudPart
## Top: where you are, upgrades, credits, waves, boss
var boss: Node
var _bhp := 1.0
var _bchunk := 1.0
var _bhold := 0.0
var _bin := 0.0
var _bflash := 0.0
var _sub := ""
var wave := 0
var waves := 0
var _wave_p := 0.0
var _clear := false
var _credits := 0.0
var _cp := 0.0
var _kind := "fight"
var _new := {}                        ## upgrade id -> 1..0
func setup() -> void:
	Events.room_started.connect(func(_s, _r, k): _kind = k; wave = 0; waves = 0; _clear = false; boss = null)
	Events.wave_started.connect(func(i, n): wave = i; waves = n; _wave_p = 1.0)
	Events.room_cleared.connect(func(): _clear = true; _wave_p = 1.0)
	Events.credits_changed.connect(func(_n): _cp = 1.0)
	Events.boss_started.connect(func(b): boss = b; _bin = 0.0; _bhp = 0.0; _bchunk = 0.0; var d: Dictionary = BossDB.LIST[Game.run.sector % BossDB.LIST.size()]; _sub = d.get("sub", ""))
	Events.boss_phase.connect(func(_b, _n): _bflash = 1.0)
	Events.boss_killed.connect(func(_b): boss = null)
	Events.upgrade_taken.connect(func(id, _n): _new[id] = 1.0)
func reset() -> void: boss = null; _credits = 0.0; _new.clear()
func tick(rt: float) -> void:
	_wave_p = UiKit.ease_to(_wave_p, 0.0, rt, 3.0); _cp = UiKit.ease_to(_cp, 0.0, rt, 6.0); _credits = move_toward(UiKit.ease_to(_credits, Game.run.credits, rt, 9.0), Game.run.credits, rt * 3.0); _bflash = UiKit.ease_to(_bflash, 0.0, rt, 3.0)
	for k in _new.keys():
		_new[k] -= rt * 0.8
		if _new[k] <= 0.0: _new.erase(k)
	if is_instance_valid(boss):
		_bin = minf(_bin + rt * 0.8, 1.0); var k := clampf(float(boss.hp) / maxf(boss.max_hp, 1.0), 0, 1); _bhold -= rt
		if k < _bhp - 0.002 and _bin >= 1.0: _bhold = maxf(_bhold, 0.35)
		_bhp = UiKit.ease_to(_bhp, k, rt, 14.0 if _bin >= 1.0 else 3.5)
		if _bchunk < _bhp: _bchunk = _bhp
		elif _bhold <= 0.0: _bchunk = UiKit.ease_to(_bchunk, _bhp, rt, 4.0)
func _draw() -> void:
	var r: Dictionary = Game.run; if r.is_empty(): return
	var x := 84.0; var info: Dictionary = preload("res://core/main.gd").ROOM_KINDS.get(_kind, {})
	# place
	UiKit.shade(self, Rect2(x - 200, -40, 720, 260 + ceilf(r.upgrades.size() / 11.0) * 37), 0.6); UiKit.shade(self, Rect2(size.x - 420, -20, 560, 220), 0.55); UiKit.shade(self, Rect2(size.x / 2 - 260, 10, 520, 205), 0.45)
	UiKit.text(self, Vector2(x, 92), Game.SECTORS[clampi(r.sector, 0, 4)], 25, UiKit.ICE, UiKit.ITALIC)
	for i in 4:
		var q := Vector2(x + 9 + i * 26, 116); var cur: bool = i == (3 if _kind == "boss" else mini(r.room, 2)); var col: Color = info.get("color", UiKit.CYAN) if cur else UiKit.ICE
		var s := UiKit.diamond(q, 9.0 if i == 3 else 7.0)
		if cur or i < r.room: UiKit.fill(self, s, col)
		else: UiKit.outline(self, s, UiKit.FAINT, 1.5)
	UiKit.label(self, Vector2(x + 116, 122), info.get("title", "") + ("  ·  LOOP %d" % r.loop if r.loop > 0 else "") + ("  ·  COLLAPSE %d" % r.collapse if r.collapse > 0 else ""), 15, UiKit.DIM)
	# upgrades
	var i := 0; var per := 11; var ids: Array = r.upgrades.keys()
	for id in ids:
		if i >= 44: break
		var q := Vector2(x + (i % per) * 37, 142 + (i / per) * 37); var d: Dictionary = UpgradeDB.LIST.get(id, {}); var c := UiKit.setting_color(d.get("rarity", 3)); var nw: float = _new.get(id, 0.0); var b := Rect2(q, Vector2(31, 31)).grow(nw * nw * 12)
		UiKit.fill(self, UiKit.shape(b, 7), UiKit.a(c, 0.16 + nw * 0.6)); UiIcons.draw(self, d.get("icon", "evolve" if str(id).begins_with("evolve") else id), b.grow(-5), c.lightened(0.35 + nw * 0.5), d.get("tags", []))
		if r.upgrades[id] > 1: UiKit.text(self, b.end + Vector2(3, 1), str(r.upgrades[id]), 14, Color.WHITE, UiKit.BOLD, UiKit.R)
		i += 1
	# credits and time
	var xr := size.x - 84.0; var cs := 30 + int(_cp * 6); var cw := UiKit.text(self, Vector2(xr, 94), UiKit.num(roundf(_credits)), cs, UiKit.GOLD.lerp(Color.WHITE, _cp * 0.6), UiKit.DISP, UiKit.R)
	UiIcons.draw(self, "coin", Rect2(xr - cw - 40, 69, 28, 28), UiKit.GOLD); UiKit.label(self, Vector2(xr, 122), UiKit.clock(r.time), 16, UiKit.DIM, UiKit.R, 0.06)
	if is_instance_valid(boss): _boss()
	elif waves > 0: _waves()
func _waves() -> void:
	var cx := size.x / 2; var n := Game.enemies.size(); var w := 62.0; var x := cx - waves * w / 2; var c := UiKit.GREEN if _clear else UiKit.ICE
	for i in waves:
		var s := UiKit.slant(Rect2(x + i * w, 72, w - 8, 7 + _wave_p * (6.0 if i == wave - 1 else 0.0)), 0.6)
		UiKit.fill(self, s, c if _clear or i < wave - 1 else (UiKit.RED.lerp(Color.WHITE, 0.2 + _wave_p * 0.8) if i == wave - 1 else UiKit.a(UiKit.DIM, 0.25)))
	UiKit.label(self, Vector2(cx, 108), "CLEAR" if _clear else "WAVE %d / %d" % [wave, waves], 16, c, UiKit.C)
	if not _clear and n > 0: UiKit.label(self, Vector2(cx, 130), "%d LEFT" % n, 15, UiKit.DIM, UiKit.C)
func _boss() -> void:
	var cx := size.x / 2; var w := minf(980.0, size.x * 0.5); var k := 1.0 - pow(1.0 - clampf(_bin * 1.6, 0, 1), 4.0); var c: Color = boss.color if boss.get("color") is Color else UiKit.RED; c = c.lerp(UiKit.RED, 0.45)
	var title: String = BossDB.LIST[Game.run.sector % BossDB.LIST.size()].title
	UiKit.text(self, Vector2(cx, 88), title, 38, Color.WHITE.lerp(c, _bflash), UiKit.ITALIC, UiKit.C)
	var r := Rect2(cx - w / 2 * k, 104, w * k, 20); UiKit.fill(self, UiKit.slant(r.grow(5)), Color(0.01, 0, 0.03, 0.7)); UiKit.fill(self, UiKit.slant(r), UiKit.a(c, 0.16))
	if _bchunk > _bhp + 0.001: UiKit.fill(self, UiKit.slant(Rect2(r.position + Vector2(r.size.x * _bhp, 0), Vector2(r.size.x * (_bchunk - _bhp), 20))), Color(1, 0.95, 0.85))
	if _bhp > 0.002: UiKit.fill(self, UiKit.slant(Rect2(r.position, Vector2(r.size.x * _bhp, 20))), c.lightened(0.35 + _bflash * 0.5), c)
	for m in _marks():
		var mx := r.position.x + r.size.x * float(m); UiKit.fill(self, UiKit.diamond(Vector2(mx + 3, 114), 8), Color.WHITE if _bhp >= m else UiKit.FAINT); draw_line(Vector2(mx + 7, 104), Vector2(mx, 124), UiKit.INK, 3.0)
	_round(cx)
## The round: one mark for each attack, a star for the moment it is spent, and the attack that runs now
func _round(cx: float) -> void:
	if not boss is Boss or boss.mode != "fight": UiKit.label(self, Vector2(cx, 150), _sub, 15, UiKit.DIM, UiKit.C); return
	var l: Array = boss.score(); var n := l.size(); var x := cx - n * 15.0; var open: bool = boss.opening > 0.0
	for i in n + 1:
		var q := Vector2(x + i * 30, 146)
		if i == n: UiKit.fill(self, UiKit.diamond(q, 11.0 if open else 9.0), UiKit.GOLD if open else UiKit.a(UiKit.GOLD, 0.35)); continue
		if i < boss.step or open: UiKit.fill(self, UiKit.diamond(q, 6.0), UiKit.DIM)
		elif i == boss.step and boss.act != "": UiKit.fill(self, UiKit.diamond(q, 8.0), UiKit.RED)
		else: UiKit.outline(self, UiKit.diamond(q, 6.0), UiKit.DIM, 1.5)
	if open:
		var w := 260.0 * clampf(boss.opening / Boss.OPEN_TIME, 0, 1); UiKit.fill(self, UiKit.slant(Rect2(cx - 230, 162, 460, 68)), Color(0.01, 0, 0.03, 0.72)); UiKit.fill(self, UiKit.slant(Rect2(cx - w / 2, 208, w, 8)), UiKit.GOLD); UiKit.text(self, Vector2(cx, 196), "SPENT: HIT IT NOW", 30, UiKit.GOLD, UiKit.ITALIC, UiKit.C)
	elif boss.act != "":
		var d: Array = boss.texts().get(boss.act, [str(boss.act).to_upper(), ""]); UiKit.fill(self, UiKit.slant(Rect2(cx - 230, 162, 460, 68)), Color(0.01, 0, 0.03, 0.72)); UiKit.text(self, Vector2(cx, 192), d[0], 30, Color.WHITE, UiKit.ITALIC, UiKit.C); UiKit.label(self, Vector2(cx, 218), d[1], 20, UiKit.ICE, UiKit.C)
func _marks() -> Array:               ## health shares where a new phase begins
	for n in ["phases_at", "phases"]:
		var v = boss.get(n)
		if v is Array and v and (v[0] is float): return v.filter(func(q): return q > 0.0 and q < 1.0)
	return [0.66, 0.33]
