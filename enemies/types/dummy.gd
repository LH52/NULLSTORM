extends Enemy
## Practice target of the tutorial. It never hurts. mode: "still" "slide" "air" "shooter" (slow shots to practise the parry)
var mode := "still"
var home := Vector3.ZERO
var ring_: Node3D
var _shot := 1.2
func _init() -> void: id = "dummy"; max_hp = 90.0; radius = 1.0; height = 1.0; touch_damage = 0.0; credits = 0; speed = 5.0; knock_resist = 1.0; color = Color(0.2, 0.9, 1.0)
func build() -> void:
	flying = mode == "air"; motion_mode = MOTION_MODE_FLOATING if flying else MOTION_MODE_GROUNDED
	if mode == "shooter": color = Color(1.0, 0.5, 0.1)
	elif mode == "slide": color = Color(0.5, 1.0, 0.3)
	elif mode == "air": color = Color(0.75, 0.4, 1.0)
	var mat := FX.enemy_material(color); var body := PrismMesh.new(); body.size = Vector3(1.3, 1.5, 0.8); var head := SphereMesh.new(); head.radius = 0.38; head.height = 0.76; head.radial_segments = 8; head.rings = 4; var t := TorusMesh.new(); t.inner_radius = 1.0; t.outer_radius = 1.16; t.rings = 24; t.ring_segments = 5
	_part(body, mat, Vector3(0, 0.85, 0)).rotation.z = PI
	_part(head, mat, Vector3(0, 2.0, 0)); ring_ = _part(t, mat, Vector3(0, 1.15, 0)); ring_.rotation.x = PI / 2
func _part(m: Mesh, mat: Material, p: Vector3) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.position = p; model.add_child(i); return i
func ai(delta: float) -> void:
	var d := to_player(); d.y = 0.0; face(d, delta, 5.0); ring_.rotation.z += delta * 1.5
	var want := Vector3.ZERO
	if mode in ["slide", "air"]: want = home + Vector3(sin(age * 0.8 + home.z) * 6.0, sin(age * 1.3) * 1.5 if flying else 0.0, 0) - global_position
	elif home.distance_to(global_position) > 0.5: want = home - global_position      # thrown away or pulled: walks back
	steer(want.limit_length(1.0) * minf(speed, want.length() * 3.0), delta)
	if mode != "shooter": return
	_shot -= delta
	if _shot < 0.35 and _shot + delta >= 0.35: FX.sphere(center(), color, 1.6, 0.3); Audio.play("enemy_charge", center(), 1.3)
	if _shot <= 0.0: _shot = 2.4; var s := shoot_at(lead(17.0, 0.9), 17.0, 1.0); s.size *= 1.6
