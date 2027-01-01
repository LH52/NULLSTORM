extends Node3D
## Test room of the world.  --scene=res://world/test_world.gd and then
##  --list=sector:layout:view[:event or kind],...   pictures; views: start high side top low sky back; saved to --out as 00_name.png
##  --wait=2.5   seconds before each picture (the arena flies together for 2)      --rank=0..5  style rank
##  --valid=20   no pictures: checks that many seeds of every layout (also headless)
var cam: Camera3D
var bad := 0
func _ready() -> void:
	cam = Camera3D.new(); cam.fov = 100; cam.far = 3000; cam.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; add_child(cam); cam.make_current(); Game.new_run({"seed": 5}); process_mode = PROCESS_MODE_PAUSABLE
	_go.call_deferred()
func _go() -> void:
	if Dev.args.has("compile"): await _compile()
	elif Dev.args.has("valid"): await _valid(int(Dev.args.valid))
	else: await _pictures()
	OS.kill(OS.get_process_id())
func _player() -> void:
	if is_instance_valid(Game.player): return
	Game.player = Player.new(); add_child(Game.player); Game.player.god = true; Game.player.visible = false; cam.make_current()
func _room(s: int, kind: String, layout: String, seed_: int) -> Arena:
	if is_instance_valid(Game.arena): Game.arena.queue_free(); await get_tree().process_frame
	Game.up = Vector3.UP; Game.run.sector = s; var r := RandomNumberGenerator.new(); r.seed = seed_; Game.arena = Arena.new(); add_child(Game.arena); Game.arena.build(s, kind, r, layout); Game.player.teleport(Game.arena.player_start); Game.state = Game.State.PLAY; return Game.arena
func _pictures() -> void:
	_player(); var out: String = Dev.opt("out", "user://shots"); DirAccess.make_dir_recursive_absolute(out); var n := 0; var seed_ := int(Dev.opt("seed", "7"))
	for item in str(Dev.opt("list", "0:crossroads:start")).split(","):
		var f := item.split(":"); var s := int(f[0]); var ev := f[3] if f.size() > 3 else ""; var off := ev.trim_prefix("-") if ev.begins_with("-") else ""; if off: ev = ""
		var kind := ev if ev in ["trial", "shop", "boss", "horde", "elite"] else "fight"; var a: Arena = await _room(s, kind, f[1], seed_); Style.value = Style.NEED[int(Dev.opt("rank", "1"))] + 30.0; Style._update()
		print("ROOM %d %s build %.0f ms, decks %d solids %d pads %d unfixed %d top %.0f" % [s, a.layout, a.build_ms, a.b.decks.size(), a.b.solids.size(), a.b.pads.size(), a.unfixed, a.b.top])
		for o in off.split("-", false): _off(a, o)
		_view(f[2]); await get_tree().create_timer(float(Dev.opt("wait", "2.6"))).timeout
		if ev == "portals": a.open_portals([{"title": "BREACH", "text": "Standard fight. Choose 1 of 3 upgrades.", "color": Color(0, 1, 1), "icon": "fight"}, {"title": "APEX", "text": "Elite enemies. Better upgrades.", "color": Color(1, 0.35, 0.1), "icon": "elite"}, {"title": "BLACK MARKET", "text": "No fight. Spend your credits.", "color": Color(0.3, 0.5, 1), "icon": "shop"}]); await get_tree().create_timer(2.0).timeout
		elif ev == "outro": a.outro(); await get_tree().create_timer(float(Dev.opt("evwait", "3.5"))).timeout
		elif ev != "" and kind == "fight": a.start_event(ev); await get_tree().create_timer(float(Dev.opt("evwait", "3.5"))).timeout
		_view(f[2]); var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true); var ms := 999.0
		for i in 14:
			await get_tree().process_frame
			if i > 3: ms = minf(ms, RenderingServer.viewport_get_measured_render_time_gpu(vp))
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(out.path_join("%02d_%d_%s_%s%s.png" % [n, s, a.layout, f[2], "_" + ev if ev else ""])); print(("  " + off + " gpu %.1f ms, draws %d, prims %d") % [ms, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)]); n += 1
func _off(a: Arena, o: String) -> void:       # switch something off to measure what it costs
	match o:
		"ssr": a.scenery.env.ssr_enabled = false
		"glow": a.scenery.env.glow_enabled = false
		"sky": a.scenery.env.background_mode = Environment.BG_COLOR
		"shadow": a.scenery.sun.shadow_enabled = false
		"far": for c in a.scenery.get_children(): if c is MeshInstance3D or c is MultiMeshInstance3D: c.visible = false
		"arena": for c in a.get_children(): if c is MultiMeshInstance3D: c.visible = false
		"fog": a.scenery.env.fog_enabled = false
		"refl": a.scenery.env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		"nosky": a.scenery.env.sky = null
		"freeze": a.set_process(false)
		"fx": FX._layer.visible = false
		"cam": cam.far = 400
		"rim": a.scenery.rim.visible = false
		"feat": a.features.visible = false
		"lamps": for l in a.scenery.lamps: l[0].visible = false
