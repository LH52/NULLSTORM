extends Node3D
## Test room. --mode=look (pictures of every viewmodel) | dps (table, headless) | crash (everything at once); --only=rail,arc --evolved --lvl=1 --out=dir
class Dummy extends Enemy:
	var taken := 0.0
	var immortal := true
	func _init() -> void: max_hp = 40.0; radius = .9; height = 1.0; touch_damage = 0.0; spawn_time = .05; color = Color(1, .15, .5)
	func build() -> void:
		var m := MeshInstance3D.new(); m.mesh = PrismMesh.new(); m.mesh.size = Vector3(1.4, 2.0, 1.0); m.position.y = 1.0; m.material_override = FX.enemy_material(color); model.add_child(m)
	func _ready() -> void:
		super(); if immortal: hp = 1e9
	func ai(d: float) -> void: steer(Vector3.ZERO, d)
	func take_hit(h: Hit) -> float:
		var d := super(h); taken += d; if immortal: hp = 1e9; push = Vector3.ZERO
		return d
var p: Player
var kills := 0
var clock := 0.0
func _ready() -> void:
	Game.new_run({}); Game.arena = Arena.new(); Game.arena._rng = Game.rng; add_child(Game.arena); Game.state = Game.State.PLAY
	if Dev.opt("arena"): Game.arena.build(int(Dev.opt("arena")), "fight", Game.rng)
	else: _room()
	p = Player.new(); Game.player = p; add_child(p); p.teleport(Transform3D(Basis(), Vector3(0, .1, 20))); p.god = true
	Events.enemy_killed.connect(func(_e, _h): kills += 1)
	await get_tree().create_timer(.3).timeout
	var ids: Array = Array(str(Dev.opt("only", ",".join(WeaponDB.LIST.keys()))).split(","))
	ids = ids.filter(func(i): return ResourceLoader.exists(WeaponDB.LIST[i].path))
	match Dev.opt("mode", "look"):
		"look": await _look(ids)
		"dps": await _dps(ids)
		"crash": await _crash(ids)
	print("TEST DONE"); get_tree().quit()
func _room() -> void:
	var b := StaticBody3D.new(); b.collision_layer = 1; Game.arena.add_child(b)
	var mt := ShaderMaterial.new(); mt.shader = Shader.new(); mt.shader.code = "shader_type spatial; render_mode unshaded; varying vec3 w; void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; } void fragment(){ vec3 g=abs(fract(w/4.0)-.5); float l=max(smoothstep(.485,.5,g.x),smoothstep(.485,.5,g.z)); ALBEDO=mix(vec3(.012,.006,.03),vec3(.1,.5,.9),l*.5*exp(-length(w-CAMERA_POSITION_WORLD)*.02)); }"
	for w in [[Vector3(160, 2, 160), Vector3(0, -1, 0)], [Vector3(160, 30, 2), Vector3(0, 15, -45)], [Vector3(160, 30, 2), Vector3(0, 15, 60)], [Vector3(6, 9, 6), Vector3(-16, 4.5, -8)], [Vector3(6, 14, 6), Vector3(17, 7, -14)]]:
		var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = w[0]; c.shape = s; c.position = w[1]; b.add_child(c); var m := MeshInstance3D.new(); m.mesh = BoxMesh.new(); m.mesh.size = w[0]; m.position = w[1]; m.material_override = mt; b.add_child(m)
	var e := WorldEnvironment.new(); var v := Environment.new(); e.environment = v; v.background_mode = Environment.BG_SKY; v.sky = Sky.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(.02, .0, .08); sm.sky_horizon_color = Color(.35, .03, .4); sm.ground_bottom_color = Color(.01, 0, .03); sm.ground_horizon_color = Color(.3, .03, .4); v.sky.sky_material = sm
	v.glow_enabled = true; v.glow_intensity = .7; v.glow_bloom = .05; v.tonemap_mode = Environment.TONE_MAPPER_ACES; Game.arena.add_child(e)
	RenderingServer.global_shader_parameter_set("accent_a", Color(0, .9, 1)); RenderingServer.global_shader_parameter_set("accent_b", Color(1, 0, .6))
func dummy(pos: Vector3, immortal := true) -> Dummy:
	var d := Dummy.new(); d.immortal = immortal; d.position = pos; Game.arena.add_child(d); d.reset_physics_interpolation(); return d
func clear() -> void:
	for a in ["fire", "alt"]: Input.action_release(a)
	for e in Game.enemies.duplicate(): if is_instance_valid(e): e.queue_free()
	for w in p.weapons: w.queue_free()
	p.weapons.clear(); p.slot = 0; Shots.clear(); await wait(.1); p.teleport(Transform3D(Basis(), Vector3(0, .1, 20))); p.hp = 100.0
func wait(s: float) -> void:
	var e := clock + s
	while clock < e: await get_tree().physics_frame
func _physics_process(d: float) -> void: clock += d
func press(a: String, on: bool) -> void:
	if on: Input.action_press(a)
	else: Input.action_release(a)
func give(id: String) -> Weapon:
	var w := p.give_weapon(id); w.level = int(Dev.opt("lvl", "1"))
	if Dev.opt("evolved"): w.evolve()
	return w
