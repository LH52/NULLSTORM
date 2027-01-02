class_name UiHudCenter extends UiHudPart
## Crosshair, hit marks, where damage comes from, arrows to the last enemies. Not bent: it must be exactly in the middle
var _hit := 0.0
var _crit := 0.0
var _kill := 0.0
var _weak := 0.0
var _bloom := 0.0
var _hurts: Array = []                ## [position, age, strength]
var _spread := 6.0
var _hook := 0.0
var _hook_t := 0.0
var _hook_ok := false
var _deny := 0.0
func setup() -> void:
	bent = false
	Events.hit_landed.connect(func(_e, h):
		if h.source == "enemy" or h.source == "world": return
		_hit = 1.0
		if h.crit: _crit = 1.0
		if h.weak: _weak = 1.0)
	Events.enemy_killed.connect(func(_e, h): if h == null or h.source != "world": _kill = 1.0)
	Events.weapon_fired.connect(func(_w, alt): _bloom = minf(_bloom + (0.35 if not alt else 0.7), 1.0))
	Events.player_hurt.connect(func(a, from): _hurts.append([from, 0.0, clampf(a / 20.0, 0.5, 1.5)]); if _hurts.size() > 6: _hurts.pop_front())
func reset() -> void: _hurts.clear()
func tick(rt: float) -> void:
	_hit = move_toward(_hit, 0.0, rt * 5.5); _crit = move_toward(_crit, 0.0, rt * 4.0); _kill = move_toward(_kill, 0.0, rt * 2.8); _weak = move_toward(_weak, 0.0, rt * 4.0); _bloom = UiKit.ease_to(_bloom, 0.0, rt, 9.0)
	for h in _hurts: h[1] += rt
	while _hurts and _hurts[0][1] > 1.3: _hurts.pop_front()
	var q := p(); if q == null: return
	var v := minf(q.velocity.length() / 30.0, 1.0); _spread = UiKit.ease_to(_spread, 6.0 + v * 7.0 + _bloom * 13.0 + (0.0 if q.is_on_floor() else 4.0), rt, 20.0)
	_hook_t -= rt
	if _hook_t <= 0.0 and Game.playing() and q.is_inside_tree():      # what would the grapple reach? A few times per second is enough
		_hook_t = 0.08; _hook_ok = false
		if q.grapple_cool <= 0.0 and not q.grappling:
			_hook_ok = not q.grapple_hint.is_empty()
	_hook = UiKit.ease_to(_hook, 1.0 if _hook_ok else 0.0, rt, 14.0)
func _draw() -> void:
	var q := p(); if q == null or q.camera == null: return
	var c := size / 2; var w := q.weapon; var col := UiKit.ICE; var s := _spread; var shade := Color(0, 0, 0, 0.45)
	if w and w.overheated: col = UiKit.RED
	match int(Save.setting("crosshair")):
		0:
			for i in 4: var d := Vector2.from_angle(i * PI / 2); draw_line(c + d * s, c + d * (s + 11), shade, 5.0, true); draw_line(c + d * s, c + d * (s + 11), col, 2.4, true)
			draw_circle(c, 1.8, col, true, -1, true)
		1: draw_circle(c, 5.0, shade, true, -1, true); draw_circle(c, 3.2, col, true, -1, true)
		2: draw_arc(c, 8 + s, 0, TAU, 40, shade, 5.0, true); draw_arc(c, 8 + s, 0, TAU, 40, col, 2.2, true); draw_circle(c, 2.0, col, true, -1, true)
		3:
			for i in 3:
				var d := Vector2.from_angle(-PI / 2 + i * TAU / 3); var o := d.orthogonal(); var pts := PackedVector2Array([c + d * (s + 10) + o * 6, c + d * (s + 3), c + d * (s + 10) - o * 6]); draw_polyline(pts, shade, 5.0, true); draw_polyline(pts, col, 2.4, true)
			draw_circle(c, 1.8, col, true, -1, true)
		4:
			for m: float in [-1.0, 1.0]:
				var x := m * (s + 12); var pts := PackedVector2Array([c + Vector2(x - m * 6, -11), c + Vector2(x, -11), c + Vector2(x, 11), c + Vector2(x - m * 6, 11)]); draw_polyline(pts, shade, 5.0, true); draw_polyline(pts, col, 2.4, true)
			draw_circle(c, 2.0, col, true, -1, true)
	# heat around it, on the right; what the weapon is charging on the left
	if w:
		if w.heat > 0.03 and not Style.active:
			var hc: Color = UiKit.ICE.lerp(Color(1, 0.6, 0.1), smoothstep(0.35, 0.75, w.heat)).lerp(UiKit.RED, smoothstep(0.75, 1.0, w.heat)); if w.overheated and fmod(t, 0.2) < 0.1: hc = Color.WHITE
			draw_arc(c, 46, -0.9, 0.9, 24, UiKit.a(hc, 0.16), 4.0, true); draw_arc(c, 46, 0.9 - 1.8 * minf(w.heat, 1), 0.9, 24, UiKit.a(hc, 0.9), 4.0, true)
			if w.overheated: UiKit.label(self, c + Vector2(0, 84), "OVERHEATED", 14, hc, UiKit.C)
		var hi := w.hint(); if hi: UiKit.label(self, c + Vector2(0, 112), hi[0], 15, UiKit.a(hi[1], .85), UiKit.C)
		var ch = w.get("charge")
		if ch is float and ch > 0.02: draw_arc(c, 46, PI - 0.9, PI + 0.9, 24, UiKit.a(w.color, 0.16), 4.0, true); draw_arc(c, 46, PI - 0.9, PI - 0.9 + 1.8 * minf(ch, 1.0), 24, w.color.lightened(0.3 if ch < 1.0 else 0.8), 4.0, true)
	if _hook > 0.02:                                                   # grapple possible: small green claws
		for i in 3: var d := Vector2.from_angle(PI / 2 + i * TAU / 3); var e := c + d * (30.0 - _hook * 4.0); var o := d.orthogonal() * 4.5; draw_polyline(PackedVector2Array([e + o + d * 4, e, e - o + d * 4]), UiKit.a(UiKit.GREEN, 0.9 * _hook), 2.4, true)
	if _hit > 0.0:
		var k := 1.0 - _hit; var hc := UiKit.GOLD if _crit > 0.0 else Color.WHITE; if _weak > 0.0 and _crit <= 0.0: hc = Color(1, 0.6, 0.2)
		if _kill > 0.3: hc = UiKit.RED
		var a := 12.0 + k * 7.0 + _crit * 5.0; var l := 9.0 + _crit * 6.0 + _kill * 6.0
		for i in 4: var d := Vector2.from_angle(PI / 4 + i * PI / 2); draw_line(c + d * a, c + d * (a + l), UiKit.a(Color.BLACK, _hit * 0.5), 6.0, true); draw_line(c + d * a, c + d * (a + l), UiKit.a(hc, minf(_hit * 1.6, 1.0)), 3.2, true)
	if _kill > 0.3: var k := (1.0 - _kill) / 0.7; UiKit.outline(self, UiKit.diamond(c, 22 + k * 26), UiKit.a(UiKit.RED, 1.0 - k), 3.0 * (1.0 - k) + 0.5)
	_damage(q, c); _arrows(q, c)
