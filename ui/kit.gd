class_name UiKit
## The look of the interface: colors, fonts and drawing helpers
const ICE := Color(0.92, 0.97, 1.0)
const DIM := Color(0.56, 0.64, 0.82)
const FAINT := Color(0.42, 0.5, 0.72, 0.5)
const CYAN := Color(0.1, 0.92, 1.0)
const MAGENTA := Color(1.0, 0.08, 0.58)
const GOLD := Color(1.0, 0.8, 0.25)
const RED := Color(1.0, 0.14, 0.26)
const GREEN := Color(0.35, 1.0, 0.55)
const VIOLET := Color(0.62, 0.3, 1.0)
const INK := Color(0.015, 0.008, 0.045)
const RARITY := [Color(0.55, 0.85, 1.0), Color(0.2, 0.5, 1.0), Color(0.95, 0.2, 1.0), Color(1.0, 0.75, 0.15), Color(1.0, 0.05, 0.3)]
const RARITY_NAME := ["COMMON", "RARE", "EPIC", "LEGENDARY", "CORRUPTED"]
const RANK := [Color(0.5, 0.65, 0.9), Color(0.1, 0.92, 1.0), Color(0.35, 1.0, 0.55), Color(1.0, 0.78, 0.2), Color(1.0, 0.35, 0.1), Color(1.0, 0.08, 0.58)]
enum { L, C, R }

static var BODY: Font = load("res://ui/font/body.res")
static var BOLD: Font = load("res://ui/font/bold.res")
static var DISP: Font = load("res://ui/font/display.res")
static var WIDE: Font = _var(BOLD, 0.16)          ## small spaced labels
static var TITLE: Font = _var(DISP, 0.05)
static var ITALIC: Font = _var(DISP, 0.0, 0.22)
static var _sys := _fallback()

static func _var(f: Font, _space: float, slant := 0.0) -> FontVariation:
	var v := FontVariation.new(); v.base_font = f
	if slant != 0.0: v.variation_transform = Transform2D(Vector2(1, slant), Vector2(0, 1), Vector2.ZERO)
	return v
static func _fallback() -> Font:                  # only for letters my fonts do not have
	var s := SystemFont.new(); s.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Arial"]); s.allow_system_fallback = true
	for f: Font in [BODY, BOLD, DISP]: f.fallbacks = [s]
	return s

static func real(delta: float) -> float: return minf(delta / maxf(Engine.time_scale, 0.001), 0.1)
static func ease_to(a: float, b: float, rt: float, speed := 12.0) -> float: return lerpf(a, b, 1.0 - exp(-rt * speed))
static func a(c: Color, alpha: float) -> Color: return Color(c.r, c.g, c.b, c.a * alpha)
static func flash() -> float: return float(Save.setting("flash"))

## Text on a baseline. Returns its width
static func text(ci: CanvasItem, p: Vector2, s: String, size: int, col := ICE, font: Font = null, al := L) -> float:
	if font == null: font = BOLD
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if al == C: p.x -= w / 2
	elif al == R: p.x -= w
	if ci is UiHudPart:                   # the HUD must be readable over anything
		var dark := Color(0, 0, 0.03, 0.75 * col.a); var o := clampf(size * 0.06, 1.5, 4.0)
		ci.draw_string(font, p + Vector2(o, o), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, dark); ci.draw_string(font, p - Vector2(o, o) * 0.6, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, dark)
	ci.draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	return w
static var _blob: GradientTexture2D
## Soft dark cloud behind things
static func shade(ci: CanvasItem, r: Rect2, alpha := 0.6) -> void:
	if _blob == null:
		var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.45, 1.0]); g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
		_blob = GradientTexture2D.new(); _blob.gradient = g; _blob.fill = GradientTexture2D.FILL_RADIAL; _blob.fill_from = Vector2(0.5, 0.5); _blob.fill_to = Vector2(1.0, 0.5); _blob.width = 128; _blob.height = 128
	ci.draw_texture_rect(_blob, r, false, Color(0.01, 0.0, 0.04, alpha * 0.55))
