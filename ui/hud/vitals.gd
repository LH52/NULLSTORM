class_name UiHudVitals extends UiHudPart
## Bottom left: health, shield, dashes, slow time, grapple
var hp := 100.0                       ## shown values run after the real ones
var chunk := 100.0
var _hold := 0.0
var _hurt := 0.0
var _heal := 0.0
var _dash := 0.0
var _focus := 1.0
var _hook_ready := 0.0
func setup() -> void:
	Events.player_hurt.connect(func(_a, _p): _hurt = 1.0; _hold = 0.45)
	Events.player_healed.connect(func(a): if a > 1.5: _heal = 1.0)
	Events.player_dashed.connect(func(_p, _d): _dash = 1.0)
func reset() -> void: hp = 0.0; chunk = 0.0
func tick(rt: float) -> void:
	var q := p(); if q == null: return
	hp = UiKit.ease_to(hp, maxf(q.hp, 0.0), rt, 18.0); _hold -= rt
	if chunk < hp: chunk = hp
	elif _hold <= 0.0: chunk = move_toward(UiKit.ease_to(chunk, hp, rt, 6.0), hp, rt * 6.0)
	_hurt = UiKit.ease_to(_hurt, 0.0, rt, 5.0); _heal = UiKit.ease_to(_heal, 0.0, rt, 3.0); _dash = UiKit.ease_to(_dash, 0.0, rt, 8.0); _focus = UiKit.ease_to(_focus, q.focus, rt, 14.0)
	var was := _hook_ready; _hook_ready = 1.0 - q.grapple_cool
	if was < 1.0 and _hook_ready >= 1.0: _hook_flash = 1.0
	_hook_flash = UiKit.ease_to(_hook_flash, 0.0, rt, 5.0)
var _hook_flash := 0.0
func _draw() -> void:
	var q := p(); if q == null: return
	var x := 84.0; var y := size.y - 92.0; var mx: float = q.stats.v("max_hp"); var k := clampf(hp / mx, 0, 1); var low := k < 0.3; var w := clampf(300.0 + mx * 1.3, 380.0, 560.0)
	var c := UiKit.CYAN.lerp(UiKit.ICE, 0.25)
	if low: c = UiKit.RED.lerp(Color(1, 0.6, 0.5), 0.5 + 0.5 * sin(t * 11.0))
	c = c.lerp(Color(1, 0.3, 0.3), _hurt * 0.8).lerp(UiKit.GREEN, _heal * 0.7)
	# number
	UiKit.shade(self, Rect2(x - 190, y - 190, w + 380, 330), 0.72)
	var shake := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _hurt * 9.0; var fs := 84 + int(_hurt * 14.0)
	var nw := UiKit.text(self, Vector2(x + 2, y - 46) + shake, str(maxi(ceili(hp - 0.01), 0)), fs, c.lightened(0.35), UiKit.ITALIC)
	UiKit.text(self, Vector2(x + nw + 18, y - 47), "/ " + str(roundi(mx)), 24, UiKit.DIM, UiKit.BOLD)
	# shield
	var sm: float = q.stats.v("shield_max")
	if sm > 0.5 or q.shield > 0.5:
		var sk := clampf(q.shield / maxf(sm, q.shield), 0, 1); UiKit.bar(self, Rect2(x + 4, y - 34, w, 8), sk, Color(0.45, 0.6, 1.0))
		UiIcons.draw(self, "shield", Rect2(x + w - 62, y - 66, 24, 24), Color(0.6, 0.75, 1)); UiKit.text(self, Vector2(x + w - 32, y - 46), str(ceili(q.shield)), 24, Color(0.7, 0.82, 1))
	# bar with a tick each 25 points
	var r := Rect2(x, y - 20, w, 24); UiKit.fill(self, UiKit.slant(r.grow(5)), Color(0.01, 0.01, 0.05, 0.55)); UiKit.fill(self, UiKit.slant(r), UiKit.a(c, 0.13))
	var ck := clampf(chunk / mx, 0, 1)
	if ck > k + 0.002: UiKit.fill(self, UiKit.slant(Rect2(r.position + Vector2(w * k, 0), Vector2(w * (ck - k), 24))), Color(1, 1, 1, 0.95).lerp(UiKit.RED, 1.0 - clampf(_hold * 2.2, 0, 1)))
	if k > 0.004: UiKit.fill(self, UiKit.slant(Rect2(r.position, Vector2(w * k, 24))), c.lightened(0.3), c.darkened(0.15))
	for i in range(1, int(mx / 25.0) + 1):
		var tx := r.position.x + w * i * 25.0 / mx
		if tx < r.end.x - 4: draw_line(Vector2(tx + 8.4, r.position.y), Vector2(tx, r.end.y), Color(0.01, 0.01, 0.05, 0.8), 2.5)
	# second row: dashes, slow time, grapple
	var y2 := y + 24.0; var n := int(q.stats.v("dashes")); var pw := minf(44.0, 150.0 / maxf(n, 1)); var px := x - 4
	for i in n:
		var f := clampf(q.dash_charges - i, 0, 1); var pr := Rect2(px, y2, pw - 6, 12)
		UiKit.fill(self, UiKit.slant(pr), UiKit.a(UiKit.CYAN, 0.16))
		if f > 0.01: UiKit.fill(self, UiKit.slant(Rect2(pr.position, Vector2(pr.size.x * f, 12))), (UiKit.ICE if f >= 1.0 else UiKit.a(UiKit.CYAN, 0.5)).lerp(UiKit.MAGENTA, _dash))
		px += pw
	UiKit.label(self, Vector2(x - 8, y2 + 32), "DASH", 15, UiKit.DIM)
	var fx := x + maxf(n * pw, 88.0) + 18; var fw := w - (fx - x) - 62.0; var fc := UiKit.VIOLET.lerp(Color.WHITE, 0.25 + (0.35 if q.focusing else 0.0))
	UiKit.bar(self, Rect2(fx, y2, fw, 12), _focus, fc, UiKit.a(UiKit.VIOLET, 0.22)); UiKit.label(self, Vector2(fx - 5, y2 + 32), "SLOW TIME", 15, UiKit.ICE if q.focusing else UiKit.DIM)
	var hc := Vector2(x + w - 18, y2 + 12); draw_arc(hc, 18, 0, TAU, 32, UiKit.a(UiKit.GREEN, 0.18), 3.0, true)
	if _hook_ready < 1.0: draw_arc(hc, 18, -PI / 2, -PI / 2 + TAU * _hook_ready, 32, UiKit.a(UiKit.GREEN, 0.6), 3.0, true)
	else: draw_arc(hc, 18 + _hook_flash * 14, 0, TAU, 32, UiKit.a(UiKit.GREEN, 0.9), 2.5, true)
	UiIcons.draw(self, "hook", Rect2(hc - Vector2(11, 11), Vector2(22, 22)), UiKit.ICE if _hook_ready >= 1.0 else UiKit.FAINT)
