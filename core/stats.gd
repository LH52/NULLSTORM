class_name Stats extends RefCounted
## The player's numbers. value = (base + adds) * (1 + sum of percents) * product of multipliers
signal changed(key: String)
const BASE := {
	"max_hp": 100.0, "regen": 0.0, "armor": 0.0, "lifesteal": 0.0, "heal_mult": 1.0, "shield_max": 0.0,
	"damage": 1.0, "fire_rate": 1.0, "crit_chance": 0.05, "crit_mult": 2.0, "area": 1.0, "knock": 1.0,
	"shot_speed": 1.0, "shot_count": 0.0, "pierce": 0.0, "bounce": 0.0, "homing": 0.0, "spread": 1.0, "heat": 1.0,
	"element_damage": 1.0, "proc": 1.0, "duration": 1.0, "melee_damage": 1.0, "slam_damage": 1.0, "boss_damage": 1.0,
	"speed": 1.0, "accel": 1.0, "jump": 1.0, "air_jumps": 1.0, "dashes": 2.0, "dash_recharge": 1.0, "dash_speed": 1.0, "grapple_range": 1.0, "grapple_cooldown": 1.0,
	"focus_max": 1.0, "focus_drain": 1.0, "focus_gain": 1.0, "style_gain": 1.0, "overdrive_time": 1.0, "overdrive_gain": 1.0,
	"pickup_range": 1.0, "credits": 1.0, "luck": 0.0, "damage_taken": 1.0, "revives": 0.0,
}
var _add := {}
var _pct := {}
var _mul := {}
var _cache := {}

func v(key: String) -> float:
	if _cache.has(key): return _cache[key]
	assert(BASE.has(key), "unknown stat " + key)
	var r: float = (BASE[key] + _add.get(key, 0.0)) * (1.0 + _pct.get(key, 0.0)) * _mul.get(key, 1.0)
	_cache[key] = r
	return r
func add(key: String, x: float) -> void: _add[key] = _add.get(key, 0.0) + x; _touch(key)
func pct(key: String, x: float) -> void: _pct[key] = _pct.get(key, 0.0) + x; _touch(key)
func mul(key: String, x: float) -> void: _mul[key] = _mul.get(key, 1.0) * x; _touch(key)   ## undo with mul(key, 1/x)
func _touch(key: String) -> void:
	_cache.erase(key)
	changed.emit(key)
