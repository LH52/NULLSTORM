extends Node
## STUB with every function. The FX agent replaces the inside. All of them are fire-and-forget and must be safe to call hundreds of times per second (pools).
func shake(_amount: float, _pos = null) -> void: pass                     ## 0.1 small .. 1 huge. With pos: weaker when far
func explosion(_pos: Vector3, _color: Color, _size := 3.0) -> void: pass
func impact(_pos: Vector3, _normal: Vector3, _color := Color.WHITE) -> void: pass
func hit_spark(_pos: Vector3, _normal: Vector3, _hit: Hit) -> void: pass
func muzzle(_pos: Vector3, _color: Color, _dir: Vector3) -> void: pass
func beam(_a: Vector3, _b: Vector3, _color: Color, _width := 0.1, _time := 0.15) -> void: pass
func lightning(_a: Vector3, _b: Vector3, _color: Color, _time := 0.2) -> void: pass
func ring(_pos: Vector3, _color: Color, _radius: float, _time := 0.5, _normal := Vector3.UP) -> void: pass      ## flat shockwave
func sphere(_pos: Vector3, _color: Color, _radius: float, _time := 0.4) -> void: pass                          ## bubble that bursts
func distort(_pos: Vector3, _radius: float, _time := 0.5) -> void: pass                                       ## bends the picture
func trail_puff(_pos: Vector3, _color: Color, _size := 0.5) -> void: pass
func spawn_in(_pos: Vector3, _color: Color, _radius: float) -> void: pass
func enemy_death(_enemy, _hit) -> void: pass                              ## shatters into shards, before the enemy is freed
func damage_number(_pos: Vector3, _amount: float, _crit: bool, _element := "") -> void: pass
func telegraph_circle(_pos: Vector3, _radius: float, _time: float, _color := Color(1, .1, .2)) -> void: pass   ## fills up, then gone: something lands here
func telegraph_line(_a: Vector3, _b: Vector3, _width: float, _time: float, _color := Color(1, .1, .2)) -> void: pass
func flash(_color: Color, _strength := 0.5, _time := 0.25) -> void: pass  ## full screen, respects the flash setting
func glitch(_strength := 0.5, _time := 0.3) -> void: pass                 ## screen tears and splits colors
func speed_lines(_amount: float) -> void: pass                            ## 0..1, set each frame by the player
func black_hole(_pos: Vector3, _radius: float, _time: float) -> Node3D: return null       ## visual only, can be moved
func enemy_material(color: Color, _style := "") -> Material:              ## dark shell with glowing rim. Must support the instance uniform "flash"
	var s := StandardMaterial3D.new(); s.albedo_color = Color(.05, .02, .08); s.emission_enabled = true; s.emission = color; s.emission_energy_multiplier = 1.2; return s
func clear() -> void: pass                                                ## between rooms
