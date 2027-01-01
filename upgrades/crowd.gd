class_name UpCrowd extends MultiMeshInstance3D
## Many equal things in one draw call. Call put() for each one between begin() and end(), each frame.
var _i := 0
static func make(mesh_name: String, shader: String, count: int) -> UpCrowd:
	var c := UpCrowd.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = UpLooks.mesh(mesh_name); mm.instance_count = count; mm.visible_instance_count = 0
	c.multimesh = mm; c.material_override = UpLooks.mat(shader); c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000)
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; return c
func begin() -> void: _i = 0
func put(pos: Vector3, basis_: Basis, color: Color) -> void:
	if _i >= multimesh.instance_count: return
	multimesh.set_instance_transform(_i, Transform3D(basis_, pos)); multimesh.set_instance_color(_i, color); _i += 1
func end() -> void:
	if multimesh.visible_instance_count != _i: multimesh.visible_instance_count = _i
static func look(dir: Vector3) -> Basis:
	if dir.length_squared() < 0.0001: return Basis()
	return Basis.looking_at(dir, Game.up if absf(dir.normalized().dot(Game.up)) < 0.98 else Vector3.RIGHT)