func _view(v: String) -> void:
	var a: Arena = Game.arena; var s := a.player_start.origin + Vector3(0, 1.65, 0)
	match v:
		"start": cam.look_at_from_position(s, Vector3(0, 3.5, 0) if s.length() > 3 else Vector3(0, 3, -20))
		"high": cam.look_at_from_position(Vector3(12, 40, 92), Vector3(0, 0, -4))
		"side": cam.look_at_from_position(Vector3(74, 20, 24), Vector3(0, 4, -4))
		"top": cam.look_at_from_position(Vector3(0, 105, 8), Vector3.ZERO)
		"low": cam.look_at_from_position(Vector3(-40, -14, 78), Vector3(0, 8, 0))
		"sky": cam.look_at_from_position(Vector3(0, 30, 30), Vector3(0, 52, -60))
		"back": cam.look_at_from_position(Vector3(0, 14, -40), Vector3(0, 12, 60))
		"mid": cam.look_at_from_position(Vector3(4, 7, 14), Vector3(-20, 6, -40))
		"up": cam.look_at_from_position(Vector3(10, a.ceiling_y - 2.0, 30), Vector3(0, a.ceiling_y - 4.0, -20), Vector3.DOWN)
func _fail(what: String) -> void: bad += 1; print("FAIL ", what)
func _valid(seeds: int) -> void:
	_player(); var worst := 0.0; var sum := 0.0; var n := 0; var sp_ms := 0.0
	for s in 5:
		for l: String in WorldLayouts.LIST[s] + ["boss", "shop"]:
			if Dev.args.has("only") and not l in str(Dev.args.only).split(","): continue
			var lo := 999; var hi := 0; var pads := 0; var area := 0.0; var t := 0.0
			for k in seeds:
				var a := await _room(s, l if l in ["boss", "shop"] else "fight", l, 100 + k * 17); var tag := "%d %s seed %d: " % [s, l, 100 + k * 17]; await get_tree().physics_frame; await get_tree().physics_frame
				n += 1; sum += a.build_ms; t += a.build_ms; worst = maxf(worst, a.build_ms); lo = mini(lo, a.b.decks.size()); hi = maxi(hi, a.b.solids.size()); pads += a.b.pads.size()
				for d in a.b.decks: area += d.area
				if a.unfixed > 0: _fail(tag + "%d platforms out of reach" % a.unfixed)
				var space := get_world_3d().direct_space_state; var st := a.player_start.origin
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(st + Vector3.UP, st - Vector3.UP * 2, 1)).is_empty(): _fail(tag + "no floor at the start")
				if _inside(space, st, 0.45): _fail(tag + "start inside a wall")
				Game.player.global_position = st; var t0 := Time.get_ticks_usec()
				var pts := []
				for w: String in ["ground", "edge", "air"]: for i in 12: pts.append([w, a.spawn_point(w)])
				pts.append(["boss", a.spawn_point("boss")]); sp_ms += (Time.get_ticks_usec() - t0) / 37000.0
				for e in pts:
					var p: Vector3 = e[1]
					if _inside(space, p, 0.8 if e[0] != "boss" else 2.0): _fail(tag + e[0] + " spawn in a wall %.1v" % p)
					if e[0] != "air" and space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p - Vector3.UP * 1.0, 1)).is_empty(): _fail(tag + e[0] + " spawn without floor %.1v" % p)
					if p.distance_to(st) < 11.9 and e[0] != "boss" and l != "shop": _fail(tag + e[0] + " spawn too close %.1f" % p.distance_to(st))
					if a.is_out(p): _fail(tag + "spawn is out")
				if l != "shop":
					var spots := a.portal_spots(3)
					for i in 3:
						if a.b.deck_at(spots[i]) == null: _fail(tag + "gate without floor")
						elif not a.b.free_at(spots[i], 2.0, 6.0): _fail(tag + "gate in a wall")
						for j in i: if spots[i].distance_to(spots[j]) < 7.0: _fail(tag + "gates overlap")
				for p in a.b.pads: if not a.b.free_at(p[0], 0.9, 2.5): _fail(tag + "blocked pad %.1v" % p[0])
				# upside down: the ceiling must carry you
				a.ceiling(true); Game.up = Vector3.DOWN; await get_tree().physics_frame; await get_tree().physics_frame
				for i in 6:
					var p := a.spawn_point("ground")
					if space.intersect_ray(PhysicsRayQueryParameters3D.create(p - Vector3.UP * 0.5, p + Vector3.UP * 1.5, 1)).is_empty(): _fail(tag + "no ceiling at %.1v" % p)
					if a.is_out(p): _fail(tag + "ceiling is out")
				Game.up = Vector3.UP
			print("OK %d %-11s decks>=%d solids<=%d pads %.1f area %d build %.0f ms" % [s, l, lo, hi, float(pads) / seeds, area / seeds, t / seeds])
	print("VALID rooms=%d bad=%d build avg %.0f ms worst %.0f ms, spawn_point %.2f ms" % [n, bad, sum / n, worst, sp_ms / n])