func snap(name_: String) -> void:
	await RenderingServer.frame_post_draw
	var d: String = Dev.opt("out", "user://shots"); DirAccess.make_dir_recursive_absolute(d); get_viewport().get_texture().get_image().save_png(d.path_join(name_ + ".png"))
func aim_at(v: Vector3) -> void:
	var d := v - (p.global_position + Game.up * 1.65); p.yaw = atan2(-d.x, -d.z); p.pitch = atan2(d.y, Vector2(d.x, d.z).length())

## pictures: idle, firing (--at=seconds after the press), alt (--alt_at)
func _look(ids: Array) -> void:
	for id in ids:
		for i in 7: dummy(Vector3(-9 + i * 3, 0, 4 - absf(i - 3.0) * 1.5), true)
		var w := give(id); p.yaw = .0; p.pitch = -.03
		await wait(1.0); await snap(id + "_0idle")
		if Dev.opt("idle"): await clear(); continue
		var n := 1
		for s in str(Dev.opt("at", ".06,.5,1.5")).split(","):
			press("fire", true); await wait(float(s)); await snap(id + "_%dfire" % n); n += 1
		press("fire", false); await wait(.9); w.alt_cool = 0.0; press("alt", true); var last := 0.0
		for s in str(Dev.opt("alt_at", ".1,.5,.9")).split(","): await wait(float(s) - last); last = float(s); await snap(id + "_%dalt" % n); n += 1
		press("alt", false); await wait(.35); await snap(id + "_%dend" % n)
		await wait(.5); await clear()

func _dps(ids: Array) -> void:
	print("DPS   %-12s %8s %8s %8s %8s" % ["weapon", "single", "+alt", "group/t", "kills20s"])
	for id in ids:
		var out := []; var dist := 4.0 if id == "blade" else 9.0 if id == "shatter" else 13.0
		for mode in 4:
			kills = 0; var w := give(id); var list := []
			if mode < 2: list.append(dummy(Vector3(0, 0, 20 - dist)))
			else: for i in 8: list.append(dummy(Vector3(-6 + (i % 4) * 4, 0, 20 - dist - 3 - (i / 4) * 4), mode == 2))
			p.pitch = -.05; await wait(.4); var t0 := clock; var total := 20.0; var hold: bool = true
			while clock < t0 + total:
				p.velocity = Vector3.ZERO; p.global_position = Vector3(0, .05, 20); p.hp = 100.0
				var goal = null
				for e in list: if is_instance_valid(e) and not e.dead: goal = e; break
				if goal: aim_at(goal.center())
				if mode == 3:
					for i in list.size(): if not is_instance_valid(list[i]) or list[i].dead: list[i] = dummy(Vector3(randf_range(-10, 10), 0, randf_range(-8, 20 - dist)), false)
				# charge weapons need to let go
				if id == "rail": hold = not (w.charge >= 1.0)
				elif id == "swarm": hold = w.charge < .98
				elif id == "sun" and mode == 1: hold = w.heat < .9
				else: hold = true
				press("fire", hold)
				if mode == 1 or mode == 3: _use_alt(id, w)
				await get_tree().physics_frame
			var sum := 0.0
			for e in list: if is_instance_valid(e): sum += e.taken
			out.append(float(kills) if mode == 3 else sum / total / (1.0 if mode < 2 else 8.0)); press("fire", false); press("alt", false); await wait(.1); await clear()
		print("DPS   %-12s %8.0f %8.0f %8.0f %8.0f" % [id, out[0], out[1], out[2], out[3]])
var _ah := 0.0
func _use_alt(id: String, w: Weapon) -> void:
	_ah -= get_physics_process_delta_time()
	if w.alt_cool <= 0.0 and _ah <= 0.0: press("alt", true); _ah = {"saw": 2.0, "blade": 1.0, "swarm": 1.2}.get(id, .1) + .3
	elif _ah <= .3: press("alt", false)

func _crash(ids: Array) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for id in ids:
		for ev in 2:
			var w := give(id)
			if ev: w.evolve()
			for k in ["pierce", "bounce", "shot_count"]: p.stats.add(k, 2.0)
			var t0 := clock
			while clock < t0 + 8.0:
				while Game.enemies.size() < 14: dummy(Vector3(rng.randf_range(-14, 14), 0, rng.randf_range(-10, 15)), false)
				if rng.randf() < .1: press("fire", rng.randf() < .7)
				if rng.randf() < .06: press("alt", rng.randf() < .5); w.alt_cool = 0.0
				if rng.randf() < .01: Game.up = -Game.up; p.up_direction = Game.up
				if rng.randf() < .01: Game.slow("t", .2, .1)
				if rng.randf() < .01 and Game.enemies: Game.enemies.pick_random().die()
				if rng.randf() < .01: p.give_weapon("pulse"); p.select(1); await wait(.1); p.select(0)
				p.yaw += rng.randf_range(-.1, .1); p.pitch = sin(clock) * .6; p.global_position = p.global_position.clamp(Vector3(-20, 0, -20), Vector3(20, 20, 25))
				await get_tree().physics_frame
			Game.up = Vector3.UP; print("CRASH ok ", id, " evolved" if ev else "", " nodes ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " shots ", Shots.list.size())
			for k in ["pierce", "bounce", "shot_count"]: p.stats.add(k, -2.0)
			await clear()
