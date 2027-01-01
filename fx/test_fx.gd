extends Node3D
## Contact sheets of every effect: tools/play.sh 60 480x270 --scene=res://fx/test_fx.gd --only=explosion,death --out=dir [--bright] [--stress] [--q=0..3] [--flash=0..1]
## Each effect is one row, at four moments. Time is stepped by hand, so the pictures are the same on a slow PC.
var cam := Camera3D.new(); var env := Environment.new(); var floor_mat := StandardMaterial3D.new(); var out := ""; var dummies: Array = []
class Dummy extends Node3D:
	var color := Color(1, .2, .5); var radius := .9; var is_boss := false; var elite := ""
	func center() -> Vector3: return global_position + Vector3.UP
func _ready() -> void:
	if Dev.opt("q") != null: Save.set_setting("quality", int(Dev.opt("q")))
	if Dev.opt("flash") != null: Save.set_setting("flash", float(Dev.opt("flash")))
	out = Dev.opt("out", "user://fx"); DirAccess.make_dir_recursive_absolute(out); var bright: bool = Dev.opt("bright") != null
	var w := WorldEnvironment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(.55, .62, .75) if bright else Color(.012, .008, .03); env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.glow_enabled = true; env.glow_intensity = .5; env.glow_bloom = .03; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(.5, .5, .7); env.ambient_light_energy = 1.0 if bright else 1.6; w.environment = env; add_child(w)
	var b := StaticBody3D.new(); b.collision_layer = 1; var s := CollisionShape3D.new(); s.shape = BoxShape3D.new(); s.shape.size = Vector3(80, 1, 80); b.add_child(s); b.position.y = -.5; add_child(b)
	var m := MeshInstance3D.new(); m.mesh = BoxMesh.new(); m.mesh.size = s.shape.size; floor_mat.albedo_color = Color(.6, .6, .65) if bright else Color(.14, .14, .2); floor_mat.roughness = .5; m.material_override = floor_mat; b.add_child(m)
	for i in 5: var p := MeshInstance3D.new(); p.mesh = BoxMesh.new(); p.mesh.size = Vector3(1.5, 6, 1.5); p.position = Vector3(-12 + i * 6, 3, -12); p.material_override = floor_mat; add_child(p)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-1, .6, 0); l.light_energy = 1.2 if bright else .8; add_child(l)
	cam.fov = 75; cam.position = Vector3(0, 2.6, 9); add_child(cam); cam.look_at(Vector3(0, 1.4, 0)); cam.make_current()
	for i in 20: await get_tree().process_frame
	if Dev.opt("stress") != null: await _stress()
	else: await _sheets()
	print("FXTEST done"); OS.kill(OS.get_process_id())
