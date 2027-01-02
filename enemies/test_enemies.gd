extends Node3D
## Tests. --scene=res://enemies/test_enemies.gd with
##  (nothing)      gallery: --only=husk,lancer  --act=crouch (state)  --heat=1  --dist=6  --turn=0.6  --shots=... --quit=...
##  --sheet        one picture of each kind in --out (calm and attacking), one run
##  --battle       every kind fights in a real arena against the bot, prints what is stuck or idle: --each=6 (seconds per kind)
##  --load=45      45 enemies: prints the milliseconds per physics frame
var _e: Array = []
var _cam: Camera3D
func _ready() -> void:
	if Dev.args.has("battle") or Dev.args.has("load"): add_child(load("res://enemies/test_battle.gd").new()); return
	_studio()
	if Dev.args.has("sheet"): _sheet(); return
	if Dev.args.has("portraits"): _portraits(); return
	var ids: PackedStringArray = str(Dev.opt("only", ",".join(EnemyDB.LIST.keys()))).split(","); var n := ids.size(); var gap := float(Dev.opt("gap", "4.5"))
	for i in n:
		var e: Enemy = EnemyDB.make(ids[i]); if Dev.args.has("elite"): Elites.apply(e, str(Dev.args.elite) if Dev.args.elite != "1" else "")
		e.position = Vector3((i - (n - 1) * .5) * gap, 2.4 if e.flying else 0.0, 0); add_child(e); e.set_physics_process(false); e.active = true; _e.append(e)
		e.model.rotation.y = float(Dev.opt("turn", "0.6")); e.model.scale = Vector3.ONE * e.full_scale
		if Dev.args.has("act"): e.state = Dev.args.act; e.st = .3
	var dist := float(Dev.opt("dist", str(2.2 + n * gap * .42))); _cam.position = Vector3(0, float(Dev.opt("high", "2.4")), dist * -1.0); _cam.look_at(Vector3(0, float(Dev.opt("at", "1.5")), 0))
func _studio() -> void:
	_cam = Camera3D.new(); _cam.fov = 60; add_child(_cam); _cam.make_current()
	var we := WorldEnvironment.new(); var v := Environment.new(); v.background_mode = Environment.BG_COLOR; v.background_color = Color(.07, .05, .13); v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color(.3, .3, .6); v.ambient_light_energy = .6
	v.tonemap_mode = Environment.TONE_MAPPER_ACES; v.glow_enabled = true; v.glow_intensity = .7; v.glow_bloom = .05; v.glow_hdr_threshold = 1.0; we.environment = v; add_child(we)
	for a in [[Vector3(-.7, 2.6, 0), Color(.6, .8, 1), 1.6], [Vector3(-.3, -.5, 0), Color(.8, .4, 1), .25]]:
		var l := DirectionalLight3D.new(); l.rotation = a[0]; l.light_color = a[1]; l.light_energy = a[2]; add_child(l)
	var f := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(80, 80); f.mesh = p; var m := StandardMaterial3D.new(); m.albedo_color = Color(.05, .04, .1); m.roughness = .9; m.metallic_specular = .1; f.material_override = m; add_child(f)
func _physics_process(delta: float) -> void:
	for e in _e:
		if not is_instance_valid(e): continue
		e.age += delta; e.tick += 1
		if Dev.args.has("heat"): e.heat(float(Dev.args.heat))
		e._pose(delta)
