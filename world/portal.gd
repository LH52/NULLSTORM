class_name WorldPortal extends Node3D
## One gate. Its origin is the middle of the window, 4.3 m above the floor; local +Z looks at the player
signal entered
const ICONS := {"fight": 0, "elite": 1, "horde": 2, "trial": 3, "weapon": 4, "shop": 5, "boss": 6}
var color := Color.CYAN
var open := 0.0
var used := false
var closing := false
var _win: ShaderMaterial
var _rings: Array = []
var _t := 0.0
var _size := 1.0
var ar: Area3D
func setup(o: Dictionary, size := 1.0) -> void:
	color = o.get("color", Color.CYAN); _size = size; add_to_group("portal"); physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; var R := 3.7 * size
	_win = WorldScenery.material("gate", 0, 2, "", {"col": color, "icon": ICONS.get(str(o.get("icon", "fight")), 0), "open": 0.0}); var w := _mesh("quad", _win, Transform3D(Basis().scaled(Vector3(R * 2, R * 2, 1)), Vector3.ZERO)); w.name = "Window"
	var glow := WorldScenery.material("glow", 0, 2, "", {"col": color, "power": 3.4}); _mesh("torus", glow, Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(Vector3.ONE * (R * 1.03)), Vector3.ZERO))
	var metal := WorldScenery.material("arena", Game.arena.sector if is_instance_valid(Game.arena) else 0, 1, "", {"noise_tex": WorldMeshes.noise()})
	for k in 2:            # two crowns of blades, turning against each other
		var n := 10 if k == 0 else 16; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = WorldMeshes.get_mesh("box"); mm.instance_count = n
		for i in n:
			var a := TAU * i / n; var s := Vector3(0.5, 1.5, 0.7) if k == 0 else Vector3(0.9, 0.3, 0.35); var r := R * (1.16 if k == 0 else 1.42); mm.set_instance_transform(i, Transform3D((Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, 0.35 if k == 0 else 0.0)).scaled_local(s * size), Vector3(-sin(a) * r, cos(a) * r, 0))); mm.set_instance_color(i, color); mm.set_instance_custom_data(i, Color(2.0 if k == 0 else 4.0, randf(), 1.5, 0))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = metal; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); _rings.append(mi)
	_mesh("tube", WorldScenery.material("beam", 0, 2, "", {"col": color, "power": 0.55, "fade_ends": 0.02}), Transform3D(Basis().scaled(Vector3(R * 1.1, 110, R * 1.1)), Vector3(0, 55 + R, 0)))
	_label(str(o.get("title", "")), Vector3(0, R * 1.62 + 1.5, 0), 190, 0.0125 * size, color.lerp(Color.WHITE, 0.55), 30); _label(str(o.get("text", "")), Vector3(0, R * 1.62 + 0.15, 0), 84, 0.0115 * size, Color(0.92, 0.94, 1.0), 22)
	if Save.setting("quality") >= 1: var l := OmniLight3D.new(); l.light_color = color; l.omni_range = 15.0 * size; l.light_energy = 2.5; l.position = Vector3(0, 0, 2); add_child(l)
	ar = Area3D.new(); ar.collision_layer = 0; ar.collision_mask = 2; ar.monitorable = false; var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(R * 1.7, R * 2.3, 1.8); c.shape = b; ar.add_child(c); add_child(ar); ar.body_entered.connect(_enter)
	scale = Vector3.ONE * 0.02; var t := create_tween().set_parallel(); t.tween_property(self, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_property(self, "open", 1.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.25)
func _mesh(mesh: String, mat: Material, x: Transform3D) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = WorldMeshes.get_mesh(mesh); m.material_override = mat; m.transform = x; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); return m
func _label(text: String, p: Vector3, size: int, px: float, col: Color, outline: int) -> void:
	var l := Label3D.new(); l.text = text; l.font_size = size; l.pixel_size = px; l.modulate = col; l.outline_modulate = Color(0.0, 0.0, 0.02, 0.9); l.outline_size = outline; l.position = p; l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; l.width = 760; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if size < 100 else TextServer.AUTOWRAP_OFF; l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM if size > 100 else VERTICAL_ALIGNMENT_TOP; l.no_depth_test = false; l.double_sided = true; add_child(l)
func _enter(body) -> void:
	if used or closing or body != Game.player or open < 0.5: return
	used = true; entered.emit()
func _process(delta: float) -> void:
	if open >= 0.5 and not used and not closing and is_instance_valid(Game.player) and ar.overlaps_body(Game.player): _enter(Game.player); return      # he may already stand in it while it opens
	_t += delta; var p = Game.player; var d: float = p.global_position.distance_to(global_position) if is_instance_valid(p) else 99.0; var near := clampf(1.0 - (d - 4.0) / 14.0, 0.0, 1.0)
	_win.set_shader_parameter("open", open); _win.set_shader_parameter("near", near); _rings[0].rotation.z = _t * (0.25 + near); _rings[1].rotation.z = -_t * (0.4 + near * 1.6)
	if is_instance_valid(p) and not closing:          # the window turns to the player until he is close
		var to: Vector3 = (p.global_position - global_position) * Vector3(1, 0, 1)
		if d > 9.0 and to.length() > 1.0: rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 1.0 - exp(-delta * 3.0))
func close() -> void:
	closing = true; var t := create_tween(); t.tween_property(self, "scale", Vector3.ONE * 0.01, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); t.tween_callback(queue_free)
