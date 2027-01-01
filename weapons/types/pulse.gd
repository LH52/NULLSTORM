extends Weapon
func _init() -> void: damage = 11.0; rate = 10.0; heat_per_shot = 0.03
func build() -> void:
	var m := MeshInstance3D.new(); m.mesh = BoxMesh.new(); m.mesh.size = Vector3(0.12, 0.14, 0.7); m.position.z = -0.35; var s := StandardMaterial3D.new(); s.emission_enabled = true; s.emission = color; m.material_override = s; add_child(m)
func tick(_d: float, fire: bool, _fn: bool, _a: bool, _an: bool) -> void:
	if fire and ready_to_fire():
		var n := shots()
		for i in n: Shots.fire(projectile(spread_dir(0.6, i, n), 110.0, power())).look = "bolt"
		fired()