const ACTS := {"husk": ["crouch", 0], "lancer": ["aim", 2], "knight": ["draw", 0], "gunner": ["plant", 2], "grenadier": ["draw", 2], "flamer": ["light", 1], "harpooner": ["cock", 0], "bulwark": ["raise", 0], "bumper": ["draw", 0], "cyclops": ["raise", 1], "juggernaut": ["crouch", 1], "hound": ["crouch", 0], "charger": ["paw", 1], "bomber": ["arm", 1], "skitter": ["aim", 2], "splitter": ["squat", 1], "razor": ["mark", 0], "maw": ["gape", 1], "gargoyle": ["back", 0], "seraph": ["aim", 2], "weaver": ["bless", 3], "eel": ["breath", 2], "herald": ["raise", 3], "obelisk": ["open", 2], "glitcher": ["ready", 0], "echo": ["shoot", 2], "titan": ["rain", 2]}
## One picture with everybody: left calm, right winding up. --only= --cols=
func _sheet() -> void:
	var out: String = Dev.opt("out", "user://shots"); DirAccess.make_dir_recursive_absolute(out); var ids := str(Dev.opt("only", ",".join(EnemyDB.LIST.keys()))).split(","); var cols := int(Dev.opt("cols", "4")); var z := Vector2i(480, 400)
	var all := Image.create(z.x * cols, z.y * ceili(ids.size() * 2.0 / cols), false, Image.FORMAT_RGB8); var n := 0
	for id in ids:
		for act in 2:
			var e: Foe = EnemyDB.make(id); if Dev.args.has("elite"): Elites.apply(e, Dev.args.elite)
			e.position = Vector3(0, 2.6 if e.flying else 0.0, 0); add_child(e); e.set_physics_process(false); e.active = true; _e = [e]; var big := e.radius * .8 + e.height * .6
			var m := e.center(); _cam.position = m + Vector3(.45, .22, -1.0).normalized() * (1.4 + big * 2.6); _cam.look_at(m + Vector3.UP * .05 * e.height)
			for q in ["_aimed", "_aim_at", "_at", "_to"]: if e.get(q) is Vector3: e.set(q, m + Vector3(0, 0, -20))
			await get_tree().create_timer(.05).timeout; e.model.scale = Vector3.ONE * e.full_scale
			if act: var ac: Array = ACTS.get(id, ["move", 1]); e.wind(ac[0], ac[1], 9.0); e.st = e.due * .6; e.heat(.5)
			await get_tree().create_timer(.5).timeout
			FX.clear(); await get_tree().process_frame; await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var c := Vector2i(mini(im.get_width(), int(im.get_height() * 1.2)), im.get_height()); im = im.get_region(Rect2i((im.get_size() - c) / 2, c)); im.resize(z.x, z.y); all.blit_rect(im, Rect2i(Vector2i.ZERO, z), Vector2i((n % cols) * z.x, n / cols * z.y)); n += 1
			_e = []; e.queue_free()
	all.save_png(out + "/sheet.png"); print("SHEET done"); OS.kill(OS.get_process_id())

## Raw pictures of everybody on nothing, for the tutorial: tools/icons.py cuts them out
func _portraits() -> void:
	var v := SubViewport.new(); v.own_world_3d = true; v.transparent_bg = true; v.size = Vector2i(900, 900); v.msaa_3d = Viewport.MSAA_8X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var cam := Camera3D.new(); cam.fov = 32; v.add_child(cam)
	for a in [[Vector3(-.7, 2.6, 0), Color(.9, .95, 1), 1.7], [Vector3(-.3, -.5, 0), Color(.8, .5, 1), .4]]: var l := DirectionalLight3D.new(); l.rotation = a[0]; l.light_color = a[1]; l.light_energy = a[2]; v.add_child(l)
	for id in str(Dev.opt("only", ",".join(EnemyDB.LIST.keys()))).split(","):
		var e: Foe = EnemyDB.make(id); v.add_child(e); e.set_physics_process(false); e.active = true; _e = [e]; await get_tree().create_timer(.5).timeout; e.model.scale = Vector3.ONE * e.full_scale; await get_tree().create_timer(.3).timeout
		var m := e.center(); var big := maxf(e.radius * 2.0, e.height * 1.6) * (3.6 if id == "eel" else 2.2 if id in ["titan", "maw"] else 1.25); cam.look_at_from_position(m + Vector3(.5, .2, -1.0).normalized() * big * 4.6, m)
		if id == "eel": var f: Vector3 = e._vel.normalized(); var mid := m - f * 5.5; cam.look_at_from_position(mid + (f * .8 + f.cross(Vector3.UP) * .75 + Vector3.UP * .3).normalized() * 29.0, mid)      # it looks where it flies
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; v.get_texture().get_image().save_png(str(Dev.opt("out", "user://")).path_join(id + ".png")); _e = []; e.queue_free(); await get_tree().process_frame
	print("PORTRAITS DONE"); get_tree().quit()
