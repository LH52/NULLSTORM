class_name UiCard extends UiButton
## One upgrade or weapon as a hologram. The text is drawn once into a picture, the shader does the rest.
const CARD := Vector2(410, 600)
static var _mesh: ArrayMesh
var data := {}
var pos := Vector2.ZERO               ## wanted middle
var at := Vector2.ZERO                ## where it is now
var from_rot := 0.0
var tilt := Vector3.ZERO
var zoom := 1.0
var delay := 0.0
var age := 0.0
var turn := PI                        ## 0 = we see the front
var turn_to := 0.0
var gone := 0.0
var leaving := ""                     ## "picked", "dropped"
var flash := 0.0
var swap := {}                        ## data to show after the half turn
var index := 0
var _vp: SubViewport
var _art: Control
var _layers: Array[MeshInstance2D] = []
var _revealed := false

func _init(d := {}) -> void: super("", "plain", CARD); data = d; sound = ""
func _ready() -> void:
	super()
	pivot_offset = CARD / 2
	_vp = SubViewport.new(); _vp.transparent_bg = true; _vp.size_2d_override = Vector2i(CARD * Vector2(2, 1)); _vp.size_2d_override_stretch = true; _vp.render_target_update_mode = SubViewport.UPDATE_ONCE; _vp.disable_3d = true; add_child(_vp)
	_art = Control.new(); _art.size = CARD * Vector2(2, 1); _vp.add_child(_art); _art.draw.connect(_paint)
	if _mesh == null: _mesh = _grid()
	for i in 2:
		var m := MeshInstance2D.new(); m.mesh = _mesh; m.texture = _vp.get_texture(); m.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; m.material = UiKit.shader("card", {"layer": i, "depth": i * 46.0, "card": CARD}); add_child(m); _layers.append(m)
	_look(); rescale()
func rescale() -> void:
	var k := clampf(get_viewport().get_screen_transform().get_scale().x * get_viewport().get_stretch_transform().get_scale().x * 1.2, 0.8, 3.0) if is_inside_tree() else 1.0
	_vp.size = Vector2i(CARD * Vector2(2, 1) * k); _vp.render_target_update_mode = SubViewport.UPDATE_ONCE
func rarity() -> int: return clampi(data.get("rarity", 0), 0, 4)
func tone() -> Color: return data.color if data.get("color") is Color else UiKit.RARITY[rarity()]
func _look() -> void:
	for m in _layers: m.material.set_shader_parameter("rarity", rarity()); m.material.set_shader_parameter("col", tone()); m.material.set_shader_parameter("strobe", UiKit.flash())
	_art.queue_redraw(); _vp.render_target_update_mode = SubViewport.UPDATE_ONCE
func flip_to(d: Dictionary, wait: float) -> void: swap = d; delay = wait; turn_to = PI
func _process(delta: float) -> void:
	super(delta); var rt := UiKit.real(delta); age += rt; delay -= rt
	var k := 9.0 if leaving == "" else 6.0
	if delay <= 0.0:
		at = at.lerp(pos, 1.0 - exp(-rt * k)); turn = lerpf(turn, turn_to, 1.0 - exp(-rt * 8.0)); from_rot = lerpf(from_rot, 0.0, 1.0 - exp(-rt * 7.0))
		if swap and turn > PI * 0.55: data = swap; swap = {}; _look(); turn_to = 0.0; turn = PI; _revealed = false
		if not _revealed and turn < 1.2 and swap.is_empty():
			_revealed = true; flash = 0.25 + 0.2 * rarity(); Audio.play(["card_common", "card_rare", "card_rare", "card_legendary", "card_corrupt"][rarity()], null, 1.0 + index * 0.06)
	flash = UiKit.ease_to(flash, 0.0, rt, 6.0)
	var m := (get_local_mouse_position() - CARD / 2) / (CARD / 2); var want := Vector3(sin(age * 0.9 + index) * 0.05, cos(age * 0.7 + index * 2.0) * 0.07, 0)
	if has_focus() and leaving == "":
		if m.abs().x < 1.15 and m.abs().y < 1.1: want = Vector3(m.y * 0.2, -m.x * 0.34, 0)
		else: want = Vector3(sin(age * 1.7) * 0.1, cos(age * 1.3) * 0.2, 0)
	tilt = tilt.lerp(want, 1.0 - exp(-rt * 10.0)); var z := 1.0 + 0.07 * h
	if leaving == "picked": zoom += rt * 0.55; gone = move_toward(gone, 1.0, rt * (0.0 if age < 0.16 else 3.0)); z = zoom
	elif leaving == "dropped": gone = move_toward(gone, 1.0, rt * 3.4)
	position = at - CARD / 2; z_index = 1 if has_focus() or leaving == "picked" else 0
	for i in 2:
		var l := _layers[i]; var s: ShaderMaterial = l.material; l.position = CARD / 2
		s.set_shader_parameter("tilt", tilt + Vector3(0, turn, from_rot)); s.set_shader_parameter("zoom", z); s.set_shader_parameter("hover", h); s.set_shader_parameter("flash", flash * (0.4 + 0.6 * UiKit.flash())); s.set_shader_parameter("gone", gone); s.set_shader_parameter("age", age + index * 3.0)
		s.set_shader_parameter("depth", i * (34.0 + 14.0 * h))
