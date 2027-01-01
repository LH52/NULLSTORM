class_name Elites
## STUB. Makes an enemy elite before it enters the scene: more health, a twist, a marking aura.
static func apply(e: Enemy, _which := "") -> void:
	e.elite = "giant"; e.max_hp *= 3.0; e.credits *= 4
