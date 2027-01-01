class_name Cord extends RefCounted
## A soft limb: three points that lag behind in the world, drawn by cord.gdshader.
var node: MeshInstance3D
var length := 2.0
var dir := Vector3.BACK        ## where it wants to hang, in the model
var wave := 0.3
var stiff := 9.0
var phase := 0.0
var _p: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _set := false
static func make(foe: Foe, at: Vector3, dir_: Vector3, length_: float, r: float, glowing := 0.0, tip := 0.1) -> Cord:
	var c := Cord.new(); c.node = MeshInstance3D.new(); c.node.mesh = Kit.tube(r, tip); c.node.material_override = Kit.material("cord"); c.node.position = at; c.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.node.extra_cull_margin = length_; foe.model.add_child(c.node); c.node.set_instance_shader_parameter("tint", foe.color); c.node.set_instance_shader_parameter("glowing", glowing)
	c.length = length_; c.dir = dir_.normalized(); c.phase = at.x * 3.0 + at.y * 5.0 + at.z + randf(); foe.cords.append(c); return c
func step(gt: Transform3D, inv: Transform3D, delta: float, age: float) -> void:
	var o := gt * node.position; var d := (gt.basis * dir).normalized(); var s := length / 3.0; var prev := o; var side := gt.basis.x.normalized(); var b := gt.basis.y.normalized()
	for i in 3:
		var w := age * 4.0 + phase - i * 1.1; var goal := prev + d * s + (side * sin(w) + b * cos(w * 0.8)) * wave * (i + 1) * 0.5
		if not _set: _p[i] = goal
		_p[i] = _p[i].lerp(goal, 1.0 - exp(-delta * stiff / (i * 0.6 + 1.0)))
		var k := _p[i] - prev; var l := k.length()
		if l > s * 1.25: _p[i] = prev + k * (s * 1.25 / l)
		prev = _p[i]
	_set = true
	# control points from points on the curve, good enough and smooth
	var ib := inv; var q := node.position
	node.set_instance_shader_parameter("p1", ib * _p[0] - q); node.set_instance_shader_parameter("p2", ib * _p[1] - q); node.set_instance_shader_parameter("p3", ib * _p[2] - q)
