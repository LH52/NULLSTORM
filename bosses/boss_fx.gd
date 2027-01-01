class_name BossFX
## Shared materials, meshes and the dangerous things bosses leave in the arena (beams, shock waves, giant shots, hooks).
static var _c := {}
static func shader(n: String) -> Shader: return load("res://bosses/shaders/%s.gdshader" % n)
static func mat(n: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = shader(n)
	for k in params: m.set_shader_parameter(k, params[k])
	return m
static func shared(n: String) -> ShaderMaterial:
	if not _c.has(n): _c[n] = mat(n)
	return _c[n]
static func inst(mesh: Mesh, m: Material, parent: Node = null) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = mesh; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parent: parent.add_child(i)
	return i
static func tube() -> Mesh:
	if not _c.has("tube"):
		var m := CylinderMesh.new(); m.top_radius = 0.5; m.bottom_radius = 0.5; m.height = 1.0; m.radial_segments = 14; m.rings = 1; m.cap_top = false; m.cap_bottom = false; _c["tube"] = m
	return _c["tube"]
static func wall_ring() -> Mesh:
	if not _c.has("wring"):
		var m := CylinderMesh.new(); m.top_radius = 1.0; m.bottom_radius = 1.0; m.height = 1.0; m.radial_segments = 128; m.rings = 1; m.cap_top = false; m.cap_bottom = false; _c["wring"] = m
	return _c["wring"]
static func ball(r := 1.0, seg := 32) -> Mesh:
	var k := "ball%s_%d" % [r, seg]
	if not _c.has(k):
		var m := SphereMesh.new(); m.radius = r; m.height = r * 2; m.radial_segments = seg; m.rings = seg / 2; _c[k] = m
	return _c[k]
static func quad(s := 1.0) -> Mesh:
	var k := "quad%s" % s
	if not _c.has(k): var m := QuadMesh.new(); m.size = Vector2(s, s); _c[k] = m
	return _c[k]
static func along(a: Vector3, b: Vector3) -> Basis:      ## y axis from a to b
	var d := (b - a).normalized(); var s := d.cross(Vector3.UP if absf(d.y) < 0.99 else Vector3.RIGHT).normalized(); return Basis(s, d, s.cross(d))
static func alive_player() -> bool: return is_instance_valid(Game.player) and not Game.player.dead

## Distance from the player's body to a line
static func player_dist(a: Vector3, b: Vector3) -> float:
	var p = Game.player; var n := Geometry3D.get_closest_points_between_segments(a, b, p.global_position + Game.up * 0.4, p.global_position + Game.up * 1.5); return n[0].distance_to(n[1])

class Beam extends MeshInstance3D:
	var a := Vector3.ZERO; var b := Vector3.UP; var width := 1.0; var warm := 1.0; var dur := 1.0; var dmg := 20.0; var t := 0.0
	var path := Callable()        ## func(t since active) -> [a, b], moves the beam
	var occlude := false          ## stops at the world, so cover works
	var color := Color(1, .1, .3)
	var boss: Boss; var done := false; var snd := "boss_laser"; var end := Vector3.ZERO; var _last := -1.0; var _pw := -1.0
	func step(delta: float) -> void:
		t += delta; var at := t - warm
		if path.is_valid():
			var r: Array = path.call(at); a = r[0]; b = r[1]
		end = b
		if occlude:
			var q := PhysicsRayQueryParameters3D.create(a, b, 1); q.hit_from_inside = false
			if boss: q.exclude = boss.solid_rids
			var r := get_world_3d().direct_space_state.intersect_ray(q)
			if r: end = r.position
		var l := maxf(0.1, a.distance_to(end)); var k := BossFX.along(a, end); transform = Transform3D(Basis(k.x * width, k.y * l, k.z * width), (a + end) * 0.5)
		var pw := 0.0 if at < 0.0 else minf(1.0, at / 0.07)
		if at >= 0.0 and _last < 0.0 and snd != "": Audio.play(snd, a)
		if occlude and at >= 0.0 and end != b and Engine.get_physics_frames() % 5 == 0: FX.impact(end, (a - end).normalized(), color)
		_last = at
		if pw != _pw: _pw = pw; set_instance_shader_parameter("power", pw)
		set_instance_shader_parameter("len", l); set_instance_shader_parameter("fade", clampf((dur - at) / 0.18, 0.0, 1.0) * minf(1.0, t / 0.1))
		if at > 0.04 and at < dur - 0.05 and BossFX.alive_player() and Game.player.can_be_hit() and BossFX.player_dist(a, end) < width * 0.5 + 0.32: boss.hit_player(dmg, a)
		if at >= dur: done = true

class Wave extends MeshInstance3D:
	var r := 1.0; var speed := 22.0; var max_r := 75.0; var dmg := 16.0; var high := 1.25; var color := Color(1, .3, .1)
	var gap_at := 0.0; var gap_w := 0.0; var inward := false
	var boss: Boss; var done := false; var _used := false
	func step(delta: float) -> void:
		var old := r; r += speed * delta * (-1.0 if inward else 1.0)
		if (not inward and r >= max_r) or (inward and r <= 2.0): done = true
		scale = Vector3(maxf(r, 0.1), high * 1.9, maxf(r, 0.1)); set_instance_shader_parameter("rad", r); set_instance_shader_parameter("fade", clampf((max_r - r) / 9.0, 0.0, 1.0) if not inward else clampf((r - 2.0) / 5.0, 0.0, 1.0))
		if _used or not BossFX.alive_player(): return
		var p: Vector3 = Game.player.global_position - global_position; var feet := p.y * Game.up.y if Game.up.y > 0 else p.y + 1.8; var d := Vector2(p.x, p.z).length()
		var lo := minf(old, r) - 0.5; var hi := maxf(old, r) + 0.5
		if d > lo and d < hi and feet > -1.5 and feet < high and Game.player.can_be_hit():
			if gap_w > 0.0 and absf(angle_difference(atan2(p.z, p.x), gap_at)) < gap_w: return
			_used = true; boss.hit_player(dmg, global_position); Game.player.impulse(Game.up * 9.0)

## A huge projectile with a body. Parry it: it flies back and hurts the boss a lot
class Giant extends MeshInstance3D:
	var s: Shot; var boss: Boss; var done := false; var spin := Vector3(1, .6, .3); var gold := false; var size := 1.0; var wave := 0.0; var power := 0.03
	func _ready() -> void: physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	func _process(delta: float) -> void:
		if s == null: return
		global_position = s.pos + s.vel / Engine.physics_ticks_per_second * (Engine.get_physics_interpolation_fraction() - 1.0); rotate(spin.normalized(), delta * spin.length() * 2.0)
		scale = Vector3.ONE * size * minf(1.0, 0.2 + s.age * 3.0)
	func step(_d: float) -> void:
		if s.friendly and not gold:
			gold = true; s.target = boss; s.homing = 6.0; s.blast = 0.0; s.life = 6.0; set_instance_shader_parameter("charge", 1.5); FX.ring(s.pos, Color(1, .9, .3), 8.0); Game.hitstop(0.07)
		if gold and is_instance_valid(boss) and s.pos.distance_to(boss.center()) < boss.parry_reach and not s.dead: s.dead = true; boss.parried(s.pos, power)
		elif gold and s.dead and not s.hit_list.is_empty() and is_instance_valid(boss): boss.parried(s.pos, power)
		if s.dead or s.age > s.life:
			done = true; FX.explosion(s.pos, s.color, size * 2.2); FX.shake(0.35, s.pos); Audio.play("explode_big", s.pos)
			if wave > 0.0 and not gold: boss.wave(Vector3(s.pos.x, 0.0, s.pos.z), 20.0, wave, 12.0)

## Something to grapple. Shows through everything
class Hook extends Node3D:
	var m: MeshInstance3D
	func _ready() -> void: m = BossFX.inst(BossFX.quad(2.4), BossFX.shared("hook"), self); enable(true)
	func enable(on: bool) -> void:
		if on == is_in_group("grapple"): return
		visible = on
		if on: add_to_group("grapple")
		else: remove_from_group("grapple")
