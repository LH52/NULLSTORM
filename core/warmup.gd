class_name Warmup extends CanvasLayer
## Shows every shader once behind a loading screen, so that the graphics driver compiles them now and not in the middle of a fight.
## The first start takes a while; the driver keeps the result, so later starts take about a second.
signal done
const LINES := ["IGNITING THE STARS", "SHARPENING THE VOID", "WAKING THE WARDENS", "CHARGING THE BASS", "BENDING SPACE", "LOADING BAD IDEAS"]
var _bar := ColorRect.new()
var _txt := Label.new()
var _note := Label.new()
var _t0 := Time.get_ticks_msec()
func _ready() -> void:
	layer = 120; process_mode = PROCESS_MODE_ALWAYS
	var bg := ColorRect.new(); bg.color = Color(0.01, 0.0, 0.03); bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	for l in [_txt, _note]: l.set_anchors_preset(Control.PRESET_FULL_RECT); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; add_child(l)
	_txt.add_theme_font_override("font", UiKit.DISP); _note.add_theme_font_override("font", UiKit.BODY)
	_txt.add_theme_font_size_override("font_size", 40); _txt.add_theme_color_override("font_color", Color(0.3, 0.95, 1.0)); _txt.offset_top = -60
	_note.add_theme_font_size_override("font_size", 20); _note.add_theme_color_override("font_color", Color(0.6, 0.55, 0.8)); _note.offset_top = 130
	_bar.color = Color(1.0, 0.1, 0.6); _bar.anchor_left = 0.3; _bar.anchor_right = 0.3; _bar.anchor_top = 0.53; _bar.anchor_bottom = 0.535; add_child(_bar)
	_run()
func _run() -> void:
	WorldScenery.globals(); var files := _find("res://"); var cam := Camera3D.new(); var root := Node3D.new(); root.position = Vector3(0, -4000, 0); add_child(root); root.add_child(cam); cam.make_current()
	var box := BoxMesh.new(); box.size = Vector3.ONE * 0.1; var sun := OmniLight3D.new(); sun.shadow_enabled = true; root.add_child(sun); var made: Array[Node] = []
	for i in files.size():
		var sh = load(files[i])
		if sh is Shader:
			var m := ShaderMaterial.new(); m.shader = sh
			if sh.get_mode() == Shader.MODE_SPATIAL:
				var at := Vector3((i % 9) * 0.2 - 0.8, float(i / 9) * 0.2 - 0.6, -2.0)
				var a := MeshInstance3D.new(); a.mesh = box; a.material_override = m; a.position = at; a.extra_cull_margin = 50.0; root.add_child(a); made.append(a)
				var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = box; mm.instance_count = 1; mm.set_instance_transform(0, Transform3D.IDENTITY)
				var b := MultiMeshInstance3D.new(); b.multimesh = mm; b.material_override = m; b.position = at; b.extra_cull_margin = 50.0; root.add_child(b); made.append(b)
			elif sh.get_mode() == Shader.MODE_CANVAS_ITEM:
				var c := ColorRect.new(); c.material = m; c.size = Vector2(4, 4); add_child(c); move_child(c, 0); made.append(c)
		_bar.anchor_right = 0.3 + 0.4 * float(i + 1) / files.size(); _txt.text = LINES[i * LINES.size() / files.size()]
		if Time.get_ticks_msec() - _t0 > 2500: _note.text = "Only the first start takes this long"
		if i % 2 == 1: await get_tree().process_frame
	for id in EnemyDB.LIST:                                # the bodies are built by code: do it now, not when the first one appears
		_txt.text = "WAKING THE " + EnemyDB.LIST[id].title; await get_tree().process_frame
		var e := EnemyDB.make(id); e.model = Node3D.new(); root.add_child(e.model); e.build(); made.append(e.model); e.model.position.z = -12.0; e.free()
	var key := "1.0 " + RenderingServer.get_video_adapter_name() + " " + RenderingServer.get_video_adapter_api_version()
	if Save.meta.seen.get("warm", "") != key:             # the worlds put their shaders together themselves: build each of them once
		_note.text = "Only the first start takes this long"
		for s in Game.SECTORS.size():
			_txt.text = "FORGING WORLD %d / %d" % [s + 1, Game.SECTORS.size()]; _bar.anchor_right = 0.3 + 0.4 * float(s) / Game.SECTORS.size(); await get_tree().process_frame; await get_tree().process_frame
			var rng := RandomNumberGenerator.new(); rng.seed = s; var a := Arena.new(); Game.arena = a; get_parent().add_child(a); a.build(s, "fight", rng, "")
			cam.global_position = a.player_start.origin + Vector3.UP * 2.0
			for i in 4: cam.rotation.y = i * PI / 2; cam.make_current(); await get_tree().process_frame; await get_tree().process_frame
			Game.arena = null; a.queue_free(); await get_tree().process_frame
		Save.meta.seen["warm"] = key; Save.store()
	for i in 6: await get_tree().process_frame
	if Dev.on: print("LOG warm-up: %d shaders in %d ms" % [files.size(), Time.get_ticks_msec() - _t0])
	for n in made: n.queue_free()
	done.emit()
func _find(d: String) -> Array:
	var o := []
	for f in DirAccess.get_files_at(d):
		f = f.trim_suffix(".remap")
		if f.get_extension() == "gdshader": o.append(d.path_join(f))
	for s in DirAccess.get_directories_at(d): if not s.begins_with("."): o += _find(d.path_join(s))
	return o
