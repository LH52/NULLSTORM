extends Node3D
## Pictures of the left hand with a pair of guns (or --weapon=rail): rest, fire, grapple, punch, back at rest. --out=dir, needs play.sh
func _ready() -> void:
	var t = load("res://weapons/test_weapons.gd").new(); Game.new_run({}); Game.arena = Arena.new(); Game.arena._rng = Game.rng; add_child(Game.arena); Game.state = Game.State.PLAY; t._room(); t.free()
	var p := Player.new(); Game.player = p; add_child(p); p.teleport(Transform3D(Basis(), Vector3(0, .1, 20))); p.god = true; var w := p.give_weapon(Dev.opt("weapon", "pulse")); if Dev.opt("evolved"): w.evolve(); w.evolved = true
	p.yaw = .0; p.pitch = .08
	await _t(1.2); await _snap("1rest"); Input.action_press("fire"); await _t(.4); await _snap("2fire")
	p.yaw = float(Dev.opt("yaw", "-0.42")); p.pitch = .12; await _t(.1); Input.action_press("grapple"); await _t(.25); print("grappling=", p.grappling); await _snap("3grapple"); await _t(.25); await _snap("4grapple"); Input.action_release("grapple"); await _t(.07); await _snap("5release"); await _t(.9); await _snap("6rest")
	Input.action_press("melee"); await _t(.09); await _snap("7punch"); Input.action_release("melee"); await _t(.14); await _snap("8back"); await _t(.6); await _snap("9rest"); Input.action_release("fire"); await _t(.3); Input.action_press("alt"); await _t(.45); await _snap("alt1"); await _t(.4); await _snap("alt2"); Input.action_release("alt"); print("TEST DONE grip=%.1f" % p.view.grip); get_tree().quit()
func _t(s: float) -> void: await get_tree().create_timer(s, false).timeout
func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw; var d: String = Dev.opt("out", "user://shots"); get_viewport().get_texture().get_image().save_png(d.path_join(n + ".png"))
