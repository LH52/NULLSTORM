class_name WorldMerchant extends Node3D
## The one who sells at the end of everything. Huge, calm, made of night.
var _t := 0.0
var _hands: Array = []
var _head: Node3D
var _eyes: Array = []
var _lamps: Array = []
func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	var cloak := WorldScenery.material("cloak"); var gold := WorldScenery.material("glow", 0, 2, "", {"col": Color(1.0, 0.72, 0.25), "power": 2.2}); var plate := WorldScenery.material("mega", Game.arena.sector, 2, "#define LOOK 3", {"noise_tex": WorldMeshes.noise(), "key_dir": Vector3(0.3, 0.6, 1.0), "key_col": Vector3(1.0, 0.85, 0.7)})
	var body := ArrayMesh.new(); body = _robe(); _m(self, body, cloak, Transform3D(Basis().scaled(Vector3(46, 52, 34)), Vector3(0, -6, 0)))
	_head = Node3D.new(); _head.position = Vector3(0, 22, 3); add_child(_head); _m(_head, WorldMeshes.get_mesh("ball"), cloak, Transform3D(Basis().scaled(Vector3(17, 20, 17)), Vector3(0, 0, -2))); _m(_head, WorldMeshes.get_mesh("ball"), WorldScenery.material("cloak", 0, 2, "", {"hole": 1.0}), Transform3D(Basis().scaled(Vector3(12.5, 15.5, 8)), Vector3(0, -0.5, 4.2)))
	_one(_head, "hex", plate, Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, PI / 6), Vector3(0, -0.8, 9.4)), Vector3(8.0, 0.7, 10.5))
	for k: float in [-1.0, 1.0]: var e := _m(_head, WorldMeshes.get_mesh("gem"), gold, Transform3D(Basis(Vector3.BACK, k * 1.15).scaled_local(Vector3(1.2, 2.5, 0.9)), Vector3(k * 1.9, 0.4, 10.3))); _eyes.append(e)
	_m(_head, WorldMeshes.get_mesh("gem"), gold, Transform3D(Basis().scaled(Vector3(0.9, 2.0, 0.9)), Vector3(0, 3.0, 10.3)))
	for i in 3: _m(_head, WorldMeshes.get_mesh("torus"), gold, Transform3D(Basis(Vector3.RIGHT, PI / 2 - 0.12).scaled(Vector3.ONE * (12.5 + i * 1.9)), Vector3(0, 2.5, -7.0 - i)))
	for k: float in [-1.0, 1.0]:
		var h := Node3D.new(); h.position = Vector3(k * 21, 3, 20); add_child(h); _hands.append(h); _one(h, "hex", plate, Transform3D(Basis(), Vector3.ZERO), Vector3(7.5, 1.6, 6.5))
		for f in 4:
			var x := (f - 1.5) * 1.75; _one(h, "box", plate, Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(x, 0.5, 4.6)), Vector3(1.2, 1.1, 4.0)); _one(h, "box", plate, Transform3D(Basis(Vector3.RIGHT, -0.95), Vector3(x, 2.4, 7.3)), Vector3(1.0, 0.9, 3.4)); _one(h, "hexcone", plate, Transform3D(Basis(Vector3.RIGHT, -1.0), Vector3(x, 4.2, 8.6)), Vector3(0.9, 1.8, 0.9))
		_one(h, "box", plate, Transform3D(Basis(Vector3.UP, k * -0.8) * Basis(Vector3.RIGHT, -0.4), Vector3(k * -4.3, 0.7, 1.8)), Vector3(1.3, 1.2, 4.2))
		var it := _m(h, WorldMeshes.get_mesh("gem"), WorldScenery.material("glow", 0, 2, "", {"col": Game.accent_a if k < 0 else Game.accent_b, "power": 2.4}), Transform3D(Basis().scaled(Vector3.ONE * 2.6), Vector3(0, 5.5, 2.5))); _lamps.append(it)
	for i in 9:
		var a := (i - 4) * 0.42; var l := _m(self, WorldMeshes.get_mesh("gem"), WorldScenery.material("glow", 0, 2, "", {"col": Color(1.0, 0.6, 0.2) if i % 2 else Game.accent_b, "power": 2.6}), Transform3D(Basis().scaled(Vector3(0.9, 1.3, 0.9)), Vector3(sin(a) * 34, 6 + absf(i - 4) * 2.5, 34 - cos(a) * 12))); _lamps.append(l)
func _robe() -> ArrayMesh:          # bell shape with shoulders
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array(); var S := 64; var prof := [[0.5, 0.10], [0.46, 0.20], [0.40, 0.33], [0.30, 0.40], [0.15, 0.40], [0.0, 0.42], [-0.2, 0.46], [-0.35, 0.50], [-0.5, 0.56]]
	for r in prof.size():
		var a0: Array = prof[maxi(0, r - 1)]; var a1: Array = prof[mini(prof.size() - 1, r + 1)]; var sl := Vector2(a0[0] - a1[0], a1[1] - a0[1]).normalized()
		for s in S + 1: var a := TAU * s / S; v.append(Vector3(sin(a) * prof[r][1], prof[r][0], cos(a) * prof[r][1])); n.append(Vector3(sin(a) * sl.x, sl.y, cos(a) * sl.x)); u.append(Vector2(float(s) / S, 0.5 - prof[r][0]))
	for r in prof.size() - 1:
		for s in S: var a := r * (S + 1) + s; ix.append_array([a, a + 1, a + S + 1, a + 1, a + S + 2, a + S + 1])
	return WorldMeshes._commit(v, n, u, u.duplicate(), ix)
func _m(p: Node3D, mesh: Mesh, mat: Material, x: Transform3D) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = mat; m.transform = x; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(m); return m
func _one(p: Node3D, mesh: String, mat: Material, x: Transform3D, size: Vector3) -> void:      # the big scenery shader wants a MultiMesh
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = WorldMeshes.get_mesh(mesh); mm.instance_count = 1; mm.set_instance_transform(0, Transform3D(x.basis.scaled_local(size), x.origin)); mm.set_instance_custom_data(0, Color(0.03, 0, 0.9, 0)); var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(i)
func _process(delta: float) -> void:
	_t += delta; position.y = sin(_t * 0.5) * 1.2; var p = Game.player
	if is_instance_valid(p): var d := to_local(p.global_position) - _head.position; _head.rotation.y = lerp_angle(_head.rotation.y, clampf(atan2(d.x, d.z), -0.7, 0.7), delta * 1.5); _head.rotation.x = lerpf(_head.rotation.x, clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.1, 0.55), delta * 1.5)
	var blink := 1.0 if fmod(_t, 5.3) > 0.16 else 0.08
	for i in 2: _eyes[i].scale.y = 2.5 * blink; _hands[i].position.y = 3.0 + sin(_t * 0.7 + i * 1.6) * 1.6; _hands[i].rotation.z = sin(_t * 0.45 + i) * 0.08
	for i in _lamps.size(): _lamps[i].rotation.y = _t * (0.5 + 0.1 * i)