func _damage(q: Player, c: Vector2) -> void:
	var b := q.camera.global_basis
	for h in _hurts:
		var d: Vector3 = h[0] - q.aim_from(); var v := Vector2(d.dot(b.x), d.dot(b.z)); if v.length() < 0.5: continue
		var a := v.angle(); var k: float = 1.0 - h[1] / 1.3; var col := UiKit.a(UiKit.RED.lerp(Color.WHITE, maxf(0.0, k - 0.8) * 4.0), k); var rad: float = 210.0 + h[1] * 18.0; var wide: float = 0.3 * h[2]
		var pts := PackedVector2Array()
		for i in 13: var f := i / 12.0; pts.append(c + Vector2.from_angle(a - wide + 2 * wide * f) * (rad + 5.0 + sin(f * PI) * 20.0))
		for i in 13: pts.append(c + Vector2.from_angle(a + wide - 2 * wide * i / 12.0) * rad)
		draw_colored_polygon(pts, UiKit.a(col, 0.75))
func _arrows(q: Player, c: Vector2) -> void:
	if Game.enemies.is_empty(): return
	var cam := q.camera; var inside := Rect2(Vector2.ZERO, size).grow(-90); var few := Game.enemies.size() <= 5
	for e in Game.enemies:                         # somebody you do not see is about to attack
		if not is_instance_valid(e) or e.dead or not e is Foe or not e.winding() or e.tell_kind == Foe.HELP: continue
		var pos: Vector3 = e.center(); var back := cam.is_position_behind(pos)
		if not back and inside.grow(60).has_point(cam.unproject_position(pos)): continue
		var l := cam.global_transform.affine_inverse() * pos; var v := Vector2(l.x, -l.y * .6 + (l.z * .5 if back else 0.0)); v = v.normalized() if v.length() > .01 else Vector2.DOWN; var o := v.orthogonal(); var k: float = clampf(e.st / e.due, 0.0, 1.0); var col: Color = Foe.WARN[e.tell_kind]; var at := c + Vector2(v.x * size.y * .42, v.y * size.y * .32); var z := 20.0 + 14.0 * k
		UiKit.fill(self, PackedVector2Array([at + v * z, at + o * z - v * z * .6, at - v * z * .15, at - o * z - v * z * .6]), UiKit.a(col, .55 + .45 * k)); UiKit.label(self, at - v * 44 + Vector2(0, 10), ["PUNCH", "DODGE", "SHOT", ""][e.tell_kind], 17, col, UiKit.C)
	if not few: return
	for e in Game.enemies:
		if not is_instance_valid(e) or e.dead or e.is_boss: continue
		var pos: Vector3 = e.center(); var back := cam.is_position_behind(pos); var s := cam.unproject_position(pos) if not back else Vector2.ZERO
		if not back and inside.has_point(s):
			if Game.enemies.size() <= 3: UiKit.fill(self, PackedVector2Array([s + Vector2(-7, -44), s + Vector2(7, -44), s + Vector2(0, -34)]), UiKit.a(e.color.lightened(0.3), 0.85))
			continue
		var l := cam.global_transform.affine_inverse() * pos; var d := Vector2(l.x, -l.y * 0.6 + (l.z * 0.5 if back else 0.0)); if d.length() < 0.01: d = Vector2.DOWN
		d = d.normalized(); var at := c + Vector2(d.x * (size.y * 0.5), d.y * size.y * 0.36); var o := d.orthogonal(); var near := clampf(1.0 - cam.global_position.distance_to(pos) / 90.0, 0.25, 1.0); var col: Color = e.color.lightened(0.25); var z := 11.0 + near * 9.0
		UiKit.fill(self, PackedVector2Array([at + d * z, at + o * z * 0.7 - d * z * 0.5, at - d * z * 0.1, at - o * z * 0.7 - d * z * 0.5]), UiKit.a(col, 0.5 + near * 0.5)); UiKit.label(self, at - d * 30 + Vector2(0, 5), "%d" % cam.global_position.distance_to(pos), 13, UiKit.a(UiKit.ICE, 0.7), UiKit.C, 0.0)
