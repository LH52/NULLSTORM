class_name UiHudAnnounce extends UiHudPart
## Big words: letters slam in one by one, breathe, and get cut apart. Also the card when a room begins
var _q: Array = []                    ## waiting: {text, sub, color, big}
var _now := {}
var _a := 0.0
func setup() -> void:
	Events.announce.connect(func(s, sub, c): say(s, sub, c))
	Events.room_started.connect(func(s, r, k):
		_q.clear(); _now = {}; var i: Dictionary = preload("res://core/main.gd").ROOM_KINDS.get(k, {})
		if r == 0 and k != "boss": say(Game.SECTORS[s], "SECTOR %d  ·  %s" % [s + 1, i.get("title", "")], Game.accent_a, 2.6, 92)
		elif k != "boss": say(i.get("title", ""), i.get("text", ""), i.get("color", UiKit.CYAN), 1.9, 70))
	Events.boss_started.connect(func(_b): var d: Dictionary = BossDB.LIST[Game.run.sector % BossDB.LIST.size()]; _q.clear(); _now = {}; say(d.title, d.get("sub", ""), UiKit.RED, 3.0, 110))
	Events.room_cleared.connect(func(): _q.clear(); _now = {}; say("CLEAR", "", UiKit.GREEN, 1.2, 84))
	Events.wave_started.connect(func(i, n): if i > 1: say("FINAL WAVE" if i == n else "WAVE %d" % i, "", UiKit.RED if i == n else UiKit.ICE, 1.1, 58))
	Events.overdrive_started.connect(func(): _q.clear(); _now = {}; say("OVERDRIVE", "", UiKit.MAGENTA, 1.1, 120))
func reset() -> void: _q.clear(); _now = {}
func say(s: String, sub := "", c := UiKit.CYAN, time := 1.9, big := 76) -> void:
	if s == "": return
	if _q and _q[-1].text == s or _now.get("text", "") == s and _a < 1.0: return
	_q.append({"text": s, "sub": sub, "color": c, "time": time, "size": big}); if _q.size() > 3: _q.pop_front()
func tick(rt: float) -> void:
	if _now: _a += rt * (1.6 if _q else 1.0); if _a > _now.time + 0.35: _now = {}
	if _now.is_empty() and _q and Game.playing(): _now = _q.pop_front(); _a = 0.0
func _draw() -> void:
	if _now.is_empty(): return
	var s: String = _now.text; var fs := UiKit.fit(s, size.x * 0.6, _now.size, UiKit.ITALIC); var c: Color = _now.color; var n := s.length(); var cy := size.y * 0.3; var out := clampf((_a - _now.time) / 0.35, 0, 1); var track := 6.0 + _a * 7.0 + out * out * 260.0
	var total := -track
	for i in n: total += UiKit.ITALIC.get_char_size(s.unicode_at(i), fs).x + track
	var x := size.x / 2 - total / 2; var fl := UiKit.flash()
	# a dark band so that it can be read over any chaos
	var bk := clampf(_a * 7.0, 0, 1) * (1.0 - out); var bh := (fs * 0.72) * bk
	var mid := PackedColorArray([Color(0, 0, 0.03, 0), Color(0, 0, 0.03, 0.5 * bk), Color(0, 0, 0.03, 0.5 * bk), Color(0, 0, 0.03, 0)]); var wd := total * 0.5 + 300.0; var cx := size.x / 2; var by := cy - fs * 0.36
	if bh > 0.5: for h: float in [-1.0, 1.0]: draw_polygon(PackedVector2Array([Vector2(cx + h * wd, by - bh), Vector2(cx, by - bh), Vector2(cx, by + bh), Vector2(cx + h * wd, by + bh)]), mid)
	for i in n:
		var ch := s[i]; var cw := UiKit.ITALIC.get_char_size(s.unicode_at(i), fs).x; var k := clampf((_a - i * 0.022) / 0.16, 0, 1); var e := 1.0 - pow(1.0 - k, 3.0); var sc := lerpf(3.2, 1.0, e); var al := k * (1.0 - out)
		if k > 0.0:
			var at := Vector2(x + cw / 2, cy); var hot := exp(-maxf(_a - i * 0.022 - 0.1, 0.0) * 7.0)
			draw_set_transform(at, (1.0 - e) * 0.3, Vector2(sc, sc * (1.0 - out * 0.9))); var g := (hot * 9.0 + out * 30.0) * fl
			if g > 0.5: UiKit.text(self, Vector2(-cw / 2 - g, 0), ch, fs, UiKit.a(UiKit.CYAN, al * 0.6), UiKit.ITALIC); UiKit.text(self, Vector2(-cw / 2 + g, 0), ch, fs, UiKit.a(UiKit.MAGENTA, al * 0.6), UiKit.ITALIC)
			UiKit.text(self, Vector2(-cw / 2, 0), ch, fs, UiKit.a(c.lerp(Color.WHITE, 0.35 + hot * 0.65), al), UiKit.ITALIC)
		x += cw + track
	draw_set_transform(Vector2.ZERO)
	var lw := total * 0.5 * clampf((_a - 0.12) * 4.0, 0, 1) * (1.0 - out); draw_rect(Rect2(cx - lw, cy + 18, lw * 2, 3), UiKit.a(c, 0.9))
	if _now.sub != "": UiKit.label(self, Vector2(cx, cy + 52), _now.sub.to_upper() if _now.sub.length() < 30 else _now.sub, 20, UiKit.a(UiKit.ICE, clampf((_a - 0.25) * 5.0, 0, 1) * (1.0 - out)), UiKit.C, 0.1)