static func width(s: String, size: int, font: Font = null) -> float: return (font if font else BOLD).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
## Small spaced capitals
static func label(ci: CanvasItem, p: Vector2, s: String, size := 16, col := DIM, al := L, space := 0.16) -> float:
	var w := label_width(s, size, space)
	if al == C: p.x -= w / 2
	elif al == R: p.x -= w
	for i in s.length():
		var ch := s[i]
		if ci is UiHudPart: ci.draw_string(BOLD, p + Vector2(1.5, 1.5), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0.03, 0.8 * col.a))
		ci.draw_string(BOLD, p, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col); p.x += BOLD.get_char_size(ch.unicode_at(0), size).x + size * space
	return w
static func label_width(s: String, size := 16, space := 0.16) -> float:
	var w := -size * space
	for i in s.length(): w += BOLD.get_char_size(s.unicode_at(i), size).x + size * space
	return maxf(w, 0.0)
## Wrapped text. Returns the height
static func para(ci: CanvasItem, p: Vector2, s: String, width_: float, size: int, col := ICE, font: Font = null, al := L, max_lines := -1, draw := true) -> float:
	if font == null: font = BODY
	var line := size * 1.32; var n := 0; var out: Array[String] = []
	for part in s.split("\n"):
		var cur := ""
		for w in part.split(" "):
			var t := w if cur == "" else cur + " " + w
			if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width_ and cur != "": out.append(cur); cur = w
			else: cur = t
		out.append(cur)
	for l in out:
		if max_lines > 0 and n >= max_lines: break
		if draw: text(ci, p + Vector2(width_ * [0.0, 0.5, 1.0][al], size * 0.82 + n * line), l, size, col, font, al)
		n += 1
	return n * line
## The largest size that fits
static func fit(s: String, width_: float, size: int, font: Font = null) -> int:
	var w := width(s, size, font)
	return size if w <= width_ else maxi(8, int(size * width_ / w))
static func num(n: float) -> String:
	if absf(n) >= 1e9: return "%.1fB" % (n / 1e9)
	if absf(n) >= 1e6: return "%.1fM" % (n / 1e6)
	if absf(n) >= 1e5: return "%.0fK" % (n / 1e3)
	var s := str(int(absf(n))); var o := ""
	while s.length() > 3: o = " " + s.right(3) + o; s = s.left(-3)
	return ("-" if n < 0 else "") + s + o
static func clock(t: float) -> String:
	if not is_finite(t): return "--:--"
	return "%d:%02d" % [int(t) / 60, int(t) % 60] if t < 3600 else "%d:%02d:%02d" % [int(t) / 3600, int(t) / 60 % 60, int(t) % 60]

## A rectangle with two cut corners (top right and bottom left), the shape of everything here
static func shape(r: Rect2, cut := 14.0, both := false) -> PackedVector2Array:
	var p := r.position; var e := r.end; cut = minf(cut, minf(r.size.x, r.size.y) * 0.5)
	if both: return PackedVector2Array([p + Vector2(cut, 0), Vector2(e.x - cut, p.y), Vector2(e.x, p.y + cut), Vector2(e.x, e.y - cut), Vector2(e.x - cut, e.y), Vector2(p.x + cut, e.y), Vector2(p.x, e.y - cut), Vector2(p.x, p.y + cut)])
	return PackedVector2Array([p, Vector2(e.x - cut, p.y), Vector2(e.x, p.y + cut), e, Vector2(p.x + cut, e.y), Vector2(p.x, e.y - cut)])
static func fill(ci: CanvasItem, pts: PackedVector2Array, col: Color, col2 := Color(0, 0, 0, -1)) -> void:      ## col2: lower color
	# points on top of each other and shapes without area can't be drawn
	for i in range(pts.size() - 1, -1, -1): if pts.size() > 1 and pts[i].distance_squared_to(pts[i - 1]) < 0.01: pts.remove_at(i)
	if pts.size() < 3: return
	var area := 0.0
	for i in pts.size(): area += pts[i - 1].cross(pts[i])
	if absf(area) < 0.5 or not is_finite(area): return
	if col2.a < 0.0: ci.draw_colored_polygon(pts, col); return
	var lo := INF; var hi := -INF; var cs := PackedColorArray()
	for p in pts: lo = minf(lo, p.y); hi = maxf(hi, p.y)
	for p in pts: cs.append(col.lerp(col2, (p.y - lo) / maxf(hi - lo, 0.01)))
	ci.draw_polygon(pts, cs)
