class_name UiHudStats extends UiHudPart
## While the "stats" key is held: the run at a glance
var _v := 0.0
func setup() -> void: bent = false
func tick(rt: float) -> void: _v = move_toward(_v, 1.0 if Input.is_action_pressed("stats") and Game.playing() else 0.0, rt * 8.0)
func _draw() -> void:
	if _v <= 0.0: return
	modulate.a = _v; draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.005, 0.04, 0.72)); UiRunInfo.draw(self, Rect2(Vector2(maxf(90.0, size.x / 2 - 830), 110), Vector2(minf(1660, size.x - 180), size.y - 220)), Game.run)
