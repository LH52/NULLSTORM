class_name UiHudStyle extends UiHudPart
## Right side: rank word, progress, combo, what you just did. Bottom middle: Overdrive and speed
var _rank := 0
var _punch := 0.0
var _drop := 0.0
var _vis := 0.0
var _log: Array = []                  ## [text, points, count, age]
var _combo_p := 0.0
var _combo := 0
var _prog := 0.0
var _charge := 0.0
var _ready_t := 0.0
var _speed := 0.0
func setup() -> void:
	Events.style_event.connect(func(s, pts):
		if _log and _log[-1][0] == s and _log[-1][3] < 1.2: _log[-1][1] += pts; _log[-1][2] += 1; _log[-1][3] = 0.0; _log[-1][4] = 1.0
		else: _log.append([s, pts, 1, 0.0, 1.0]); if _log.size() > 6: _log.pop_front())
func reset() -> void: _log.clear(); _rank = 0; _vis = 0.0
func tick(rt: float) -> void:
	if Style.rank > _rank: _punch = 1.0
	elif Style.rank < _rank: _drop = 1.0
	_rank = Style.rank; _punch = UiKit.ease_to(_punch, 0.0, rt, 5.0); _drop = UiKit.ease_to(_drop, 0.0, rt, 6.0)
	if Style.combo > _combo: _combo_p = 1.0
	_combo = Style.combo; _combo_p = UiKit.ease_to(_combo_p, 0.0, rt, 9.0); _prog = UiKit.ease_to(_prog, Style.progress(), rt, 12.0)
	_vis = UiKit.ease_to(_vis, 1.0 if Style.value > 2.0 or _log else 0.0, rt, 5.0)
	_charge = UiKit.ease_to(_charge, Style.charge, rt, 8.0); _ready_t = _ready_t + rt if Style.charge >= 1.0 else 0.0
	var q := p(); if q: _speed = UiKit.ease_to(_speed, q.velocity.length(), rt, 12.0)
	for l in _log: l[3] += rt; l[4] = UiKit.ease_to(l[4], 0.0, rt, 10.0)
	while _log and _log[0][3] > 2.6: _log.pop_front()
func _draw() -> void:
	if _vis > 0.01: _style()
	_overdrive()
func _style() -> void:
	UiKit.shade(self, Rect2(size.x - 560, size.y * 0.235 - 120, 700, 420), 0.5 * _vis)
	var xr := size.x - 84.0; var y := size.y * 0.235; var c: Color = UiKit.RANK[_rank]; var word: String = Style.RANKS[_rank]; var beat := 1.0 - Audio.beat_phase(); var top := _rank >= 4
	var fs := 46 + _rank * 5; var sc := 1.0 + _punch * 0.9 + (beat * beat * 0.05 if top else 0.0); var w := UiKit.width(word, fs, UiKit.ITALIC)
	UiKit.label(self, Vector2(xr, y - 64), "STYLE", 14, UiKit.a(UiKit.DIM, _vis), UiKit.R)
	draw_set_transform(Vector2(xr, y + _drop * 10.0), -0.02, Vector2(sc, sc))
	if _rank == 5:
		for i in 3: UiKit.text(self, Vector2(-w, 0) + Vector2(sin(t * 31 + i * 2.1), cos(t * 27 + i * 2.1)) * 4.0 * UiKit.flash(), word, fs, UiKit.a([UiKit.CYAN, UiKit.MAGENTA, UiKit.GOLD][i], 0.55 * _vis), UiKit.ITALIC)
	UiKit.text(self, Vector2(-w, 0), word, fs, UiKit.a(c.lerp(Color.WHITE, maxf(_punch, 0.25)), _vis), UiKit.ITALIC)
	draw_set_transform(Vector2.ZERO)
	var bw := 330.0; var r := Rect2(xr - bw, y + 16, bw, 9); UiKit.fill(self, UiKit.slant(r), UiKit.a(c, 0.18 * _vis))
	if _prog > 0.01: UiKit.fill(self, UiKit.slant(Rect2(r.end.x - bw * _prog, r.position.y, bw * _prog, 9)), UiKit.a(c, _vis))
	if _combo > 1:
		var f := clampf(Style._combo_t / 3.0, 0, 1); var cs := int(38 + _combo_p * 16); var cw := UiKit.text(self, Vector2(xr, y + 70), "x%d" % _combo, cs, UiKit.ICE, UiKit.ITALIC, UiKit.R)
		UiKit.label(self, Vector2(xr - cw - 16, y + 68), "COMBO", 15, UiKit.DIM, UiKit.R); draw_rect(Rect2(xr - 130 * f, y + 80, 130 * f, 3), UiKit.a(UiKit.ICE, 0.8))
	var ly := y + 118.0
	for i in range(_log.size() - 1, -1, -1):
		var l: Array = _log[i]; var a := clampf((2.6 - l[3]) * 2.0, 0, 1) * clampf(l[3] * 12.0, 0.2, 1); var e: float = l[4]
		var pw := UiKit.text(self, Vector2(xr + e * 26, ly), "+%d" % roundi(l[1]), 20, UiKit.a(c, a), UiKit.DISP, UiKit.R)
		UiKit.text(self, Vector2(xr - pw - 12 + e * 26, ly), l[0] + (" ×%d" % l[2] if l[2] > 1 else ""), 20, UiKit.a(UiKit.ICE.lerp(c, e), a), UiKit.BOLD, UiKit.R); ly += 29.0
