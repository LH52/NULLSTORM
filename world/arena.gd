class_name Arena extends Node3D
## STUB with the public functions. The world agent replaces the inside (and may add files in world/).
signal portal_entered(index: int)
var player_start := Transform3D(Basis(), Vector3(0, 1, 30))
var radius := 60.0                  ## the fight happens inside this distance from the origin
var sector := 0
var kind := "fight"                 ## "fight" "elite" "horde" "trial" "shop" "boss" "rest"
var _rng: RandomNumberGenerator
func build(sector_: int, kind_: String, rng: RandomNumberGenerator, _layout := "") -> void:
	sector = sector_; kind = kind_; _rng = rng
	var b := StaticBody3D.new(); b.collision_layer = 1; var s := CollisionShape3D.new(); s.shape = BoxShape3D.new(); s.shape.size = Vector3(130, 2, 130); b.add_child(s); b.position.y = -1; add_child(b)
	var m := MeshInstance3D.new(); m.mesh = BoxMesh.new(); m.mesh.size = s.shape.size; b.add_child(m)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-1, 0.5, 0); add_child(l)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.02, 0, 0.05); add_child(e)
func is_out(p: Vector3) -> bool: return p.y < -40.0 or p.y > 150.0       ## fell off
func spawn_point(where := "ground") -> Vector3:                          ## "ground" "air" "edge". Never inside a wall, and not within 12 m of the player
	var a := _rng.randf() * TAU; var d := sqrt(_rng.randf()) * radius * 0.85
	return Vector3(cos(a) * d, 0.2 if where != "air" else _rng.randf_range(8, 25), sin(a) * d)
func start_event(_name := "") -> void: pass                              ## a wild world event (gravity flip, meteor rain, ...). "" picks one
func stop_events() -> void: pass
func set_boss_mode(_on: bool) -> void: pass                              ## clears the middle, opens the sky
func cleared() -> void: pass                                             ## the fight is over: calm down
func open_portals(options: Array) -> void:                               ## options: [{title, text, color, icon}]. Emits portal_entered when the player flies through one
	await get_tree().create_timer(1.0).timeout
	portal_entered.emit(0)
	options.clear()
func outro() -> void: pass                                               ## await it: tears the arena apart behind the player
