extends Node
## Kill fast and in different ways: the rank climbs, the music grows, and Overdrive charges.
const RANKS := ["DRIFT", "CHARGED", "BLAZING", "ATOMIC", "SUPERNOVA", "NULLSTORM"]
const NEED := [0.0, 120.0, 300.0, 560.0, 900.0, 1400.0]
var value := 0.0
var rank := 0
var charge := 0.0              ## 0..1, Overdrive is ready at 1
var active := false            ## Overdrive is on
var time_left := 0.0
var time_total := 8.0
var combo := 0                 ## kills without a 3 second pause
var _combo_t := 0.0
var _recent: Array = []

func _ready() -> void:
	Events.enemy_killed.connect(func(e, h): _kill(25.0 + e.max_hp * 0.05 if not e.is_boss else 400.0, h))
	Events.mite_killed.connect(func(_p, h): _kill(4.0, h))
	Events.player_parried.connect(func(_p, n): add(35.0 * n, "PARRY" if n == 1 else "PARRY x%d" % n))
	Events.player_hurt.connect(func(a, _p): value = maxf(0.0, value - 40.0 - a * 4.0); _update())
	Events.run_started.connect(reset)
func reset() -> void:
	value = 0.0; charge = 0.0; combo = 0; _recent.clear()
	if active: active = false; Events.overdrive_ended.emit()
	_update()
func _kill(points: float, h: Hit) -> void:
	var src := h.source if h else ""
	combo += 1; _combo_t = 3.0
	var fresh := not src in _recent
	_recent.append(src)
	if _recent.size() > 6: _recent.pop_front()
	var p = Game.player; var text := ""
	if fresh: points *= 1.6; text = "VARIETY"
	if is_instance_valid(p):
		if not p.is_on_floor(): points *= 1.3; text = "AIRBORNE"
		if p.velocity.length() > 24.0: points *= 1.4; text = "LIGHTSPEED"
	if h and h.source == "melee": points *= 1.5; text = "BONEBREAKER"
	if h and h.source == "parry": points *= 2.0; text = "RETURN TO SENDER"
	add(points, text)
func add(points: float, text := "") -> void:
	var g: float = Game.player.stats.v("style_gain") if is_instance_valid(Game.player) else 1.0
	value = minf(value + points * g, 1700.0)
	if not active and is_instance_valid(Game.player): charge = minf(1.0, charge + points / 2600.0 * Game.player.stats.v("overdrive_gain"))
	if text != "": Events.style_event.emit(text, points)
	_update()
func _update() -> void:
	var r := 0
	for i in NEED.size():
		if value >= NEED[i]: r = i
	if r != rank and Game.run: Game.run.best_rank = maxi(Game.run.best_rank, r)
	rank = r
	Events.style_changed.emit(rank, value)
func progress() -> float:       ## 0..1 to the next rank
	return 1.0 if rank == RANKS.size() - 1 else (value - NEED[rank]) / (NEED[rank + 1] - NEED[rank])
func overdrive() -> bool:
	if active or charge < 1.0: return false
	active = true; time_total = 8.0 * Game.player.stats.v("overdrive_time"); time_left = time_total; charge = 0.0
	Events.overdrive_started.emit(); return true
func _process(delta: float) -> void:
	if not Game.playing(): return
	_combo_t -= delta
	if _combo_t < 0.0: combo = 0
	value = maxf(0.0, value - (10.0 + value * 0.045) * delta); _update()
	if active:
		time_left -= delta
		if time_left <= 0.0: active = false; Events.overdrive_ended.emit()
	var od: float = 1.0 if active else 0.0
	_od = lerpf(_od, od, 1.0 - exp(-delta * 6.0)); _int = lerpf(_int, rank / 5.0, 1.0 - exp(-delta * 2.0))
	RenderingServer.global_shader_parameter_set("overdrive", _od); RenderingServer.global_shader_parameter_set("intensity", _int)
var _od := 0.0
var _int := 0.0
