class_name UiHud extends Control
## Holds the parts of the HUD, bends them like a visor and lets them lag behind the camera.
var ui: UI
var warp: ShaderMaterial = UiKit.shader("hud")
var shown := false
var dim := 1.0                        ## 0 while a screen is open
var parts: Array[UiHudPart] = []
var center: UiHudCenter
var calls: UiHudAnnounce
var _sway := Vector2.ZERO
var _vel := Vector2.ZERO
var _roll := 0.0
var _last := Vector2.ZERO
var _speed_y := 0.0
var _glitch := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; modulate.a = 0.0
	center = UiHudCenter.new(); calls = UiHudAnnounce.new()
	for p in [UiHudVitals.new(), UiHudWeapon.new(), UiHudStyle.new(), UiHudTop.new(), UiHints.new(), UiHudLesson.new(), calls, center, UiHudStats.new()]:
		p.hud = self; parts.append(p); add_child(p)
		if p.bent: p.material = warp
	Events.player_hurt.connect(func(a, _p): _glitch = clampf(_glitch + a * 0.03, 0.25, 1.0); _vel += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (200.0 + a * 25.0))
	Events.player_landed.connect(func(v): _vel.y += minf(absf(v) * 10.0, 400.0))
	Events.player_dashed.connect(func(_p, _d): _vel.y -= 160.0)
	Events.player_slammed.connect(func(_p, _w): _vel.y += 700.0; _glitch = maxf(_glitch, 0.3))
	Events.overdrive_started.connect(func(): _glitch = 0.8; ui.split = 0.02)
	Events.run_started.connect(func(): for p in parts: p.reset())
func show_it(on: bool) -> void:
	shown = on
	if on: visible = true
func _process(delta: float) -> void:
	var rt := UiKit.real(delta); var p := Game.player; var ok := shown and is_instance_valid(p)
	modulate.a = move_toward(modulate.a, dim if ok else 0.0, rt * 6.0)
	if modulate.a <= 0.0 and not shown: visible = false; return
	if not ok: return
	var now := Vector2(p.yaw, p.pitch); var d := Vector2(angle_difference(_last.x, now.x), now.y - _last.y); _last = now
	if d.length() > 1.0: d = Vector2.ZERO
	_vel += Vector2(d.x, d.y) * 900.0                       # the HUD lags behind the head
	var v := p.velocity; var side := v.dot(p.camera.global_basis.x) if p.camera else 0.0; var vy := v.dot(Game.up)
	var goal := Vector2(-side * 0.35, clampf(vy * 0.5, -16, 16))
	_vel += (goal - _sway) * 190.0 * rt; _vel *= exp(-rt * 15.0); _sway = (_sway + _vel * rt).limit_length(46.0)
	_roll = UiKit.ease_to(_roll, clampf(-side * 0.0007, -0.025, 0.025) + p.wallrunning * 0.02, rt, 7.0); _glitch = UiKit.ease_to(_glitch, 0.0, rt, 7.0)
	warp.set_shader_parameter("sway", _sway); warp.set_shader_parameter("roll", _roll); warp.set_shader_parameter("glitch", _glitch * UiKit.flash())
	for q in parts:
		if q is UiHudTop: q.visible = not Game.run.get("training", false)
		q.t += rt; q.tick(rt); q.queue_redraw()
