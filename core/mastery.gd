class_name Mastery extends Node
## Weapons grow by being used: kills give points, points give levels (up to 5, then the evolution card can appear).
const NEED := [0.0, 26.0, 85.0, 190.0, 350.0]
var points := {}
func _ready() -> void:
	Events.run_started.connect(func(): points.clear())
	Events.enemy_killed.connect(func(e, h): _add(h, 12.0 if e.is_boss else 3.0 if e.elite != "" else 1.0 + e.credits * 0.08))
	Events.mite_killed.connect(func(_p, h): _add(h, 0.06))
func _add(h: Hit, x: float) -> void:
	var p := Game.player
	if h == null or not is_instance_valid(p) or not Game.run or Game.run.get("training"): return
	var w: Weapon = null
	for k in p.weapons: if h.source.begins_with(k.id): w = k
	if w == null: w = p.weapon if h.source.begins_with("upgrade") else null      # what the build kills counts for the weapon in hand
	if w == null or w.level >= 5: return
	points[w.id] = points.get(w.id, NEED[w.level - 1]) + x / Game.pace.count      # fewer enemies, each worth more
	if points[w.id] < NEED[w.level]: return
	points[w.id] = NEED[w.level]; w.level += 1
	Audio.play("evolve"); FX.ring(p.center(), w.color, 9.0, 0.5, Game.up); Style.add(40.0, "%s LV %d" % [w.title, w.level])
	if w.level == 5: Events.announce.emit(w.title, "Level 5. It can evolve now.", w.color)
