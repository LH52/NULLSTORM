class_name BossPart extends AnimatableBody3D
## One solid or soft piece of a boss. Its collider tells Combat who is hurt (meta "hurt") and how much (meta "weak").
var boss: Boss
var size := 3.0               ## rough radius, used to find the part that was hit
var mult := 1.0               ## damage multiplier of ordinary hits
var armor := 0.0              ## health of a plate that can break off, 0 = none
var mesh: GeometryInstance3D
var aim := 1.0                ## how much this part attracts aim help and homing shots, 0 = not at all
var alive := true
var index := 0
var flash := 0.0
static func make(b: Boss, shape: Shape3D, solid := true, offset := Transform3D()) -> BossPart:
	var p := BossPart.new(); p.boss = b; p.sync_to_physics = false; p.collision_mask = 0; p.collision_layer = 1 if solid else 4; p.set_meta("hurt", b)
	if shape: p.add_shape(shape, offset)
	b.parts.append(p)
	if solid: b.solid_rids.append(p.get_rid())
	return p
func add_shape(shape: Shape3D, offset := Transform3D()) -> void:
	var c := CollisionShape3D.new(); c.shape = shape; c.transform = offset; add_child(c)
func weak(x: float) -> void: set_meta("weak", x); aim = maxf(aim, 2.0)
func enable(on: bool) -> void:
	alive = on
	for c in get_children(): if c is CollisionShape3D: c.set_deferred("disabled", not on)
func ping() -> void: flash = 1.0; boss.flashing[self] = true
func set_i(k: String, x: float) -> void: if is_instance_valid(mesh): mesh.set_instance_shader_parameter(k, x)
