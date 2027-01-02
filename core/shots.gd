extends Node
## Moves and draws every projectile in the game, in a few MultiMeshes.
const MAX := 1500
const LOOKS := ["orb", "bolt", "disc", "rocket", "shard", "star", "ring"]
var list: Array[Shot] = []
var _mm := {}
var _trail: MultiMesh
var root: Node3D
const SHADER := "shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled; void vertex(){} void fragment(){ float f = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5); ALBEDO = mix(vec3(1.0) * 2.5, COLOR.rgb * 3.0, clamp(f * 1.6 + 0.25, 0.0, 1.0)); }"
const TRAIL := "shader_type spatial; render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled; void fragment(){ float a = pow(UV.y, 2.0) * (1.0 - abs(UV.x * 2.0 - 1.0)); ALBEDO = COLOR.rgb * 2.5; ALPHA = a * 0.8; }"

func _ready() -> void:
	root = Node3D.new(); root.name = "ShotsRoot"; root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(root)
	for l in LOOKS: _mm[l] = _make(_mesh(l), SHADER)
	var q := QuadMesh.new(); q.size = Vector2(1, 1); q.orientation = PlaneMesh.FACE_Y
	_trail = _make(q, TRAIL)
func _make(mesh: Mesh, code: String) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = mesh; mm.instance_count = MAX; mm.visible_instance_count = 0
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000)
	var s := Shader.new(); s.code = code; var m := ShaderMaterial.new(); m.shader = s; i.material_override = m
	root.add_child(i); return mm
func _mesh(l: String) -> Mesh:
	match l:
		"bolt":
			var m := CapsuleMesh.new(); m.radius = 0.12; m.height = 1.6; m.radial_segments = 8; m.rings = 2; return _turn(m)
		"disc":
			var m := CylinderMesh.new(); m.top_radius = 0.6; m.bottom_radius = 0.6; m.height = 0.08; m.radial_segments = 20; return m
		"rocket":
			var m := CylinderMesh.new(); m.top_radius = 0.02; m.bottom_radius = 0.16; m.height = 0.8; m.radial_segments = 8; return _turn(m)
		"shard":
			var m := PrismMesh.new(); m.size = Vector3(0.35, 1.3, 0.15); return _turn(m)
		"star":
			var m := BoxMesh.new(); m.size = Vector3.ONE * 0.5; return m
		"ring":
			var m := TorusMesh.new(); m.inner_radius = 0.38; m.outer_radius = 0.5; m.rings = 20; m.ring_segments = 8; return m
	var o := SphereMesh.new(); o.radius = 0.3; o.height = 0.6; o.radial_segments = 14; o.rings = 7; return o
func _turn(m: PrimitiveMesh) -> Mesh:      # long side along -Z
	var a := m.get_mesh_arrays(); var b := Basis(Vector3.RIGHT, -PI / 2)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
		var v: PackedVector3Array = a[k]
		for i in v.size(): v[i] = b * v[i]
		a[k] = v
	a[Mesh.ARRAY_TANGENT] = null
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return am

func fire(s: Shot) -> Shot:
	if list.size() >= MAX: return s
	if not s.friendly: s.damage *= Game.enemy_damage_mult(); s.vel *= Game.pace.shot; s.accel *= Game.pace.shot
	list.append(s); return s
func clear() -> void: list.clear()
func clear_enemy(pos := Vector3.ZERO, radius := INF) -> int:      ## wipes enemy shots near a point
	var n := 0
	for s: Shot in list:
		if not s.friendly and not s.dead and s.pos.distance_to(pos) < radius: s.dead = true; FX.hit_spark(s.pos, Vector3.UP, null); n += 1
	return n
## Sends enemy shots near a point back where the player looks. Returns how many
func reflect(pos: Vector3, radius: float, dir: Vector3, mult := 4.0) -> int:
	var n := 0
	for s: Shot in list:
		if s.friendly or s.dead or not s.parryable or s.pos.distance_to(pos) > radius: continue
		s.friendly = true; s.vel = dir * maxf(70.0, s.vel.length() * 2.0); s.damage *= mult; s.source = "parry"; s.life = 4.0; s.age = 0.0; s.drop = 0.0; s.color = Color(1, 0.9, 0.3); s.blast = maxf(s.blast, 3.0)
		s.target = Combat.nearest_enemy(pos + dir * 20.0, 45.0); s.homing = 5.0 if s.target else 0.0; s.on_hit = Callable(); s.on_end = Callable(); s.on_tick = Callable(); s.accel = 0.0; n += 1
	return n