static func outline(ci: CanvasItem, pts: PackedVector2Array, col: Color, w := 1.5) -> void:
	var q := pts.duplicate(); q.append(pts[0]); q.append(pts[1]); ci.draw_polyline(q, col, w, true)
static func panel(ci: CanvasItem, r: Rect2, col := CYAN, strength := 1.0, cut := 18.0) -> void:
	var s := shape(r, cut)
	fill(ci, s, Color(0.03, 0.02, 0.09, 0.86 * strength), Color(0.015, 0.008, 0.045, 0.92 * strength))
	outline(ci, s, a(col, 0.28 * strength), 1.5)
	# bright accents on two corners: the eye reads the shape from them
	var k := minf(46.0, r.size.x * 0.2); var b := a(col, 0.95 * strength)
	ci.draw_polyline(PackedVector2Array([r.position + Vector2(0, minf(k, r.size.y * 0.4)), r.position, r.position + Vector2(k, 0)]), b, 3.0, true)
	ci.draw_polyline(PackedVector2Array([r.end - Vector2(0, minf(k, r.size.y * 0.4)), r.end, r.end - Vector2(k, 0)]), b, 3.0, true)
## Slanted bar piece
static func slant(r: Rect2, s := 0.35) -> PackedVector2Array:
	var d := r.size.y * s
	return PackedVector2Array([r.position + Vector2(d, 0), Vector2(r.end.x + d, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
static func bar(ci: CanvasItem, r: Rect2, v: float, col: Color, back := Color(0.3, 0.4, 0.7, 0.16), s := 0.35) -> void:
	fill(ci, slant(r, s), back)
	if v > 0.002: fill(ci, slant(Rect2(r.position, Vector2(r.size.x * minf(v, 1.0), r.size.y)), s), col.lightened(0.25), col)
static func hex(c: Vector2, rad: float, rot := 0.0) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in 6: o.append(c + Vector2.from_angle(rot + i * TAU / 6) * rad)
	return o
static func diamond(c: Vector2, rad: float) -> PackedVector2Array: return PackedVector2Array([c - Vector2(0, rad), c + Vector2(rad, 0), c + Vector2(0, rad), c - Vector2(rad, 0)])
## A key cap with its name. Returns its width
static func key(ci: CanvasItem, p: Vector2, name_: String, h := 34.0, col := CYAN, pressed := false) -> float:
	var sz := int(h * 0.5); var w := maxf(h, width(name_, sz) + h * 0.7); var r := Rect2(p, Vector2(w, h)); var s := shape(r, h * 0.22)
	fill(ci, s, a(col, 0.9) if pressed else Color(0.05, 0.05, 0.14, 0.9)); outline(ci, s, a(col, 0.9), 1.5)
	text(ci, p + Vector2(w / 2, h * 0.5 + sz * 0.35), name_, sz, INK if pressed else ICE, BOLD, C)
	return w
static func dust(ci: CanvasItem, p: Vector2, n: int, size := 24, col := GOLD, al := L) -> float:      ## stardust amount, p on the baseline
	var s := num(n); var w := width(s, size) + size * 1.15; var x := p.x - (w if al == R else w / 2 if al == C else 0.0)
	UiIcons.draw(ci, "stardust", Rect2(x, p.y - size * 0.86, size, size), col); text(ci, Vector2(x + size * 1.15, p.y), s, size, col)
	return w
static func setting_color(k: int) -> Color: return RARITY[clampi(k, 0, 4)]

static func shader(path: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://ui/shaders/%s.gdshader" % path)
	for k in params: m.set_shader_parameter(k, params[k])
	return m
## Key hints at the bottom of a page: [[key, what], ...]
static func foot(ci: CanvasItem, s: Vector2, x: float, list: Array) -> void:
	for l in list: x += key(ci, Vector2(x, s.y - 66), l[0], 28, DIM) + 10; x += text(ci, Vector2(x, s.y - 45), l[1], 17, DIM, BODY) + 30
