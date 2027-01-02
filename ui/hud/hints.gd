class_name UiHints extends UiHudPart
## First run: one small lesson at a time, gone as soon as you did it
const LIST := [
	["move", ["forward", "left", "back", "right"], "Move", "Faster is always better."],
	["jump", ["jump"], "Jump. Press again in the air", "You have a second jump."],
	["dash", ["dash"], "Dash, also in the air", "You can't be hit while dashing."],
	["slide", ["slide"], "Slide. In the air: slam down", "Hills make a slide faster."],
	["wall", ["jump"], "Jump at a wall and run along it", "Jump again to leave it."],
	["grapple", ["grapple"], "Grapple walls and enemies", "Green marks show what you can reach."],
	["parry", ["melee"], "Punch shots back right before they hit", "Heals, charges, hurts them."],
	["focus", ["focus"], "Slow time", "Kills refill it."],
	["overdrive", ["overdrive"], "OVERDRIVE. No heat, pure damage", "Stylish kills charge it."],
]
var _i := -1                          ## shown now
var _age := 0.0
var _ok := 0.0                        ## > 0: done, plays its exit
var _gap := 1.5
var _done := {}
var _moved := 0.0
func setup() -> void:
	Events.player_jumped.connect(func(k): did("jump" if k == "double" else "wall" if k == "wall" else "-"))
	Events.player_dashed.connect(func(_p, _d): did("dash")); Events.player_slid.connect(func(s): if s: did("slide")); Events.player_slammed.connect(func(_p, _w): did("slide"))
	Events.player_wallran.connect(func(s): if s: did("wall")); Events.player_grappled.connect(func(_p, _t): did("grapple")); Events.player_parried.connect(func(_p, _n): did("parry"))
	Events.focus_changed.connect(func(s): if s: did("focus")); Events.overdrive_started.connect(func(): did("overdrive"))
func reset() -> void: _i = -1; _gap = 2.5; _moved = 0.0
func did(id: String) -> void:
	if id == "-" or _done.has(id) or Game.run.get("training"): return
	_done[id] = true
	if _i >= 0 and LIST[_i][0] == id: _ok = 0.001; Audio.play("ui_buy")
	if LIST.all(func(l): return _done.has(l[0])) and not Save.meta.tutorial: Save.meta.tutorial = true; Save.store()
func _fits(id: String) -> bool:       ## is this the moment for it?
	match id:
		"wall", "grapple": return _done.has("dash")
		"parry": return Shots.list.size() > 0 and _done.has("slide")
		"focus": return Game.enemies.size() > 3 and _done.has("slide")
		"overdrive": return Style.charge >= 1.0
	return true
func tick(rt: float) -> void:
	if Save.meta.tutorial or not Game.playing() or Game.run.get("training"): _i = -1; return
	var q := p(); if q and q.velocity.length() > 5.0: _moved += rt
	if _moved > 1.2: did("move")
	if _i >= 0:
		_age += rt
		if _ok > 0.0: _ok += rt
		if _ok > 0.7 or _age > 16.0:
			if _ok <= 0.0: _done[LIST[_i][0]] = true         # not now? Do not nag
			_i = -1; _gap = 0.7
		return
	_gap -= rt
	if _gap > 0.0: return
	for k in LIST.size(): if not _done.has(LIST[k][0]) and _fits(LIST[k][0]): _i = k; _age = 0.0; _ok = 0.0; return
func _draw() -> void:
	if _i < 0: return
	var l: Array = LIST[_i]; var a := clampf(_age * 5.0, 0, 1) * (1.0 - clampf((_ok - 0.3) * 3.0, 0, 1)); var c := UiKit.GREEN if _ok > 0.0 else UiKit.CYAN; var cy := size.y * 0.69; var h := 42.0
	var kw := 0.0; var names := []
	for k in l[1]: var n := Controls.label(k); names.append(n); kw += maxf(h, UiKit.width(n, 21) + h * 0.7) + 6
	var tw := maxf(UiKit.width(l[2], 26), UiKit.width(l[3], 18, UiKit.BODY)); var w := kw + tw + 66; var r := Rect2(size.x / 2 - w / 2, cy - 42 + (1.0 - a) * 24, w, 84)
	modulate.a = a; UiKit.panel(self, r, c, 0.9, 14); var x := r.position.x + 22
	for n in names: x += UiKit.key(self, Vector2(x, r.position.y + 21), n, h, c, _ok > 0.0 or fmod(_age, 1.2) < 0.18) + 6
	UiKit.text(self, Vector2(x + 16, r.position.y + 37), l[2], 26, UiKit.ICE if _ok <= 0.0 else c); UiKit.text(self, Vector2(x + 16, r.position.y + 64), l[3], 18, UiKit.DIM, UiKit.BODY)
