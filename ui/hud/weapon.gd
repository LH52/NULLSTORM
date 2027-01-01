class_name UiHudWeapon extends UiHudPart
## Bottom right: the weapon in hand, its heat and the other slots
var _swap := 1.0
var _kick := 0.0
var _up := 0.0
var _level := 0
var _id := ""
func setup() -> void:
	Events.weapon_changed.connect(func(_w): _swap = 0.0)
	Events.weapon_fired.connect(func(_w, _a): _kick = 1.0)
func tick(rt: float) -> void:
	_swap = move_toward(_swap, 1.0, rt * 4.0); _kick = UiKit.ease_to(_kick, 0.0, rt, 14.0); _up = UiKit.ease_to(_up, 0.0, rt, 2.5)
	var q := p(); if q == null or q.weapon == null: return
	if q.weapon.id == _id and q.weapon.level > _level: _up = 1.0
	_id = q.weapon.id; _level = q.weapon.level
func _draw() -> void:
	var q := p(); if q == null or q.weapon == null: return
	var w := q.weapon; var xr := size.x - 84.0; var y := size.y - 92.0; var c: Color = w.color; var k := 1.0 - pow(1.0 - _swap, 3.0); var hot := w.overheated; var sl := (1.0 - k) * 70.0
	# name and icon
	UiKit.shade(self, Rect2(xr - 600, y - 190, 790, 330), 0.72)
	var fs := UiKit.fit(w.title, 430, 34, UiKit.ITALIC)
	UiIcons.draw(self, "weapon:" + w.id, Rect2(xr - 74 + sl - _kick * 6.0, y - 128 - _kick * 4.0, 74, 74), c.lightened(0.25))
	UiKit.text(self, Vector2(xr - 92 + sl, y - 74), w.title, fs, UiKit.a(UiKit.ICE, k), UiKit.ITALIC, UiKit.R)
	for i in 5:
		var d := Vector2(xr - 100 - i * 20 + sl, y - 54); var full := 4 - i < w.level
		if full: UiKit.fill(self, UiKit.diamond(d, 7.0 + _up * 6.0), (UiKit.GOLD if w.evolved else c.lightened(0.2)).lerp(Color.WHITE, _up))
		else: UiKit.outline(self, UiKit.diamond(d, 6.0), UiKit.FAINT, 1.5)
	if w.evolved: UiKit.label(self, Vector2(xr - 210, y - 48), "EVOLVED", 14, UiKit.GOLD, UiKit.R)
	# heat: grows from the right, toward the middle of the screen
	var r := Rect2(xr - 420, y - 20, 420, 24); UiKit.fill(self, _slant(r.grow(5)), Color(0.01, 0.01, 0.05, 0.55)); UiKit.fill(self, _slant(r), UiKit.a(c, 0.12))
	var h := clampf(w.heat, 0, 1); var hc := c.lightened(0.2).lerp(Color(1, 0.55, 0.1), smoothstep(0.4, 0.75, h)).lerp(UiKit.RED, smoothstep(0.75, 1.0, h))
	if Style.active: hc = Color.from_hsv(fmod(t * 0.9, 1.0), 0.65, 1.0); h = 1.0
	if hot: hc = UiKit.RED if fmod(t, 0.24) < 0.14 else Color(1, 0.7, 0.6)
	if h > 0.004: UiKit.fill(self, _slant(Rect2(r.end.x - r.size.x * h, r.position.y, r.size.x * h, 24)), hc.lightened(0.25), hc)
	for i in range(1, 14): var tx := r.position.x + i * 30.0; draw_line(Vector2(tx - 8.4, r.position.y), Vector2(tx, r.end.y), Color(0.01, 0.01, 0.05, 0.55), 2.0)
	var msg := "OVERHEATED" if hot else "NO HEAT" if Style.active else ""
	if msg != "": UiKit.text(self, r.get_center() + Vector2(0, 7), msg, 19, Color.WHITE, UiKit.DISP, UiKit.C)
	# slots
	var n := q.weapons.size(); var sx := xr - 56.0
	for i in range(n - 1, -1, -1):
		var o := q.weapons[i]; var on := i == q.slot; var b := Rect2(sx, y + 18, 54, 38); var s := UiKit.shape(b, 9)
		UiKit.fill(self, s, UiKit.a(o.color, 0.32 if on else 0.06)); UiKit.outline(self, s, UiKit.a(o.color, 1.0 if on else 0.35), 2.0 if on else 1.2)
		UiIcons.draw(self, "weapon:" + o.id, Rect2(b.position + Vector2(20, 7), Vector2(25, 25)), o.color.lightened(0.3) if on else UiKit.a(o.color, 0.7)); UiKit.text(self, b.position + Vector2(8, 24), str(i + 1), 15, UiKit.ICE if on else UiKit.DIM)
		if o.heat > 0.02 and not on: draw_rect(Rect2(b.position + Vector2(9, 34), Vector2(36.0 * minf(o.heat, 1), 2)), UiKit.RED if o.overheated else o.color)
		sx -= 62.0
func _slant(r: Rect2) -> PackedVector2Array:          # mirrored
	var d := r.size.y * 0.35
	return PackedVector2Array([r.position - Vector2(d, 0), Vector2(r.end.x - d, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
