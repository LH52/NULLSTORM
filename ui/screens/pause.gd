class_name UiPause extends UiScreen
## Paused: back to it, settings, or give up
var items: Array[UiButton] = []
var _ask := 0.0
func build() -> void:
	dark = 0.7
	for d in [["RESUME", func(): Events.request_resume.emit()], ["SETTINGS", func(): ui.push(UiSettings.new())], ["ABANDON RUN", _abandon]]:
		var b := UiButton.new(d[0], "menu", Vector2(400, 64)); b.font_size = 38; b.pressed.connect(d[1]); add_child(b); items.append(b)
	items[2].color = UiKit.RED; first = items[0]; ring(items); if Game.run.get("training"): items[2].text = "LEAVE TUTORIAL"
func layout() -> void:
	for i in items.size(): items[i].position = Vector2(margin(), 250 + i * 72)
func _abandon() -> void:
	if Game.run.get("training"): Events.request_abandon.emit(); return
	if _ask > 0.0: Events.request_abandon.emit()
	else: _ask = 3.0; items[2].text = "REALLY? PRESS AGAIN"; items[2].font_size = 30
func tick(rt: float) -> void:
	if _ask > 0.0:
		_ask -= rt
		if _ask <= 0.0 or not items[2].has_focus(): _ask = 0.0; items[2].text = "ABANDON RUN"; items[2].font_size = 38
func back() -> void: Events.request_resume.emit()
func _draw() -> void:
	if Game.run.get("training"): head("PAUSED", "TUTORIAL"); return
	head("PAUSED", "%s  ·  COLLAPSE %d" % [Game.SECTORS[clampi(Game.run.get("sector", 0), 0, 4)], Game.run.get("collapse", 0)])
	var x := margin() + 470; UiRunInfo.draw(self, Rect2(x, 226, size.x - margin() - x, size.y - 300), Game.run)