func _cases() -> Dictionary:
	var o := Vector3(0, 1.3, 0); var cy := Color(0, .9, 1); var mg := Color(1, .1, .6); var H := func(el: String, crit: bool, weak := false) -> Hit: var h := Hit.make(50, "t", o, Vector3(0, 0, -1)); h.element = el; h.crit = crit; h.weak = weak; h.knock = 8; return h
	return {
		"explosion": [func(): FX.explosion(o, Color(1, .35, .05), 3.0), [.03, .1, .25, .5]],
		"explosion2": [func(): FX.explosion(o, mg, 5.0), [.05, .2, .4, .8]],
		"impact": [func(): _close(); FX.impact(Vector3(-1, 0, 0), Vector3.UP, cy); FX.impact(Vector3(1, 0, 0), Vector3.UP), [.03, .08, .2, .5]],
		"hits": [func(): _close(); var i := 0; for e in ["", "fire", "ice", "shock", "void"]: FX.hit_spark(Vector3(-2.4 + i * 1.2, 1, 0), Vector3(0, .3, 1).normalized(), H.call(e, false)); i += 1, [.03, .08, .16, .3]],
		"crits": [func(): _close(); var i := 0; for e in ["", "fire", "ice", "shock", "void"]: FX.hit_spark(Vector3(-2.4 + i * 1.2, 1, 0), Vector3(0, .3, 1).normalized(), H.call(e, true, i == 0)); i += 1, [.03, .08, .16, .3]],
		"muzzle": [func(): var p := cam.global_position - cam.global_basis.z * .9 + cam.global_basis.x * .28 - cam.global_basis.y * .2; FX.muzzle(p, cy, -cam.global_basis.z), [.017, .034, .05, .084]],
		"beam": [func(): FX.beam(Vector3(-6, .6, 2), Vector3(5, 3, -6), mg, .1, .4); FX.beam(Vector3(-5, 3.5, 0), Vector3(5, .5, 0), cy, .3, .4), [.03, .1, .2, .33]],
		"lightning": [func(): FX.lightning(Vector3(-6, .6, 2), Vector3(5, 3, -6), Color(.4, .6, 1), .4); FX.lightning(Vector3(-3, 3.5, 0), Vector3(4, .5, 1), Color(.8, .4, 1), .4, .05), [.03, .1, .2, .33]],
		"ring": [func(): FX.ring(Vector3(0, 0, 0), cy, 6.0), [.05, .15, .28, .42]],
		"sphere": [func(): FX.sphere(o, cy, 3.0, .5), [.05, .15, .3, .42]],
		"circle": [func(): FX.telegraph_circle(Vector3(0, 0, 0), 4.0, 1.5), [.1, .6, 1.1, 1.4]],
		"line": [func(): FX.telegraph_line(Vector3(-6, 0, -4), Vector3(6, 0, 3), 2.5, 1.5); FX.telegraph_line(Vector3(-6, 4, -4), Vector3(6, 3, -3), .5, 1.5), [.1, .6, 1.1, 1.4]],
		"spawn": [func(): FX.spawn_in(Vector3(-2, 0, 0), mg, .9); FX.spawn_in(Vector3(3, 0, -2), cy, 1.8), [.08, .25, .5, .65]],
		"death": [func(): var d := Dummy.new(); add_child(d); var h: Hit = H.call("", false); h.dir = Vector3(1, .1, -.2).normalized(); FX.enemy_death(d, h); d.free(), [.03, .12, .35, .8]],
		"deathbig": [func(): var d := Dummy.new(); d.radius = 2.0; d.color = Color(.5, 1, .1); add_child(d); FX.enemy_death(d, H.call("", false)); d.free(), [.05, .2, .45, .9]],
		"hole": [func(): FX.black_hole(o + Vector3.UP, 3.5, 2.5), [.1, .4, 1.2, 2.3]],
		"numbers": [func(): FX.damage_number(Vector3(-3, 1, 0), 12, false); FX.damage_number(Vector3(-1, 1, 0), 3456, true); FX.damage_number(Vector3(1.4, 1, 0), 987, false, "fire"); FX.damage_number(Vector3(3, 1, 0), 65012, true, "void"); FX.damage_number(Vector3(0, 3, 0), 20, false, "ice"); FX.damage_number(Vector3(0, 3, 0), 30, false, "ice"); FX.damage_number(Vector3(2, 3, 0), 1784, false, "shock"), [.02, .08, .25, .6]],
		"slam": [func(): FX.slam(Vector3.ZERO, 1.5), [.05, .15, .3, .6]],
		"parry": [func(): Events.player_parried.emit(cam.global_position, 3), [.03, .08, .16, .3]],
		"dash": [func(): Events.player_dashed.emit(cam.global_position, -cam.global_basis.z), [.03, .08, .16, .3]],
		"speed": [func(): _crowd(); FX._speed = 1.0, [.02, .05, .08, .1]],
		"focus": [func(): _crowd(); FX._on_focus(true); FX.explosion(o, Color(1, .35, .05), 2.0), [.1, .3, .45, .8]],
		"overdrive": [func(): _crowd(); Style.active = true; RenderingServer.global_shader_parameter_set("overdrive", 1.0); FX._on_overdrive(), [.05, .2, .4, 1.2]],
		"hurt": [func(): _crowd(); FX._on_hurt(25, cam.global_position + cam.global_basis.x * 5.0), [.03, .1, .2, .4]],
		"glitch": [func(): _crowd(); FX.glitch(1.0, .6), [.05, .15, .3, .5]],
		"puffs": [func(): for i in 14: FX.trail_puff(Vector3(-4 + i * .6, 1 + sin(i * .6), 0), mg if i % 2 else cy, .7), [.03, .12, .25, .4]],
		"materials": [func(): _crowd(), [.05, .2, .35, .5]],
		"flashhit": [func(): _crowd(); for m in dummies: m.set_instance_shader_parameter("flash", 1.0), [.05]],
		"dissolve": [func(): _crowd(); for m in dummies: m.set_instance_shader_parameter("dissolve", .5), [.05]],
		"thirty": [func(): for i in 30: FX.explosion(Vector3(randf_range(-9, 9), randf_range(.5, 5), randf_range(-12, 2)), Color.from_hsv(randf(), .9, 1), randf_range(2, 4)), [.05, .15, .35, .7]],
		"boss": [func(): var d := Dummy.new(); d.radius = 3.0; d.position = Vector3(0, 2, -14); d.color = Color(1, .3, .05); add_child(d); FX._on_boss_killed(d); d.free(), [.3, 1.0, 1.65, 2.2]],
	}