func _physics_process(delta: float) -> void:
	if list.is_empty(): return
	var space := get_viewport().world_3d.direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	var pl = Game.player if is_instance_valid(Game.player) and not Game.player.dead else null
	var pa := Vector3.ZERO; var pb := Vector3.ZERO
	if pl: pa = pl.global_position + Game.up * 0.4; pb = pl.global_position + Game.up * 1.5
	for s: Shot in list.duplicate():
		if s.dead: continue
		s.age += delta
		if s.age > s.life:
			_end(s, s.pos); continue
		if s.drop: s.vel -= Game.up * s.drop * delta
		if s.accel: s.vel = s.vel.normalized() * maxf(1.0, s.vel.length() + s.accel * delta)
		if s.homing > 0.0:
			var t = s.target if s.friendly else pl
			if s.friendly and (not is_instance_valid(t) or t.dead): t = Combat.nearest_enemy(s.pos, 40.0, s.hit_list); s.target = t
			if t:
				var want: Vector3 = ((t.center() if s.friendly else pb) - s.pos).normalized(); var cur := s.vel.normalized(); var ang := cur.angle_to(want)
				if ang > 0.01: s.vel = cur.slerp(want, minf(1.0, s.homing * delta / ang)).normalized() * s.vel.length() if ang < 3.1 else s.vel.rotated(Vector3.UP, 0.1)
		if s.on_tick.is_valid():
			s.on_tick.call(s, delta)
			if s.dead: continue
		var to := s.pos + s.vel * delta
		if not s.friendly and pl:
			var near := Geometry3D.get_closest_points_between_segments(s.pos, to, pa, pb)
			if near[0].distance_to(near[1]) < s.radius + 0.4 and pl.can_be_hit():
				_boom_or_hit_player(s, near[0], pl); continue
		q.from = s.pos; q.to = to + s.vel.normalized() * minf(s.radius, 0.3); q.collision_mask = 5 if s.friendly else 1; q.collide_with_areas = s.friendly
		var ex: Array[RID] = []
		for h in s.hit_list:
			if is_instance_valid(h) and h is CollisionObject3D: ex.append(h.get_rid())
		q.exclude = ex
		var r := space.intersect_ray(q)
		if s.friendly:
			var v = Combat.victim(r.collider) if r else null
			if v == null:                                     # thick shots: also anything close to the path
				var e = _near_path(s, to)
				if e and (not r or e.center().distance_squared_to(s.pos) < r.position.distance_squared_to(s.pos)): v = e; r = {"position": Geometry3D.get_closest_point_to_segment(e.center(), s.pos, to), "normal": -s.vel.normalized(), "collider": e}
			var m: int = Swarm.ray(s.pos, r.position if r else to, s.radius)
			if m >= 0:
				var mp: Vector3 = Swarm.position_of(m); Swarm.hurt(m, _hit(s, mp)); FX.hit_spark(mp, -s.vel.normalized(), null)
				if s.on_hit.is_valid(): s.on_hit.call(s, null, mp, -s.vel.normalized())
				if s.pierce <= 0: _end(s, mp); continue
				s.pierce -= 1
			elif v:
				s.hit_list.append(r.collider); var h := _hit(s, r.position)
				if s.blast <= 0.0 or s.pierce > 0: Combat.damage(v, h, r.collider)
				FX.hit_spark(r.position, r.normal, h)
				if s.on_hit.is_valid(): s.on_hit.call(s, v, r.position, r.normal)
				if s.pierce <= 0: _end(s, r.position); continue
				s.pierce -= 1; s.pos = to; continue
		if r and Combat.victim(r.collider) == null:
			if s.on_hit.is_valid(): s.on_hit.call(s, null, r.position, r.normal)
			if s.dead: continue
			if s.bounce > 0:
				s.bounce -= 1; s.vel = s.vel.bounce(r.normal); s.pos = r.position + r.normal * 0.1; s.hit_list.clear(); FX.impact(r.position, r.normal); continue
			_end(s, r.position + r.normal * 0.1); FX.impact(r.position, r.normal); continue
		s.pos = to
	list = list.filter(func(x): return not x.dead)
