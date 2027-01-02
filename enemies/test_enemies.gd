extends Node3D
## Tests. --scene=res://enemies/test_enemies.gd with
##  (nothing)      gallery: --only=husk,lancer  --act=crouch (state)  --heat=1  --dist=6  --turn=0.6  --shots=... --quit=...
##  --sheet        one picture of each kind in --out (calm and attacking), one run
##  --battle       every kind fights in a real arena against the bot, prints what is stuck or idle: --each=6 (seconds per kind)
##  --load=45      45 enemies and --mites=400: prints the milliseconds per physics frame
##  --mites=400    swarm alone
var _e: Array = []
var _cam: Camera3D
func _ready() -> void:
	if Dev.args.has("battle") or Dev.args.has("load"): add_child(load("res://enemies/test_battle.gd").new()); return
	_studio()
	if Dev.args.has("sheet"): _sheet(); return
	var ids: PackedStringArray = str(Dev.opt("only", ",".join(EnemyDB.LIST.keys()))).split(","); var n := ids.size(); var gap := float(Dev.opt("gap", "4.5"))
	for i in n:
		var e: Enemy = EnemyDB.make(ids[i]); if Dev.args.has("elite"): Elites.apply(e, str(Dev.args.elite) if Dev.args.elite != "1" else "")
		e.position = Vector3((i - (n - 1) * .5) * gap, 2.4 if e.flying else 0.0, 0); add_child(e); e.set_physics_process(false); e.active = true; _e.append(e)
		e.model.rotation.y = float(Dev.opt("turn", "0.6")); e.model.scale = Vector3.ONE * e.full_scale
		if Dev.args.has("act"): e.state = Dev.args.act; e.st = .3
	var dist := float(Dev.opt("dist", str(2.2 + n * gap * .42))); _cam.position = Vector3(0, float(Dev.opt("high", "2.4")), dist * -1.0); _cam.look_at(Vector3(0, float(Dev.opt("at", "1.5")), 0))
func _studio() -> void:
	_cam = Camera3D.new(); _cam.fov = 60; add_child(_cam); _cam.make_current()
	var we := WorldEnvironment.new(); var v := Environment.new(); v.background_mode = Environment.BG_COLOR; v.background_color = Color(.02, .012, .05); v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color(.3, .3, .6); v.ambient_light_energy = .6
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
const ACTS := {"husk": "crouch", "lancer": "aim", "wisp": "open", "bomber": "arm", "bumper": "wind", "skitter": "aim", "bulwark": "wind", "seraph": "aim", "juggernaut": "crouch", "eel": "coil", "herald": "cast", "obelisk": "fire", "echo": "move", "glitcher": "slash", "titan": "stomp", "maw": "inhale", "razor": "cut", "weaver": "cast", "splitter": "move"}
func _sheet() -> void:
	var out: String = Dev.opt("out", "user://shots"); DirAccess.make_dir_recursive_absolute(out); var ids := str(Dev.opt("only", ",".join(EnemyDB.LIST.keys()))).split(",")
	for id in ids:
		for act in (1 if Dev.args.has("elite") else 2):
			var e: Foe = EnemyDB.make(id); if Dev.args.has("elite"): Elites.apply(e, Dev.args.elite)
			e.position = Vector3(0, 2.6 if e.flying else 0.0, 0); add_child(e); e.set_physics_process(false); e.active = true; _e = [e]; var big := e.radius * 1.0 + e.height * .35
			var m := e.center(); _cam.position = m + Vector3(.5, .32, -1.0).normalized() * (1.6 + big * 3.0); _cam.look_at(m + Vector3.DOWN * .1 * e.height); e.model.rotation.y = .25 if act == 0 else -.5
			if act: e.state = ACTS[id]; e.st = .05; e.heat(.8)
			await get_tree().create_timer(.9).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [out, id, act]); _e = []; e.queue_free()
	print("SHEET done"); OS.kill(OS.get_process_id())
