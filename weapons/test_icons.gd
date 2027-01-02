extends Node3D
## Takes the raw pictures of all weapons for the menus. --out=dir; tools/icons.sh then cuts them out and adds the glow
const VIEW := {"pulse": Vector3(1, .5, .2), "blade": Vector3(1, .25, .1), "singularity": Vector3(1, .3, -.75), "chaos": Vector3(1, .3, .62), "swarm": Vector3(1, .3, -.6), "sun": Vector3(1, .3, -.5), "arc": Vector3(1, .3, -.5), "saw": Vector3(.8, .8, .1)}
func _ready() -> void:
	WpnMat.flat = true; Game.new_run({}); Game.arena = Arena.new(); Game.arena._rng = Game.rng; add_child(Game.arena); Game.arena.set_process(false); Game.state = Game.State.PLAY
	var p := Player.new(); Game.player = p; add_child(p); p.god = true; p.set_physics_process(false); await get_tree().process_frame
	var v := SubViewport.new(); v.own_world_3d = true; v.transparent_bg = true; v.size = Vector2i(1600, 1600); v.msaa_3d = Viewport.MSAA_8X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 1.3; cam.near = .01; v.add_child(cam)
	for k in [[Vector3(-40, 120, 0), 1.6, Color(1, .96, .9)], [Vector3(20, 200, 0), .8, Color(.5, .7, 1)], [Vector3(-20, 20, 0), .6, Color(1, .6, .9)]]: var l := DirectionalLight3D.new(); l.rotation_degrees = k[0]; l.light_energy = k[1]; l.light_color = k[2]; v.add_child(l)
	for id in str(Dev.opt("only", ",".join(WeaponDB.LIST.keys()))).split(","):
		var w := p.give_weapon(id); await get_tree().create_timer(.8).timeout
		w.set_process(false); var r := w.rig; r.get_parent().remove_child(r); v.add_child(r); r.transform = Transform3D.IDENTITY
		if id == "blade": w.sword.transform = Transform3D(Basis(Vector3.BACK, .5), Vector3.ZERO); w.swoosh.visible = false
		var mid := Vector3(0, 0, -.55 if id == "blade" else -.2); cam.size = 1.9 if id == "blade" else 1.3
		if id == "pulse": for c in r.get_children(): if c.position.x < -.1: c.position = Vector3(-.3, .06, -.3)
		if id == "chaos": for c in r.get_children(): if c is MeshInstance3D: c.position += Vector3(-.075, .08, -.13)
		if id == "singularity": w.core.scale = Vector3.ONE
		for m in w.mats: m.set_shader_parameter("heat", 0.0); m.set_shader_parameter("charge", .15); m.set_shader_parameter("assemble", 1.0); m.set_shader_parameter("flash", 0.0)
		var d: Vector3 = VIEW.get(id, Vector3(1, .32, .25)).normalized(); cam.look_at_from_position(mid + d * 4.0, mid); for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; v.get_texture().get_image().save_png(str(Dev.opt("out", "user://")).path_join(id + ".png")); r.queue_free(); w.queue_free(); p.weapons.clear(); p.slot = 0; await get_tree().process_frame
	print("ICONS DONE"); get_tree().quit()
