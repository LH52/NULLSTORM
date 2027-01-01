extends Node
## Mites: hundreds of tiny enemies without nodes. STUB, the enemies agent replaces the inside and keeps these functions.
func spawn(_pos: Vector3, _count: int, _spread := 4.0) -> void: pass
func count() -> int: return 0
func clear() -> void: pass
func ray(_from: Vector3, _to: Vector3, _width := 0.0) -> int: return -1      ## index of the first mite on the line, or -1. Must be fast when there are none
func position_of(_i: int) -> Vector3: return Vector3.ZERO
func hurt(_i: int, _hit: Hit) -> void: pass                                  ## emits Events.mite_killed on death
func blast(_pos: Vector3, _radius: float, _hit: Hit) -> int: return 0
func pull(_pos: Vector3, _radius: float, _force: float) -> void: pass        ## black holes
