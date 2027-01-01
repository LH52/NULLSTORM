extends Enemy
var _shot := 1.5
func _init() -> void: max_hp = 40.0; radius = 0.9; height = 1.0; speed = 9.0
func build() -> void:
	var m := MeshInstance3D.new(); m.mesh = PrismMesh.new(); m.mesh.size = Vector3(1.4, 1.8, 1.0); m.position.y = 1.0; m.material_override = FX.enemy_material(color); model.add_child(m)
func ai(delta: float) -> void:
	var d := to_player(); face(d, delta)
	steer(avoid(d.normalized() * speed if d.length() > 12.0 else -d.normalized() * 2.0) + separation() * 6.0, delta)
	_shot -= delta
	if _shot <= 0.0 and d.length() < 60.0: _shot = 2.0; shoot_at(lead(26.0, 0.6))