func leave_as(how: String) -> void: leaving = how; age = 0.0; zoom = 1.07; flash = 1.0 if how == "picked" else 0.0
func _draw() -> void: pass
func _paint() -> void:
	var c := tone(); var a := _art; var w := CARD.x; var o := Vector2(w, 0); var r := rarity(); var light := c.lightened(0.45); var weapon: bool = str(data.get("icon", "")).begins_with("weapon:") or "weapon" in data.get("tags", [])
	# on the card
	UiKit.label(a, Vector2(24, 45), "WEAPON" if weapon else UiKit.RARITY_NAME[r], 17, light, UiKit.L, 0.2)
	var n: int = data.get("stacks", 0); var mx: int = data.get("max", 1)
	if n > 0: UiKit.label(a, Vector2(w - 24, 45), ("LEVEL %d" if weapon else "OWNED %d") % n, 15, UiKit.ICE, UiKit.R, 0.08)
	else: UiKit.label(a, Vector2(w - 24, 45), "NEW", 15, UiKit.DIM, UiKit.R, 0.1)
	a.draw_line(Vector2(24, 352), Vector2(w - 24, 352), UiKit.a(c, 0.4), 1.5); a.draw_line(Vector2(24, 352), Vector2(84, 352), c, 3.5)
	var fs := 28
	while fs > 17 and UiKit.para(a, Vector2.ZERO, data.get("text", ""), w - 52, fs, UiKit.ICE, UiKit.BODY, UiKit.L, -1, false) > 158.0: fs -= 1
	UiKit.para(a, Vector2(26, 372), data.get("text", ""), w - 52, fs, UiKit.ICE)
	var x := 24.0
	for t in data.get("tags", []):
		if t == "weapon": continue
		var tw := UiKit.label_width(t.to_upper(), 13, 0.08) + 46
		if x + tw > w - 24: break
		var b := Rect2(x, 550, tw, 28); UiKit.fill(a, UiKit.shape(b, 7), UiKit.a(c, 0.14)); UiIcons.draw(a, t, Rect2(x + 8, 555, 18, 18), light); UiKit.label(a, Vector2(x + 33, 569), t.to_upper(), 13, UiKit.ICE, UiKit.L, 0.08); x += tw + 8
	if mx > 1 and mx <= 10:
		for i in mx:
			var d := Vector2(w - 30 - (mx - 1 - i) * 17, 532)
			if i <= n: UiKit.fill(a, UiKit.diamond(d, 6), c if i < n else Color.WHITE)
			else: UiKit.outline(a, UiKit.diamond(d, 5), UiKit.a(c, 0.5), 1.3)
	# floating above it
	UiIcons.draw(a, data.get("icon", data.get("id", "")), Rect2(o + Vector2(w / 2 - 74, 104), Vector2(148, 148)), c.lightened(0.55), data.get("tags", []), 0.9)
	var title: String = data.get("title", ""); var ts := UiKit.fit(title, w - 72, 34, UiKit.DISP)
	if ts < 23 and " " in title:          # too long for one line
		var words := title.split(" "); var best := 1
		for i in range(1, words.size()): if absf(" ".join(words.slice(0, i)).length() * 2.0 - title.length()) < absf(" ".join(words.slice(0, best)).length() * 2.0 - title.length()): best = i
		var l1 := " ".join(words.slice(0, best)); var l2 := " ".join(words.slice(best)); ts = mini(26, mini(UiKit.fit(l1, w - 72, 26, UiKit.DISP), UiKit.fit(l2, w - 72, 26, UiKit.DISP)))
		UiKit.text(a, o + Vector2(32, 311), l1, ts, Color.WHITE, UiKit.DISP); UiKit.text(a, o + Vector2(32, 311 + ts * 1.1), l2, ts, Color.WHITE, UiKit.DISP)
	else: UiKit.text(a, o + Vector2(32, 318 + ts * 0.36), title, ts, Color.WHITE, UiKit.DISP)
static func _grid() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 14
	for y in n + 1: for x in n + 1:
		st.set_uv(Vector2(x, y) / n); st.add_vertex(Vector3((x / float(n) - 0.5) * CARD.x, (y / float(n) - 0.5) * CARD.y, 0))
	for y in n: for x in n:
		var i := y * (n + 1) + x
		for k in [i, i + 1, i + n + 1, i + 1, i + n + 2, i + n + 1]: st.add_index(k)
	return st.commit()