func _close() -> void: cam.position = Vector3(0, 1.8, 3.6); cam.look_at(Vector3(0, .7, 0))
func _crowd() -> void:
	var i := 0
	for s in ["", "metal", "ghost", "crystal", "flesh"]:
		var m := MeshInstance3D.new(); m.mesh = [CapsuleMesh.new(), BoxMesh.new(), SphereMesh.new(), PrismMesh.new(), TorusMesh.new()][i]; m.scale = Vector3.ONE * 1.7; m.rotation = Vector3(.3, .6, 0); m.position = Vector3(-5 + i * 2.5, 1.7, 0); m.material_override = FX.enemy_material([Color(1, .2, .5), Color(0, .9, 1), Color(.6, .3, 1), Color(.3, 1, .3), Color(1, .25, .05)][i], s); add_child(m); dummies.append(m); i += 1
func _sheets() -> void:
	var cs := _cases(); var only: PackedStringArray = str(Dev.opt("only", ",".join(cs.keys()))).split(","); var rows: Array = []; FX.set_process(false); seed(5)
	for k in only:
		cam.position = Vector3(0, 2.6, 9); cam.look_at(Vector3(0, 1.4, 0)); FX.clear(); FX._process(.016); cs[k][0].call(); var t := 0.0; var row: Array = []
		for at in cs[k][1]:
			while t < at - .001:
				var s: float = minf(1.0 / 60.0, at - t); t += s; FX._process(s)
			cam.h_offset = 0; cam.v_offset = 0; await get_tree().process_frame; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; row.append(get_viewport().get_texture().get_image())
		rows.append(row); Style.active = false; FX._od = 0.0; FX._focus = 0.0; FX._speed = 0.0; RenderingServer.global_shader_parameter_set("overdrive", 0.0)
		for m in dummies: m.queue_free()
		dummies.clear()
	var per := 5
	for start in range(0, rows.size(), per):
		var part := rows.slice(start, start + per); var a: Image = part[0][0]; var w := a.get_width(); var h := a.get_height(); var sheet := Image.create(w * 4, h * part.size(), false, Image.FORMAT_RGB8)
		for r in part.size():
			for c in part[r].size(): var im: Image = part[r][c]; im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(0, 0, w, h), Vector2i(c * w, r * h))
		sheet.save_png(out.path_join("sheet_%02d.png" % (start / per)))
func _stress() -> void:
	# 300 calls per second in the mix of a real fight, and the cost of the calls and of the frame
	var t := 0.0; var calls := 0; var us := 0; var worst := 0; var frames := 0; var fu := 0; var long := 0.0; var base := 0.0
	for i in 60: await get_tree().process_frame; base += get_process_delta_time()
	while t < 8.0:
		await get_tree().process_frame; var d := get_process_delta_time(); t += d; frames += 1; long = maxf(long, d); var n := int(t * 300.0) - calls; var a := Time.get_ticks_usec()
		for i in n:
			var p := Vector3(randf_range(-15, 15), randf_range(.5, 5), randf_range(-25, 2)); var c := Color.from_hsv(randf(), .9, 1)
			match (calls + i) % 20:
				0: FX.explosion(p, c, 3.0)
				1, 2: FX.shatter(p, c, .9, Vector3.RIGHT * 9)
				3, 4, 5: FX.lightning(p, p + Vector3(4, 1, 2), c)
				6, 7, 8: FX.muzzle(p, c, Vector3.FORWARD)
				9, 10, 11, 12: FX.hit_spark(p, Vector3.UP, Hit.make(5, "", p))
				13, 14, 15, 16: FX.damage_number(p, randf() * 100, i % 5 == 0)
				17: FX.beam(p, p + Vector3(9, 2, 3), c)
				_: FX.impact(Vector3(p.x, 0, p.z), Vector3.UP, c)
		calls += n; var u := Time.get_ticks_usec() - a; us += u; worst = maxi(worst, u); a = Time.get_ticks_usec(); FX._process(0.0); fu += Time.get_ticks_usec() - a
	print("FXSTRESS calls=%d per_call=%.1fus worst_frame_calls=%.2fms fx_process=%.2fms frame=%.1fms idle_frame=%.1fms longest=%.0fms draws=%d" % [calls, float(us) / calls, worst / 1000.0, fu / 1000.0 / frames, t * 1000 / frames, base * 1000 / 60.0, long * 1000, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