func _overdrive() -> void:
	var cx := size.x / 2; var y := size.y - 88.0; var w := 380.0; var beat := 1.0 - Audio.beat_phase(); var r := Rect2(cx - w / 2, y, w, 12)
	# speed
	UiKit.shade(self, Rect2(cx - 330, y - 110, 660, 220), 0.6)
	var top := clampf(_speed / 60.0, 0, 1); var sc := UiKit.ICE.lerp(UiKit.GOLD, smoothstep(0.4, 0.7, top)).lerp(UiKit.MAGENTA, smoothstep(0.7, 1.0, top)); var fs := 32 + int(top * 14)
	var nw := UiKit.width("%d" % roundi(_speed), fs, UiKit.ITALIC); UiKit.text(self, Vector2(cx, y - 18), "%d" % roundi(_speed), fs, sc, UiKit.ITALIC, UiKit.C); UiKit.label(self, Vector2(cx + nw / 2 + 12, y - 18), "M/S", 15, UiKit.DIM)
	for i in 9:
		var on := top * 9.0 > i; var dx := 62.0 + i * 13.0; var hh := 5.0 + i * 1.4
		for s: float in [-1.0, 1.0]:
			if s > 0: dx += 30.0
			draw_polyline(PackedVector2Array([Vector2(cx + s * dx, y - 27 - hh), Vector2(cx + s * (dx + 6), y - 27), Vector2(cx + s * dx, y - 27 + hh)]), UiKit.a(sc, 0.9) if on else UiKit.a(UiKit.DIM, 0.16), 2.5, true)
	var sh := PackedVector2Array([r.position + Vector2(8, 0), Vector2(r.end.x - 8, r.position.y), Vector2(r.end.x, r.position.y + 6), Vector2(r.end.x - 8, r.end.y), Vector2(r.position.x + 8, r.end.y), Vector2(r.position.x, r.position.y + 6)])
	if Style.active:
		var k := clampf(Style.time_left / maxf(Style.time_total, 0.01), 0, 1); var hc := Color.from_hsv(fmod(t * 0.7, 1.0), 0.6, 1.0); var s2 := 1.0 + beat * 0.06
		UiKit.fill(self, sh, UiKit.a(hc, 0.25)); draw_rect(Rect2(cx - w / 2 * k, y, w * k, 12), hc); draw_set_transform(Vector2(cx, y + 44), 0, Vector2(s2, s2))
		UiKit.text(self, Vector2.ZERO, "OVERDRIVE  %.1f" % Style.time_left, 28, hc.lerp(Color.WHITE, 0.6), UiKit.ITALIC, UiKit.C); draw_set_transform(Vector2.ZERO)
	elif Style.charge >= 1.0:
		var pop := exp(-_ready_t * 4.0); var c := UiKit.MAGENTA.lerp(Color.WHITE, 0.25 + 0.5 * beat * beat + pop); var g := 4.0 * beat + pop * 26.0
		UiKit.fill(self, sh, c); UiKit.outline(self, PackedVector2Array([sh[0] + Vector2(-g, -g), sh[1] + Vector2(g, -g), sh[2] + Vector2(g * 1.4, 0), sh[3] + Vector2(g, g), sh[4] + Vector2(-g, g), sh[5] + Vector2(-g * 1.4, 0)]), UiKit.a(c, 0.7), 2.0)
		var kn := Controls.label("overdrive"); var kw := maxf(32, UiKit.width(kn, 16) + 22); var tw := UiKit.width("OVERDRIVE READY", 23, UiKit.ITALIC); var x0 := cx - (kw + 14 + tw) / 2
		UiKit.key(self, Vector2(x0, y + 24), kn, 32, UiKit.MAGENTA, beat > 0.6); UiKit.text(self, Vector2(x0 + kw + 14, y + 48), "OVERDRIVE READY", 23, c, UiKit.ITALIC)
	else:
		UiKit.fill(self, sh, UiKit.a(UiKit.MAGENTA, 0.25))
		if _charge > 0.01: UiKit.fill(self, UiKit.slant(Rect2(r.position + Vector2(6, 2), Vector2((w - 14) * _charge, 8)), 0.4), UiKit.MAGENTA.lerp(Color.WHITE, 0.15))
		UiKit.label(self, Vector2(cx, y + 34), "OVERDRIVE  %d%%" % int(_charge * 100), 15, UiKit.DIM, UiKit.C)
