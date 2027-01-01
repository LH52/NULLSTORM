class_name WorldFeatures extends Node3D
## Jump pads, boost rings, grapple points and gliding floors of one arena
var arena
var pads: Array = []         # {from, to, v, mat, cool}
var rings: Array = []
var movers: Array = []
var _t := 0.0
func setup(a, b: WorldBuilder) -> void:
	arena = a
	for p in b.pads: _pad(p[0], p[1], p[3])
	for r in b.rings: _ring(r[0], r[1], r[2])
	if b.grapples: _grapples(b.grapples)
	for m in b.movers: _mover(m, b)
func _area(pos: Vector3, s: Shape3D, hit: Callable) -> Area3D:
	var a := Area3D.new(); a.collision_layer = 0; a.collision_mask = 2; a.monitorable = false; var c := CollisionShape3D.new(); c.shape = s; a.add_child(c); a.position = pos; a.body_entered.connect(hit); add_child(a); return a
func _mesh(mesh: String, mat: Material, x: Transform3D) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = WorldMeshes.get_mesh(mesh); m.material_override = mat; m.transform = x; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); return m
func _pad(from: Vector3, to: Vector3, extra: float) -> void:
	var col := Color(0.25, 1.0, 0.55) if arena.sector != 2 else Color(1.0, 0.45, 0.1); var mat := WorldScenery.material("pad", 0, 2, "", {"col": col, "kind": 0.0}); var d := {"from": from, "to": to, "extra": extra, "mat": mat, "cool": 0.0, "hit": 0.0}; pads.append(d)
	_mesh("quad", mat, Transform3D(Basis(Vector3.RIGHT, -PI / 2).scaled(Vector3.ONE * 4.4), from + Vector3(0, 0.07, 0))); var b := WorldScenery.material("beam", 0, 2, "", {"col": col, "power": 0.45, "fade_ends": 0.02}); _mesh("tube", b, Transform3D(Basis().scaled(Vector3(3.0, 6.0, 3.0)), from + Vector3(0, 3.0, 0)))
	var s := CylinderShape3D.new(); s.radius = 1.7; s.height = 1.2; _area(from + Vector3(0, 0.6, 0), s, func(body): _launch(body, d))
func _launch(p, d: Dictionary) -> void:
	if p != Game.player or d.cool > 0.0 or Game.up.y < 0.0 or p.dead: return
	d.cool = 0.5; d.hit = 1.0; p.launch(WorldBuilder.ballistic(p.global_position, d.to, d.extra)); Audio.play("jump_pad", d.from); FX.ring(d.from + Vector3(0, 0.2, 0), Color(0.3, 1, 0.6), 5.0)
func _ring(pos: Vector3, dir: Vector3, speed: float) -> void:
	var b := Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT); var col: Color = Game.accent_b; var mat := WorldScenery.material("pad", 0, 2, "", {"col": col, "kind": 1.0}); var d := {"pos": pos, "dir": dir, "speed": speed, "mat": mat, "cool": 0.0, "hit": 0.0}; rings.append(d)
	_mesh("torus", WorldScenery.material("glow", 0, 2, "", {"col": col, "power": 2.6}), Transform3D(b * Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(2.9, 2.9, 2.9)), pos)); _mesh("quad", mat, Transform3D(b.scaled(Vector3.ONE * 5.6), pos))
	for k: float in [-0.9, 0.9]: _mesh("torus", WorldScenery.material("glow", 0, 2, "", {"col": Game.accent_a, "power": 1.6}), Transform3D(b * Basis(Vector3.RIGHT, PI / 2).scaled(Vector3.ONE * (2.3 if k < 0 else 2.6)), pos + dir * k * -1.4))
	var s := SphereShape3D.new(); s.radius = 2.9; _area(pos, s, func(body): _boost(body, d))
func _boost(p, d: Dictionary) -> void:
	if p != Game.player or d.cool > 0.0 or p.dead: return
	var v: Vector3 = p.velocity; var dir: Vector3 = d.dir
	if v.dot(dir) < -4.0: dir = -dir                 # rings work from both sides
	if dir.y * Game.up.y < 0.0: dir.y = -dir.y
	d.cool = 0.6; d.hit = 1.0; p.launch(dir * maxf(d.speed, v.length() * 1.15) + Game.up * 6.0); Audio.play("boost", d.pos); FX.ring(d.pos, Game.accent_b, 7.0, 0.4, dir); FX.shake(0.15); Style.add(12.0, "SLIPSTREAM")
func _grapples(l: Array[Vector3]) -> void:
	var g := WorldScenery.material("glow", 0, 2, "", {"col": Color(1.0, 0.95, 0.6) if arena.sector != 1 else Color(0.5, 0.9, 1.0), "power": 3.2}); var h := WorldScenery.material("pad", 0, 2, "", {"col": Color(1.0, 0.9, 0.45) if arena.sector != 1 else Color(0.4, 0.85, 1.0), "kind": 2.0})
	for p in l:
		var n := Node3D.new(); n.position = p; n.add_to_group("grapple"); add_child(n); _mesh("gem", g, Transform3D(Basis().scaled(Vector3.ONE * 1.1), p)); var q := _mesh("quad", h, Transform3D(Basis(), p)); q.extra_cull_margin = 8.0
func _mover(m: Dictionary, b: WorldBuilder) -> void:
	var a := AnimatableBody3D.new(); a.collision_layer = 1; a.collision_mask = 0; a.sync_to_physics = false; var c := CollisionShape3D.new(); c.shape = b.shape("box", m.size); a.add_child(c); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = WorldMeshes.get_mesh("box"); mm.instance_count = 2
	mm.set_instance_transform(0, Transform3D(Basis().scaled(m.size), Vector3.ZERO)); mm.set_instance_color(0, Color(0, 0, 0, 1)); mm.set_instance_custom_data(0, Color(0, 0.5, 1.4, 0)); mm.set_instance_transform(1, Transform3D(Basis().scaled(Vector3(m.size.x * 0.5, 0.5, m.size.z * 0.5)), Vector3(0, -0.8, 0))); mm.set_instance_color(1, Color(0, 0, 0, 0)); mm.set_instance_custom_data(1, Color(4, 0.2, 1, 0))
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = b.mat; a.add_child(i); a.position = m.c; add_child(a); m.body = a; movers.append(m)
func _physics_process(delta: float) -> void:
	_t += delta
	for m in movers: m.body.position = m.c + m.way * sin(TAU * (_t / m.period + m.phase))
	for l in [pads, rings]:
		for d in l:
			d.cool -= delta
			if d.hit > 0.0: d.hit = maxf(0.0, d.hit - delta * 2.5); d.mat.set_shader_parameter("hit", d.hit)
