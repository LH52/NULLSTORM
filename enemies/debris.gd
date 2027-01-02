class_name Debris extends Node3D
## Arms, plates and heads that fly off a dead enemy. One node for the whole room, moves everything itself.
const MAX := 90
const LIFE := 2.4
static var _me: Debris
var _l: Array = []             ## [node, velocity, spin axis, spin, age, free, up]
var _g: Array = []             ## ghosts: [meshes, age, time]
static func _wake(foe: Foe) -> void:
	if is_instance_valid(_me) and _me.is_inside_tree() and not _me.is_queued_for_deletion() and not _me.get_parent().is_queued_for_deletion(): return
	var home: Node = Game.arena if is_instance_valid(Game.arena) else foe.get_parent()
	_me = Debris.new(); home.add_child(_me)
## Leaves a fading copy of the enemy in the air
static func ghost(foe: Foe, time := 0.35) -> void:
	_wake(foe)
	if _me._g.size() > 14: return
	var l := []
	for p: MeshInstance3D in foe.solid_parts():
		if l.size() > 9: break
		var m := MeshInstance3D.new(); m.mesh = p.mesh; m.material_override = p.material_override; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_me.add_child(m); m.global_transform = p.global_transform; m.set_instance_shader_parameter("tint", foe.color); m.set_instance_shader_parameter("charge", 1.0); m.set_instance_shader_parameter("fade", 0.35); l.append(m)
	_me._g.append([l, 0.0, time])
static func burst(foe: Foe, hit: Hit, power := 1.0) -> void:
	_wake(foe)
	var c := foe.center(); var parts: Array = foe.solid_parts(); var n := 0; var dir := hit.dir if hit else Vector3.ZERO
	for p: MeshInstance3D in parts:
		if n >= 12 or _me._l.size() >= MAX: break
		if not p.is_visible_in_tree(): continue
		var gt := p.global_transform
		for k in p.get_children(): k.visible = false
		p.get_parent().remove_child(p); _me.add_child(p); p.global_transform = gt; p.reset_physics_interpolation()
		p.set_instance_shader_parameter("flash", 0.0); p.set_instance_shader_parameter("charge", 1.0)
		p.set_instance_shader_parameter("warn", Color(1, .5, .2)); var out := (gt.origin - c).normalized() + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5)
		_me._l.append([p, (out * randf_range(5, 13) + dir * randf_range(4, 16) + Game.up * randf_range(3, 9)) * power, Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), randf_range(6, 16), randf_range(-0.35, 0.0), 0.0, Game.up]); n += 1
var _q := PhysicsRayQueryParameters3D.new()
func _physics_process(delta: float) -> void:
	var space := get_world_3d().direct_space_state; _q.collision_mask = 1
	for i in range(_g.size() - 1, -1, -1):
		var g: Array = _g[i]; g[1] += delta
		for m in g[0]:
			if g[1] >= g[2]: m.queue_free()
			else: m.set_instance_shader_parameter("fade", 0.35 + 0.65 * g[1] / g[2])
		if g[1] >= g[2]: _g.remove_at(i)
	for i in range(_l.size() - 1, -1, -1):
		var d: Array = _l[i]; var p: MeshInstance3D = d[0]; d[4] += delta
		if d[4] > LIFE: p.queue_free(); _l.remove_at(i); continue
		d[1] -= d[6] * 26.0 * delta; p.rotate(d[2], d[3] * delta); var step: Vector3 = d[1] * delta; var at := p.global_position
		_q.from = at; _q.to = at + step + d[1].normalized() * .15; var r := space.intersect_ray(_q)          # real floors and walls
		if r: d[1] = d[1].bounce(r.normal) * (.45 if absf(d[1].dot(r.normal)) > 2.0 else .0) + (d[1] - r.normal * d[1].dot(r.normal)) * .35; d[3] *= .55; p.global_position = r.position + r.normal * .16
		else: p.global_translate(step)
		p.set_instance_shader_parameter("fade", clampf((d[4] - LIFE + .7) / .7, 0.0, 1.0)); p.set_instance_shader_parameter("charge", maxf(0.0, 1.0 - d[4] * 2.0))