func _near_path(s: Shot, to: Vector3):
	if s.radius < 0.2: return null
	for e in Game.enemies:
		if is_instance_valid(e) and not e.dead and not e.is_boss and not e in s.hit_list:
			var c: Vector3 = e.center()
			if absf(c.x - s.pos.x) < 6.0 and absf(c.z - s.pos.z) < 6.0 and Geometry3D.get_closest_point_to_segment(c, s.pos, to).distance_to(c) < e.radius + s.radius: return e
	return null
func _hit(s: Shot, p: Vector3) -> Hit:
	var h := Hit.make(s.damage, s.source, p, s.vel.normalized()); h.element = s.element; h.knock = s.knock; h.proc = s.proc; h.depth = s.depth; return h
func _boom_or_hit_player(s: Shot, p: Vector3, pl) -> void:
	if s.blast <= 0.0: pl.hurt(s.damage, s.pos - s.vel.normalized() * 3.0, _by(s))
	if s.on_hit.is_valid(): s.on_hit.call(s, pl, p, -s.vel.normalized())
	_end(s, p)
func _by(s: Shot) -> String:      # who fired it, for the death screen
	if s.source != "": return s.source
	if not is_instance_valid(s.owner_node): return ""
	return str(s.owner_node.get("title")) if s.owner_node.get("title") else str(s.owner_node.get("id"))
func _end(s: Shot, p: Vector3) -> void:
	if s.dead: return
	s.dead = true
	if s.blast > 0.0:
		FX.explosion(p, s.color, s.blast)
		if s.friendly: Combat.blast(p, s.blast, _hit(s, p))
		elif is_instance_valid(Game.player) and Game.player.center().distance_to(p) < s.blast + 0.5: Game.player.hurt(s.damage, p, _by(s))
	if s.on_end.is_valid(): s.on_end.call(s, p)

func _process(_d: float) -> void:
	var n := {}; var ti := 0; var f := Engine.get_physics_interpolation_fraction(); var dt := Engine.time_scale / Engine.physics_ticks_per_second; var cam := get_viewport().get_camera_3d()
	for l in LOOKS: n[l] = 0
	if cam:
		for s: Shot in list:
			if s.dead: continue
			var sp := s.vel.length(); var d := s.vel / sp if sp > 0.01 else Vector3.FORWARD; var p := s.pos + s.vel * dt * (f - 1.0)
			if s.off != Vector3.ZERO: p += s.off * exp(-s.age * 9.0)
			var u := Vector3.UP if absf(d.y) < 0.99 else Vector3.RIGHT
			var b := Basis.looking_at(d, u)
			if s.look in ["orb", "star", "ring"]: b = Basis(Vector3(0.3, 1, 0.2).normalized(), s.age * 9.0) if s.look != "orb" else Basis()
			elif s.look == "disc": b = Basis(u, s.age * 25.0)
			var mm: MultiMesh = _mm[s.look]; var i: int = n[s.look]
			mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * s.size), p)); mm.set_instance_color(i, s.color); n[s.look] = i + 1
			if s.trail and ti < MAX:
				var len := minf(sp * 0.07, sp * s.age) + 0.01; var side := d.cross(cam.global_position - p).normalized()
				var c := p - d * len * 0.5
				_trail.set_instance_transform(ti, Transform3D(Basis(side * 0.45 * s.size, side.cross(d), d * len * -1.0), c)); _trail.set_instance_color(ti, s.color * clampf((cam.global_position.distance_to(c) - 1.5) / 6.0, 0.0, 1.0)); ti += 1
	for l in LOOKS: _mm[l].visible_instance_count = n[l]
	_trail.visible_instance_count = ti
