class_name UiHudLesson extends UiHudPart
## The tutorial: what to do now at the top, the way out at the bottom, and a mark in the world
var tr: Training:
	get: return hud.ui.get_parent().training if is_instance_valid(hud.ui.get_parent().get("training")) else null
var _key := ""
var _in := 0.0
func setup() -> void: bent = false; material = null
func tick(rt: float) -> void:
	var q := tr; if q == null: _key = ""; return
	var k := "%s%d%s" % [q.chapter, q.i, q.over] if q.chapter != "range" else "%s%s" % [p().weapon.id if p() and p().weapon else "", q.full]
	if k != _key: _key = k; _in = 0.0
	_in = minf(1.0, _in + rt * 3.5)
func _draw() -> void:
	var q := tr; if q == null or p() == null: return
	if q.chapter == "range": _range(q)
	elif q.over: _end(q)
	else: _mark(q); _lesson(q)
	var x := size.x / 2; var items := [["interact", "Normal form" if q.full else "Final form"]] if q.chapter == "range" else [["interact", "Skip this lesson"]] if not q.over else []
	items.append(["pause", "Leave the tutorial"]); var w := 0.0
	for s in items: w += maxf(30.0, UiKit.width(Controls.label(s[0]), 15) + 21.0) + UiKit.width(s[1], 18, UiKit.BODY) + 40.0
	x -= w / 2; UiKit.shade(self, Rect2(x - 60, size.y - 90, w + 90, 74), 0.6)
	for s in items: x += UiKit.key(self, Vector2(x, size.y - 68), Controls.label(s[0]), 30, UiKit.DIM) + 10; x += UiKit.text(self, Vector2(x, size.y - 46), s[1], 18, UiKit.ICE, UiKit.BODY) + 30
func _box(w: float, h: float, c: Color) -> Rect2:
	var e := 1.0 - pow(1.0 - _in, 3.0); var r := Rect2(size.x / 2 - w / 2, 54.0 - (1.0 - e) * 30.0, w, h); UiKit.panel(self, r, c, 0.95, 16); return r
func _lesson(q: Training) -> void:
	var l := q.lesson(); if l.is_empty(): return
	var c := UiKit.GREEN if q.ok > 0.0 else UiKit.CYAN; var w := 860.0; var tw := w - 64; var th := UiKit.para(self, Vector2.ZERO, l[3], tw, 21, UiKit.ICE, UiKit.BODY, UiKit.L, -1, false)
	var r := _box(w, 122 + th, c); var x := r.position.x + 32; var y := r.position.y
	UiKit.label(self, Vector2(x, y + 32), "%s  ·  %d OF %d" % [Training.CHAPTERS[q.chapter].title, q.i + 1, Training.LESSONS[q.chapter].size()], 14, UiKit.DIM)
	UiKit.text(self, Vector2(x, y + 78), "DONE" if q.ok > 0.0 else l[1], 38, c if q.ok > 0.0 else UiKit.ICE, UiKit.ITALIC)
	var kw := 0.0; for k in l[2]: kw += maxf(42.0, UiKit.width(Controls.label(k), 21) + 29.4) + 8
	var kx := r.end.x - 32 - kw
	for k in l[2]: kx += UiKit.key(self, Vector2(kx, y + 42), Controls.label(k), 42, c, q.ok > 0.0 or fmod(t, 1.4) < 0.16) + 8
	UiKit.para(self, Vector2(x, y + 94), l[3], tw, 21, UiKit.ICE, UiKit.BODY)
	if l[4] > 1: for k in l[4]: UiKit.fill(self, UiKit.diamond(Vector2(r.end.x - 36 - (l[4] - 1 - k) * 20, y + 27), 7), c if k < q.n else UiKit.a(UiKit.DIM, 0.35))
func _mark(q: Training) -> void:
	var at = q.target(); var cam := p().camera; if at == null or cam == null: return
	at += Vector3.UP * 1.6; var s := cam.unproject_position(at); var d: float = p().center().distance_to(at); var c := UiKit.GOLD; var mid := size / 2
	if cam.is_position_behind(at) or not Rect2(Vector2(70, 70), size - Vector2(140, 200)).has_point(s):
		var v := s - mid
		if cam.is_position_behind(at): v = -v
		if v.length() < 1.0: v = Vector2.DOWN
		v = v.normalized(); var e := mid + v * minf(size.y * 0.34, 380.0); UiKit.fill(self, PackedVector2Array([e + v * 26, e + v.orthogonal() * 15, e - v.orthogonal() * 15]), c); return
	var k := 15.0 + sin(t * 5.0) * 3.0; UiKit.outline(self, UiKit.diamond(s, k + 8), c, 3.0); UiKit.fill(self, UiKit.diamond(s, k * 0.45), c)
	UiKit.label(self, s + Vector2(0, 50), "%d M" % roundi(d), 16, c, UiKit.C)
func _range(q: Training) -> void:
	var w := p().weapon; if w == null: return
	var d: Dictionary = WeaponDB.LIST[w.id]; var c: Color = d.color.lightened(0.2); var wd := 980.0; var tw := wd - 200.0; var rows := [["fire", d.text], ["alt", d.alt]]; var h := 92.0; var hs := []
	if q.full: rows.append(["", "FINAL FORM: " + d.evolve_text])
	for s in rows: var k := maxf(44.0, UiKit.para(self, Vector2.ZERO, s[1], tw, 20, UiKit.ICE, UiKit.BODY, UiKit.L, -1, false) + 12); hs.append(k); h += k
	var r := _box(wd, h + 16, c); var x := r.position.x + 32; var y := r.position.y; var slot := p().slot
	UiIcons.draw(self, "weapon:" + w.id, Rect2(x, y + 22, 50, 50), c); UiKit.text(self, Vector2(x + 70, y + 60), w.title, UiKit.fit(w.title, 520, 38, UiKit.ITALIC), UiKit.ICE, UiKit.ITALIC)
	var n := Controls.label("next_weapon"); var nw := maxf(30.0, UiKit.width(n, 15) + 21.0); UiKit.key(self, Vector2(r.end.x - 32 - nw, y + 30), n, 30, UiKit.DIM); UiKit.label(self, Vector2(r.end.x - 48 - nw, y + 51), "%d OF %d  ·  NEXT" % [slot + 1, p().weapons.size()], 14, UiKit.DIM, UiKit.R)
	y += 88
	for i in rows.size():
		if rows[i][0] != "": UiKit.key(self, Vector2(x, y + 2), Controls.label(rows[i][0]), 34, c)
		UiKit.para(self, Vector2(x + 136, y + 4), rows[i][1], tw, 20, UiKit.GOLD if rows[i][0] == "" else UiKit.ICE, UiKit.BODY); y += hs[i]
func _end(q: Training) -> void:
	var r := _box(860, 178, UiKit.GREEN); var x := r.position.x + 32; var y := r.position.y; var nx := {"move": "fight", "fight": "range"}.get(q.chapter, "") as String
	UiKit.label(self, Vector2(x, y + 34), Training.CHAPTERS[q.chapter].title, 14, UiKit.DIM); UiKit.text(self, Vector2(x, y + 82), "YOU KNOW IT ALL NOW" if nx == "range" else "WELL MOVED", 38, UiKit.GREEN, UiKit.ITALIC)
	var w := UiKit.key(self, Vector2(x, y + 110), Controls.label("jump"), 40, UiKit.GREEN, fmod(t, 1.2) < 0.18); UiKit.text(self, Vector2(x + w + 16, y + 138), "Go on: %s" % Training.CHAPTERS[nx].title.capitalize(), 22, UiKit.ICE, UiKit.BODY)