func _inside(space: PhysicsDirectSpaceState3D, p: Vector3, r: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var s := SphereShape3D.new(); s.radius = r; q.shape = s; q.transform.origin = p + Vector3(0, r + 0.15, 0); q.collision_mask = 1; return not space.intersect_shape(q, 1).is_empty()
func _compile() -> void:          # how long does the first picture with each shader take?
	cam.position = Vector3(0, 0, 3)
	for e: Array in [["glow"], ["glow"], ["std"], ["arena", 0], ["arena", 4, 2, "#define T1"], ["arena", 4, 2, "#define T2"], ["city"], ["mega", 0, 2, "#define LOOK 0"], ["mega", 1, 2, "#define LOOK 1"], ["traffic"], ["holo"], ["beam"], ["dust"], ["pad"], ["energy"], ["gate"], ["hole"], ["moon", 1], ["whale"], ["hive"], ["blob"]]:
		var t := Time.get_ticks_msec(); var m := MeshInstance3D.new(); m.mesh = WorldMeshes.get_mesh("box"); m.material_override = StandardMaterial3D.new() if e[0] == "std" else WorldScenery.material(e[0], e[1] if e.size() > 1 else 0, 2, e[3] if e.size() > 3 else ""); add_child(m); var t1 := Time.get_ticks_msec(); RenderingServer.force_draw(); RenderingServer.force_sync(); print("%s: make %d ms, first frame %d ms" % [e[0], t1 - t, Time.get_ticks_msec() - t1]); m.free()
	for s in 5:
		var t := Time.get_ticks_msec(); var env := Environment.new(); env.background_mode = Environment.BG_SKY; env.sky = Sky.new(); env.sky.sky_material = WorldScenery.material("sky", s); cam.environment = env; RenderingServer.force_draw(); RenderingServer.force_draw(); print("sky %d: %d ms" % [s, Time.get_ticks_msec() - t])
