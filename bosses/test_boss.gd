extends Node3D
## Test room. --scene=res://bosses/test_boss.gd --boss=0..4 --phase=0..2 --atk=name --cam=player|side|far|top|orbit --die=seconds --next=seconds --dps=x --gameworld (real Arena look kept)
var b: Boss
var cam: Camera3D
var t := 0.0
var shape := ""
func _ready() -> void:
	var i := int(Dev.opt("boss", "0")); Game.new_run({"seed": int(Dev.opt("seed", "7"))}); Game.run.sector = i; Game.run.room = 3; Game.run["loop"] = int(Dev.opt("loop", "0"))
	Game.arena = Arena.new(); add_child(Game.arena); Game.arena.build(i, "boss", Game.rng); Game.arena.set_boss_mode(true)
	var we: Array = Game.arena.find_children("*", "WorldEnvironment", true, false)
	if we and not we[0].environment.glow_enabled:
		var e: Environment = we[0].environment; e.glow_enabled = true; e.glow_intensity = 0.7; e.glow_bloom = 0.08; e.glow_hdr_threshold = 1.0; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.35, .3, .6); e.ambient_light_energy = 0.7; e.background_color = Color(.008, .004, .03)
		var s := ShaderMaterial.new(); s.shader = Shader.new(); s.shader.code = "shader_type spatial; varying vec3 w; void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; } void fragment(){ vec2 g = abs(fract(w.xz / 8.0) - .5); float l = smoothstep(.49, .497, max(g.x, g.y)); ALBEDO = vec3(.03, .03, .07); METALLIC = .5; ROUGHNESS = .4; EMISSION = vec3(.2, .1, .6) * l; }"
		var sky := Sky.new(); var sm := ShaderMaterial.new(); sm.shader = Shader.new(); sm.shader.code = "shader_type sky; void sky(){ vec3 d = EYEDIR; float n = fract(sin(dot(floor(d * 90.0), vec3(12.9, 78.2, 37.7))) * 43758.5); COLOR = mix(vec3(.05, .01, .09), vec3(.0, .01, .03), smoothstep(-.1, .6, d.y)) + step(.997, n) * .8; }"; sky.sky_material = sm; e.sky = sky; e.background_mode = Environment.BG_SKY
		for m in Game.arena.find_children("*", "MeshInstance3D", true, false): m.material_override = s
	Game.player = Player.new(); add_child(Game.player); Game.player.give_weapon("pulse"); Game.player.teleport(Game.arena.player_start); Game.player.god = true
	Game.state = Game.State.PLAY
	b = BossDB.make(i); b.force = Dev.opt("atk", ""); add_child(b); b.reset_physics_interpolation(); Events.boss_started.emit(b)
	var p := int(Dev.opt("phase", "0"))
	if p > 0 or Dev.args.has("skip"): b.mode_t = b.enter_time - 0.3
	for k in p: get_tree().create_timer(0.8 + k * 0.1, false).timeout.connect(func(): b.mode = "fight"; b.next_phase())
	b.died.connect(func(_e): print("DIED t=%.1f" % t)); Events.boss_phase.connect(func(_b, k): print("PHASE ", k, " t=%.1f" % t)); Events.enemy_killed.connect(func(e, _h): if e == b: print("KILLED EVENT"))
	if Dev.opt("cam", "player") != "player": cam = Camera3D.new(); cam.fov = 75; cam.far = 4000; add_child(cam); cam.make_current(); cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func _process(delta: float) -> void:
	t += delta
	if Dev.args.has("cost") and is_instance_valid(b) and int(t) % 5 == 0 and int(t) != int(t - delta): print("COST %.2f ms at %d" % [b.cost, int(t)])
	if cam:
		var at := Vector3(0, 16, -8); var p := Vector3(0, 10, 95)
		match Dev.opt("cam"):
			"side": p = Vector3(95, 25, 20)
			"far": p = Vector3(40, 26, 78); at = Vector3(0, 14, 0)
			"top": p = Vector3(0, 130, 40); at = Vector3.ZERO
			"close": p = Vector3(14, 8, 34)
			"orbit": p = Vector3(cos(t * .3) * 80, 22, sin(t * .3) * 80)
			"focus":
				at = b.focus.global_position if b and is_instance_valid(b) and b.focus else at; p = at + Vector3(10, 5, 16)
		cam.look_at_from_position(p, at)
	if not is_instance_valid(b): return
	if Dev.opt("cam", "player") == "player" and not Dev.bot: var d: Vector3 = b.center() - Game.player.aim_from(); Game.player.yaw = atan2(-d.x, -d.z); Game.player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
var _ride_t := 0.0
var _sting := [0.0, 0]          ## --sting (with --bot): how much damage the bot would have taken, its health is refilled at once
var _who := {}
func _stung() -> void:
	var p: Player = Game.player; p.god = false
	if p.hp < p.stats.v("max_hp") - .01: _sting[0] += p.stats.v("max_hp") - p.hp; _sting[1] += 1; var w := str(b.get("act_now")); _who[w] = _who.get(w, 0) + int(p.stats.v("max_hp") - p.hp); p.hp = p.stats.v("max_hp")
	if int(t) % 30 == 0 and int(t) != int(t - get_physics_process_delta_time()): print("STING t=%d damage=%d hits=%d per minute=%d %s" % [t, _sting[0], _sting[1], _sting[0] / maxf(t, 1) * 60, _who])
func _physics_process(_d: float) -> void:
	if not is_instance_valid(b) or b.dead: return
	if Dev.args.has("sting"): _stung()
	if Dev.args.has("ride") and b.mode == "fight":                    # a player who sits down on the boss whenever possible
		_ride_t -= _d; var on = b._ridden(); var l := b.parts.filter(func(x): return x.alive and x.get_rid() in b.solid_rids); if l.is_empty() or (b.get("core") and _ride_t <= 0.0 and randf() < .5): l = b.parts.filter(func(x): return x.alive and x.aim > .5)
		if on == null and _ride_t <= 0.0 and l: _ride_t = .5; l.sort_custom(func(x, y): return x.global_position.y > y.global_position.y); var h: BossPart = l[0]; Game.player.teleport(Transform3D(Basis(), h.global_position + Vector3.UP * (h.size + 1.0)))
		if int(t) != int(t - _d): print("RIDE %d on=%s cling=%.1f" % [int(t), on != null, b.cling])
	if Dev.args.has("next") and t > float(Dev.args.next): Dev.args.next = str(t + float(Dev.opt("every", "8"))); b.mode = "fight"; if b.phase < 2: b.next_phase()
	if Dev.args.has("die") and t > float(Dev.args.die): b.die()
	if Dev.args.has("dps"): Combat.damage(b, Hit.make(float(Dev.args.dps) / 60.0, "test", b.center()))
