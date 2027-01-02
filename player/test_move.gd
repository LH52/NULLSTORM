extends Node3D
## Test room for the movement. Headless: proves the numbers.
##   godot --headless --fixed-fps 60 --path . -- --fresh --scene=res://player/test_move.gd
## With pictures: tools/play.sh 30 960x540 --scene=res://player/test_move.gd --show --out=dir
var p: Player
var ok := 0
var bad := 0
var _snap_n := 0
class TestArena extends Arena:
	func _init() -> void: player_start = Transform3D(Basis(), Vector3(0, 0.1, 0))
	func is_out(q: Vector3) -> bool: return q.y < -60.0 or q.y > 200.0
	func _process(_d: float) -> void: pass
class Dummy extends Enemy:
	var parry_open := false
	var parries := 0
	func _init() -> void: max_hp = 90.0; radius = 0.9; height = 1.0; touch_damage = 0.0; id = "dummy"
	func build() -> void:
		var m := MeshInstance3D.new(); m.mesh = SphereMesh.new(); m.mesh.radius = radius; m.mesh.height = radius * 2; m.position.y = height; m.material_override = FX.enemy_material(color); model.add_child(m)
	func ai(_d: float) -> void: velocity = velocity - _flat(velocity)
	func _flat(v: Vector3) -> Vector3: return v - Game.up * v.dot(Game.up)
	func parried(_pl) -> void: parries += 1; parry_open = false

func box(pos: Vector3, size: Vector3, rot := Vector3.ZERO, color := Color(0.1, 0.1, 0.16)) -> StaticBody3D:
	var b := StaticBody3D.new(); b.collision_layer = 1; var s := CollisionShape3D.new(); s.shape = BoxShape3D.new(); s.shape.size = size; b.add_child(s); b.position = pos; b.rotation = rot; add_child(b)
	var m := MeshInstance3D.new(); m.mesh = BoxMesh.new(); m.mesh.size = size; var sh := Shader.new()
	sh.code = "shader_type spatial; global uniform vec4 accent_a : source_color; varying vec3 w; varying vec3 n; void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = abs((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); } void fragment(){ vec3 g = abs(fract(w / 4.0 + 0.5) - 0.5) * 4.0; g = mix(g, vec3(1.0), step(0.7, n)); float l = smoothstep(0.06, 0.02, min(g.x, min(g.y, g.z))); ALBEDO = vec3(0.05, 0.05, 0.09); ROUGHNESS = 0.4; EMISSION = accent_a.rgb * l * 0.7; }"
	var mt := ShaderMaterial.new(); mt.shader = sh; m.material_override = mt; m.set_meta("c", color); b.add_child(m); return b
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Game.new_run({"seed": 7}); var a := TestArena.new(); add_child(a); Game.arena = a; Game.state = Game.State.PLAY
	box(Vector3(0, -1, 0), Vector3(300, 2, 300))
	box(Vector3(30, 10, 0), Vector3(2, 20, 160))                            # long wall, face at x=29
	box(Vector3(-40, 1.0, -30), Vector3(10, 2.0, 20))                       # ledge 2 m high, x -45..-35
	box(Vector3(-60, 0.3, -30), Vector3(10, 0.6, 20))                       # step
	box(Vector3(60, 6, 60), Vector3(24, 1, 70), Vector3(0.45, 0, 0))        # ramp
	box(Vector3(-90, 30, 90), Vector3(30, 0.1, 30))                         # thin floor in the air
	box(Vector3(0, 60, -110), Vector3(20, 4, 20))                           # something to hang from
	box(Vector3(-100, 41, -60), Vector3(50, 2, 50))                         # ceiling, a floor when gravity flips
	box(Vector3(100, 2, -60), Vector3(1, 4, 20)); box(Vector3(107, 2, -60.6), Vector3(14, 4, 1), Vector3(0, 0.5, 0))      # corner trap
	box(Vector3(110, 1.9, 20), Vector3(20, 1.0, 20))                        # low tunnel: 1.4 m high
	var g := Node3D.new(); g.position = Vector3(0, 30, 110); g.add_to_group("grapple"); add_child(g)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-1, 0.5, 0); add_child(l)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.03, 0, 0.07); e.environment.glow_enabled = true; e.environment.tonemap_mode = Environment.TONE_MAPPER_ACES; add_child(e)
	p = Player.new(); add_child(p); Game.player = p; p.give_weapon("pulse"); p.teleport(a.player_start)
	_run.call_deferred()
func at(x: Vector3, face := Vector3.FORWARD, vel := Vector3.ZERO, pitch := 0.0) -> void:
	for k in Player.BUFFER: Input.action_release(k)
	for k in ["forward", "back", "left", "right"]: Input.action_release(k)
	calm(); p.teleport(Transform3D(Basis(), x)); p.yaw = atan2(-face.x, -face.z); p.pitch = pitch; p.velocity = vel; p.dash_charges = 2.0; p._g_cd = 0.0; p._slide_cool = 0.0; p._punch_cool = 0.0; p.hp = 100.0; p.invuln = 0.0; p.focus = 1.0
func calm() -> void: Game._slow.clear(); Game._scale = 1.0; Engine.time_scale = 1.0       # hitstops last real time, and this test runs faster than that
func hold(a: String) -> void: Input.action_press(a)
func let(a: String) -> void: Input.action_release(a)
func tap(a: String) -> void: hold(a); await steps(3); let(a)
func steps(n: int) -> void: for i in n: await get_tree().physics_frame
func check(name_: String, good: bool, text: String) -> void:
	print("%s  %s: %s" % ["PASS" if good else "FAIL", name_, text])
	if good: ok += 1
	else: bad += 1
func snap(n: String) -> void:
	if not Dev.args.has("show"): return
	await RenderingServer.frame_post_draw
	var d: String = Dev.opt("out", "user://shots"); DirAccess.make_dir_recursive_absolute(d); get_viewport().get_texture().get_image().save_png(d.path_join("%02d_%s.png" % [_snap_n, n])); _snap_n += 1
func flat() -> float: return Vector2(p.velocity.x, p.velocity.z).length()
func dummy(pos: Vector3, r := 0.9) -> Dummy:
	var e := Dummy.new(); e.radius = r; e.position = pos; Game.arena.add_child(e); e.reset_physics_interpolation(); return e

func _run() -> void:
	await steps(20)
	if Dev.args.has("jitter"): await _jitter(); return
	if Dev.args.has("perf"): await _perf(); return
	if Dev.args.has("show"): await _show(); return
	await _t_run(); await _t_jump(); await _t_slide(); await _t_strafe(); await _t_wall(); await _t_dash(); await _t_slam(); await _t_grapple(); await _t_hoist(); await _t_melee(); await _t_flip(); await _t_stuck(); await _t_thin(); await _t_life(); await _t_chaos()
	print("MOVE %d passed, %d failed" % [ok, bad]); get_tree().quit(1 if bad else 0)
func _t_run() -> void:
	at(Vector3(0, 0.05, 60)); await steps(10); hold("forward"); var n := 0
	while flat() < 14.0 and n < 60: n += 1; await steps(1)
	await steps(30); check("run", absf(flat() - 15.0) < 0.3 and n <= 10, "%.1f m/s, 14 m/s after %d steps" % [flat(), n])
	let("forward"); n = 0
	while flat() > 0.5 and n < 60: n += 1; await steps(1)
	check("stop", n <= 12, "%d steps" % n)
	at(Vector3(0, 0.05, 20)); await steps(5); hold("forward"); await steps(20); var z := p.global_position.z
	for i in 5: await tap("dash"); await steps(40)
	check("floor", p._grounded and absf(p.global_position.y) < 0.1, "y %.3f after %.0f m" % [p.global_position.y, z - p.global_position.z])
func _t_jump() -> void:
	at(Vector3(0, 0.05, 60)); await steps(5); hold("jump"); var top := 0.0
	for i in 40: await steps(1); top = maxf(top, p.global_position.y)
	at(Vector3(0, 0.05, 60)); await steps(5); var low := 0.0; await tap("jump")
	for i in 40: await steps(1); low = maxf(low, p.global_position.y)
	at(Vector3(0, 0.05, 60)); await steps(5); hold("jump"); await steps(18); let("jump"); await steps(1); hold("jump"); var dbl := 0.0
	for i in 50: await steps(1); dbl = maxf(dbl, p.global_position.y)
	check("jump", top > 2.5 and low < top * 0.75 and dbl > 4.6, "full %.2f m, tap %.2f m, double %.2f m" % [top, low, dbl])
	at(Vector3(-40, 2.05, -24), Vector3.BACK); await steps(3); hold("forward")
	while p._grounded: await steps(1)
	await steps(5); await tap("jump"); check("coyote", p.velocity.y > 5.0 and p._jumps == 1, "jumped 5 steps after the edge, vy %.1f, air jumps left %d" % [p.velocity.y, p._jumps])
	at(Vector3(0, 1.2, 60), Vector3.FORWARD, Vector3(0, -8, 0)); await steps(2); await tap("jump"); p._jumps = 0; await steps(1)
	var up := 0.0
	for i in 20: await steps(1); up = maxf(up, p.velocity.y)
	check("buffer", up > 5.0, "pressed in the air, jumped on touch (vy %.1f)" % up)
func _t_slide() -> void:
	at(Vector3(0, 0.05, 120)); await steps(3); hold("forward"); await steps(25); hold("slide"); await steps(2); var s0 := flat(); await steps(10); var s1 := flat()
	hold("jump"); await steps(4); var s2 := flat(); var z := p.global_position.z; let("slide"); var n := 0
	while not p._grounded and n < 100: n += 1; await steps(1); let("jump")
	var s3 := flat(); check("slide-jump", s0 > 19.5 and s2 >= s1 + 2.0 and s3 > s2 - 1.5, "run 15, slide %.1f, after 10 steps %.1f, jump %.1f, landing %.1f m/s, leap %.1f m" % [s0, s1, s2, s3, z - p.global_position.z])
	# chain: slide, jump, land, slide ...
	at(Vector3(0, 0.05, 140)); await steps(3); hold("forward"); await steps(20); var best := 0.0
	for i in 5:
		hold("slide"); await steps(5); hold("jump"); await steps(3); let("jump"); let("slide"); n = 0
		while not p._grounded and n < 80: n += 1; await steps(1)
		best = maxf(best, flat())
	check("chain", best > 24.0 and flat() > 22.0, "best %.1f, last %.1f m/s" % [best, flat()])
	# bunny hop: jump within 0.1 s of landing
	at(Vector3(20, 0.05, 140), Vector3.FORWARD, Vector3(0, 0, -28)); hold("forward"); await steps(1); p.velocity = Vector3(0, 0, -28); var v0 := flat()
	for i in 5:
		hold("jump"); await steps(3); let("jump"); n = 0
		while not p._grounded and n < 80: n += 1; await steps(1)
		await steps(4)
	check("bunny hop", flat() > v0 - 1.5, "5 hops: %.1f to %.1f m/s" % [v0, flat()])
	# ramp: down gets faster
	at(Vector3(60, 22.5, 90), Vector3.FORWARD); var q := Combat.ground(Vector3(60, 40, 88)); p.teleport(Transform3D(Basis(), q.position + Vector3.UP * 0.1)); await steps(5); hold("forward"); var dn := Vector3(0, 0, -1) if q.normal.z < 0 else Vector3(0, 0, 1); p.yaw = atan2(-dn.x, -dn.z)
	if dn.z > 0: q = Combat.ground(Vector3(60, 40, 32)); p.teleport(Transform3D(Basis(), q.position + Vector3.UP * 0.1)); p.yaw = atan2(-dn.x, -dn.z); await steps(5)
	hold("slide"); await steps(4); var a := p.velocity.length(); await steps(55); check("slope", p.velocity.length() > a + 8.0, "slide down the ramp: %.1f to %.1f m/s" % [a, p.velocity.length()])
	at(Vector3(110, 0.05, 36)); await steps(3); hold("forward"); await steps(20); hold("slide"); await steps(20); let("slide"); var low := 9.0
	for i in 20: await steps(1); low = minf(low, p._shape.height)
	var inside := p.global_position; hold("slide"); await steps(40); let("slide"); await steps(40)
	check("tunnel", low < 1.1 and p._shape.height > 1.7 and p.global_position.z < 9.0, "low inside (%.1f m at z %.1f), standing at z %.1f" % [low, inside.z, p.global_position.z])
func _t_strafe() -> void:
	at(Vector3(0, 60, 100), Vector3.FORWARD, Vector3(0, 0, -16)); await steps(1); hold("right"); var v0 := flat()
	for i in 80: p.yaw -= 0.028; p.velocity.y = 0.0; await steps(1)
	check("air strafe", flat() > v0 + 3.0, "%.1f to %.1f m/s in 1.3 s, turned 128 degrees" % [v0, flat()])
	at(Vector3(0, 60, 100), Vector3.FORWARD, Vector3(0, 0, -30)); await steps(1); hold("forward"); v0 = flat()
	for i in 40: p.yaw -= 0.04; p.velocity.y = 0.0; await steps(1)
	var d := Vector2(p.velocity.x, p.velocity.z).normalized().dot(Vector2(p.flat_forward().x, p.flat_forward().z)); check("air turn", flat() > v0 - 1.0 and d > 0.8, "%.1f to %.1f m/s, velocity follows the look (%.2f)" % [v0, flat(), d])
func _t_wall() -> void:
	at(Vector3(27, 3, 60), Vector3(0.35, 0, -1).normalized(), Vector3(5, 3, -15)); await steps(1); hold("forward"); var t := 0; var y0 := 99.0; var y1 := -99.0; var s := 0.0; var z0 := 0.0
	for i in 130:
		await steps(1)
		if p.wallrunning != 0:
			if t == 0: z0 = p.global_position.z
			t += 1; y0 = minf(y0, p.global_position.y); y1 = maxf(y1, p.global_position.y); s = flat()
		elif t > 0: break
		if t == 96: break
	check("wall run", t >= 96 and y0 > 2.5, "side %d, %d steps on the wall, %.1f m far, height %.1f to %.1f, %.1f m/s" % [p.wallrunning, t, z0 - p.global_position.z, y0, y1, s])
	var v := p.velocity; await tap("jump"); check("wall jump", p.velocity.x < -8.0 and p.velocity.y > 8.0 and absf(p.velocity.z) > 16.0, "%s to %s" % [v.round(), p.velocity.round()])
	at(Vector3(26, 0.05, 30), Vector3.RIGHT); await steps(3); hold("forward"); await steps(6); await tap("jump"); var top := 0.0
	for i in 60: await steps(1); top = maxf(top, p.global_position.y)
	check("climb", top > 5.0, "jump at a wall: %.1f m up" % top)
	at(Vector3(-30, 0.05, -30), Vector3.LEFT); await steps(3); hold("forward"); await steps(6); await tap("jump"); await steps(50); check("mantle", p.global_position.y > 1.95, "2 m ledge: y %.2f x %.1f" % [p.global_position.y, p.global_position.x])
	at(Vector3(-50, 0.05, -30), Vector3.LEFT); await steps(3); hold("forward"); await steps(40); check("step", p.global_position.x < -56.0, "0.6 m step without jump: x %.1f y %.2f speed %.1f" % [p.global_position.x, p.global_position.y, flat()])
func _t_dash() -> void:
	at(Vector3(0, 0.05, 60)); await steps(5); var z := p.global_position.z; hold("dash"); await steps(2); var inv := p.invuln > 0.0; await steps(9); let("dash"); var d := z - p.global_position.z; check("dash", d > 6.0 and inv and p.dash_charges < 1.3, "%.1f m in 11 steps, exit %.1f m/s, i-frames %s" % [d, flat(), inv])
	at(Vector3(0, 20, 60), Vector3.FORWARD, Vector3.ZERO, 1.1); hold("forward"); await steps(2); var y := p.global_position.y; await tap("dash"); await steps(8); check("dash up", p.global_position.y > y + 5.0, "%.1f m up" % (p.global_position.y - y))
	at(Vector3(0, 0.05, 100), Vector3.FORWARD, Vector3(0, 0, -36)); hold("forward"); hold("jump"); await steps(2); p.velocity.z = -36.0; await tap("dash"); var m := flat(); await steps(12); check("dash keeps speed", flat() > 34.0, "36, during %.1f, after %.1f" % [m, flat()])
func _t_slam() -> void:
	var out := []
	for h in [6.0, 20.0]:
		at(Vector3(0, h, 60)); var e := dummy(Vector3(3, 0.05, 60)); await steps(50); at(Vector3(0, h, 60)); await steps(1); var hp := e.hp; hold("slide"); await steps(3); let("slide"); var n := 0; var left := hp
		while not p._grounded and n < 100: n += 1; await steps(1)
		await steps(3); left = e.hp if is_instance_valid(e) and not e.dead else 0.0; hold("jump"); var top := 0.0
		for i in 70: await steps(1); top = maxf(top, p.global_position.y)
		let("jump"); out.append([n, top, hp - left])
		if is_instance_valid(e): e.queue_free()
		await steps(2)
	check("slam", out[0][1] > 4.0 and out[1][1] > 15.0 and out[0][2] > 30.0, "from 6 m: bounce %.1f m, damage %.0f. From 20 m: down in %d steps, bounce %.1f m, damage %.0f" % [out[0][1], out[0][2], out[1][0], out[1][1], out[1][2]])
func _t_hoist() -> void:                    ## a platform 4 m thick, top at 62, 20 x 20 m
	for c in [["middle", Vector3(0, 45, -110), Vector3.FORWARD, 1.5], ["rim", Vector3(0, 44, -102), Vector3.BACK, 1.45], ["side", Vector3(0, 48, -80), Vector3.FORWARD, 0.6], ["slanted", Vector3(0, 38, -90), Vector3.FORWARD, 0.75]]:
		at(c[1], c[2], Vector3.ZERO, c[3]); await steps(1); var k := p.find_grapple(); hold("grapple"); var n := 0; var used := false
		while n < 150 and not (p.is_on_floor() and p.global_position.y > 61.0): await steps(1); n += 1; used = used or p.hoisting
		let("grapple"); await steps(5); check("from below, " + c[0], p.global_position.y > 61.8 and p.collision_mask == 1, "hook at %.1v, hoisted %s, after %d steps at %.1v" % [k.get("point", Vector3.ZERO), used, n, p.global_position])
	at(Vector3(0, 0.05, 50), Vector3.BACK, Vector3.ZERO, atan2(28.0, 60.0)); await steps(3); hold("grapple"); await steps(18); var v0 := p.velocity.length(); var on := p.grappling; await tap("dash"); var m := p.velocity.length(); var mid := p.grappling; await steps(12); check("dash on the cable", on and mid and p.grappling, "%.1f m/s, dash %.1f, then %.1f, still hooked %s %s" % [v0, m, p.velocity.length(), mid, p.grappling])
	let("grapple"); await steps(10)
	at(Vector3(0, 0.05, 50), Vector3.BACK, Vector3.ZERO, atan2(28.0, 60.0)); await steps(3); hold("dash"); hold("grapple"); await steps(3); let("dash"); await steps(14); check("hook during a dash", p.grappling, "%.1f m/s" % p.velocity.length()); let("grapple"); await steps(20)
func _t_grapple() -> void:
	at(Vector3(0, 0.05, 60), Vector3.BACK, Vector3.ZERO, atan2(28.0, 50.0) + 0.1); await steps(3); hold("forward"); await steps(20); var v0 := flat(); var k := p.find_grapple(); hold("grapple"); var best := 0.0; var n := 0
	while n < 120:
		var look := Vector3(0, 30, 110) - p.view.eye; if p._g > 0 and look.length() > 8.0: p.pitch = asin(look.normalized().y); p.yaw = atan2(-look.x, -look.z)
		n += 1; await steps(1); best = maxf(best, p.velocity.length())
		if n > 12 and p._g == 0: break
	let("grapple"); var out := p.velocity.length(); await steps(30); check("grapple point", k.get("kind") == "node" and best > 34.0 and out > 30.0, "%s, run %.1f, best %.1f, release %.1f, 0.5 s later %.1f m/s at height %.1f" % [k.get("kind"), v0, best, out, p.velocity.length(), p.global_position.y])
	# swing: look past the anchor
	at(Vector3(6, 30, -70), Vector3(-0.13, 0, -1).normalized(), Vector3(0, 0, -20), 0.63); await steps(1); hold("grapple"); await steps(14); p.pitch = -0.2; hold("forward"); v0 = p.velocity.length(); best = 0.0; var low := 99.0
	for i in 50: await steps(1); best = maxf(best, p.velocity.length()); low = minf(low, p.global_position.y)
	let("grapple"); await steps(2); check("swing", best > 30.0 and p.velocity.length() > 26.0, "%.1f to %.1f m/s, lowest %.1f m, flies off with %.1f" % [v0, best, low, p.velocity.length()])
	at(Vector3(0, 0.05, 0)); var e := dummy(Vector3(0, 0.05, -25)); await steps(50); p.yaw = 0; p.pitch = 0; k = p.find_grapple(); var hp := e.hp; await tap("grapple"); n = 0
	while n < 90 and is_instance_valid(e) and not e.dead and e.hp >= hp: n += 1; await steps(1)
	check("yank", k.get("kind") == "enemy" and n < 60, "small enemy from 25 m: punched after %d steps, damage %s" % [n, "kill" if not is_instance_valid(e) or e.dead else str(hp - e.hp)])
	if is_instance_valid(e): e.queue_free()
	await steps(20); at(Vector3(0, 0.05, 0)); e = dummy(Vector3(0, 0.05, -40), 3.0); await steps(50); e.max_hp = 4000; e.hp = 4000; hp = e.hp; await tap("grapple"); n = 0
	while n < 120 and is_instance_valid(e) and e.hp >= hp: n += 1; await steps(1)
	check("pull", n < 90 and is_instance_valid(e) and p.global_position.distance_to(e.global_position) < 9.0, "to a large enemy at 40 m: punch after %d steps" % n); if is_instance_valid(e): e.queue_free()
	; await steps(20)
func _t_melee() -> void:
	at(Vector3(0, 0.05, 0)); await steps(5); p.hp = 50.0
	var s := Shot.new(); s.pos = p.view.eye + Vector3(0, 0, -6); s.vel = Vector3(0, 0, 26); s.damage = 10; Shots.fire(s); await steps(8); await tap("melee"); await steps(3)
	check("parry", s.friendly and s.vel.z < -50.0 and Game.run.parries == 1 and p.hp > 50.0, "shot goes back with %.0f m/s, hp 50 to %.0f" % [s.vel.length(), p.hp]); Shots.clear(); await steps(30)
	at(Vector3(0, 0.05, 0)); await steps(5); Shots.clear(); var hit_ := 0; var par := 0                                # any timing inside the window
	for wait in 16:
		at(Vector3(0, 0.05, 0)); await steps(5); var pr: int = Game.run.parries; s = Shot.new(); s.pos = p.view.eye + Vector3(0, 0, -7.5); s.vel = Vector3(0, 0, 26); s.damage = 10; Shots.fire(s)
		await steps(wait); await tap("melee"); await steps(25)
		if Game.run.parries > pr: par += 1
		elif p.hp < 100: hit_ += 1
		Shots.clear(); await steps(6)
	check("parry window", par >= 13, "shot arrives after 15 steps; pressed 0 to 15 steps after the shot: %d parried, %d hit" % [par, hit_])
	at(Vector3(0, 0.05, 0)); var un := Shot.new(); await steps(5); un.parryable = false; un.pos = p.view.eye + Vector3(0, 0, -4); un.vel = Vector3(0, 0, 26); un.damage = 10; hold("melee"); Shots.fire(un); await steps(15); check("unparryable", p.hp < 100.0, "hurts through the parry: hp %.0f" % p.hp)
	at(Vector3(0, 0.05, 0)); var e := dummy(Vector3(0, 0.05, -4)); await steps(50); at(Vector3(0, 0.05, 0)); await steps(2); e.parry_open = true; await tap("melee"); await steps(5); check("parry enemy", is_instance_valid(e) and e.parries == 1, "called %d time" % (e.parries if is_instance_valid(e) else -1)); if is_instance_valid(e): e.queue_free()
	e = dummy(Vector3(0, 0.05, -4)); await steps(60); at(Vector3(0, 0.05, 0)); await steps(3); p.hp = 40.0; e.hp = 10.0; await tap("melee"); await steps(8); var orbs := Pickup.count("health"); await steps(120); check("punch kill", p.hp > 50.0 and orbs >= 2, "hp 40 to %.0f, %d orbs" % [p.hp, orbs])
	e = dummy(Vector3(0, 0.05, -7)); await steps(50); at(Vector3(0, 0.05, 0)); await steps(2); var hp := e.hp; await tap("melee"); await steps(12); check("lunge", not is_instance_valid(e) or e.hp < hp, "enemy at 7 m: moved %.1f m" % -p.global_position.z)
	if is_instance_valid(e): e.queue_free()
	await steps(20)
func _t_flip() -> void:
	at(Vector3(-100, 0.05, -50), Vector3.FORWARD, Vector3.ZERO, 0.3); await steps(5); var d := p.aim_dir(); var c := p.center(); Game.flip_gravity(); await steps(1)
	check("flip", p.aim_dir().distance_to(d) < 0.01 and p.center().distance_to(c) < 1.0, "aim moved %.3f, body %.2f m" % [p.aim_dir().distance_to(d), p.center().distance_to(c)])
	await steps(140); check("upside down", p._grounded and absf(p.global_position.y - 40.0) < 0.1, "stands on the ceiling at %.2f" % p.global_position.y)
	p.pitch = 0.0; p.yaw = 0.0; p.view.flip_roll = 0.0; var y := p.yaw; p.look(0.3, 0.0); var b := Vector3(p.aim_dir()); p.yaw = y; var right := p.flat_right(); p.view._place(); check("mouse right", b.dot(right) > 0.25 and p.camera.global_basis.x.dot(right) > 0.99, "turns to the right of the picture (%.2f)" % b.dot(right))
	p.pitch = 0.0; hold("right"); await steps(20); check("strafe", p.velocity.dot(right) > 14.0, "%.1f m/s to the right" % p.velocity.dot(right)); let("right"); await steps(20)
	hold("jump"); var top := 0.0
	for i in 40: await steps(1); top = maxf(top, 40.0 - p.global_position.y)
	let("jump"); check("jump down", top > 2.5, "%.2f m" % top); await steps(40)
	p.yaw = 0.0; hold("forward"); await steps(10); hold("slide"); await steps(3); var s := flat(); let("slide"); let("forward"); await steps(40)
	hold("jump"); await steps(12); let("jump"); await steps(1); hold("slide"); await steps(30); let("slide"); check("slide, slam", s > 19.0 and p._grounded, "slide %.1f, slam lands at %.2f" % [s, p.global_position.y])
	Game.flip_gravity(); await steps(150); check("flip back", p._grounded and absf(p.global_position.y) < 0.1, "y %.2f" % p.global_position.y)
func _t_stuck() -> void:
	at(Vector3(103, 0.05, -56), Vector3(-1, 0, -1.3).normalized()); await steps(3); hold("forward"); await steps(90); hold("jump"); await steps(30); let("jump"); await steps(5); hold("jump"); await steps(90); var a := p.global_position; let("jump"); let("forward"); hold("back"); await steps(40)
	check("corner", p.global_position.distance_to(a) > 3.0, "left the corner: %.1f m" % p.global_position.distance_to(a))
	at(Vector3(-40, 1.0, -30)); await steps(20); hold("forward"); await steps(60); check("inside a box", p.global_position.distance_to(Vector3(-40, 1, -30)) > 3.0, "got out to %s" % p.global_position.round())
func _t_thin() -> void:
	var fell := 0
	for i in 24:
		at(Vector3(-90 + (i % 6) * 2, 50 + i * 0.37, 90), Vector3.FORWARD, Vector3.DOWN * 80.0); await steps(1); p.velocity = Vector3(0, -80, 0) if i < 12 else Vector3(25, -80, 10)
		await steps(2); hold("slide"); await steps(30); let("slide"); if p.global_position.y < 29.0: fell += 1
	check("thin floor", fell == 0, "0.1 m floor at 80 m/s, 24 falls: %d went through" % fell)
	at(Vector3(20, 3, 0), Vector3.RIGHT); hold("forward"); var over := 0
	for i in 20:
		at(Vector3(10 + i * 0.3, 8, -50 + i), Vector3.RIGHT); p.velocity = Vector3(80, 0, 0); await steps(12); if p.global_position.x > 29.0: over += 1
	check("wall at 80", over == 0, "%d of 20 went through" % over)
func _t_life() -> void:
	at(Vector3(0, 0.05, 0)); await steps(10); p.hurt(10, Vector3(0, 1, -5)); p.hurt(10, Vector3(0, 1, -5)); var a := p.hp; check("grace", absf(a - 90.0) < 0.1, "two hits at once: hp %.0f" % a)
	await steps(30); p.hurt(500, Vector3(0, 1, -5)); check("mercy", p.hp == 1.0 and not p.dead, "500 damage from healthy: hp %.0f" % p.hp)
	p.stats.add("revives", 1); await steps(30); p.hurt(50, Vector3(0, 1, -5)); check("revive", p.hp >= 50.0 and not p.dead and p.stats.v("revives") == 0.0, "hp %.0f" % p.hp); calm(); await steps(100)
	p.stats.add("shield_max", 30); p.hp = 100; await steps(430); var sh := p.shield; p.hurt(20, Vector3(0, 1, -5)); check("shield", sh == 30.0 and absf(p.shield - 10.0) < 0.1 and p.hp == 100.0, "%.0f to %.0f" % [sh, p.shield]); p.stats.add("shield_max", -30)
	at(Vector3(140, 0.05, 140)); await steps(20); p.hp = 10; p.velocity = Vector3(30, 10, 0); hold("right"); p.velocity = Vector3(40, 10, 0); var n := 0
	while p._rescues <= 0.0 and n < 400: n += 1; await steps(1)
	let("right"); await steps(60); check("rescue", not p.dead and p.hp == 1.0 and p.global_position.y > -1.0, "fell out with 10 hp: hp %.0f at %s" % [p.hp, p.global_position.round()])
	p.hp = 100; p.focus = 1.0; at(Vector3(0, 0.05, 0)); await steps(5); await tap("focus"); await steps(30); var ts := Engine.time_scale; var on := p.focusing; await tap("focus"); await steps(60); check("focus", on and ts < 0.4 and not p.focusing and Engine.time_scale > 0.9, "time %.2f, then %.2f, energy left %.2f" % [ts, Engine.time_scale, p.focus])
func _t_chaos() -> void:                     ## random keys for 40 s: must never stick, fall out or make a broken number
	seed(5); at(Vector3(0, 0.05, 0)); var keys := ["forward", "back", "left", "right", "jump", "dash", "slide", "grapple", "melee"]; var still := 0; var worst := 0; var last := p.global_position; var nan_ := false; var top := 0.0
	for i in 2400:
		if i % 7 == 0:
			var k: String = keys.pick_random()
			if randf() < 0.55: hold(k)
			else: let(k)
			if randf() < 0.5: hold("forward")
			p.yaw += randf_range(-0.5, 0.5); p.pitch = clampf(p.pitch + randf_range(-0.4, 0.4), -1.0, 1.2)
		if i % 800 == 799: Game.flip_gravity()
		await steps(1); top = maxf(top, p.velocity.length()); nan_ = nan_ or not p.global_position.is_finite()
		if p.global_position.distance_to(last) < 0.01 and p._wish.length() > 0.5: still += 1
		else: still = 0
		worst = maxi(worst, still); last = p.global_position; p.hp = 100
	Game.up = Vector3.UP
	check("chaos", not nan_ and worst < 90 and top < 130.0, "40 s of random keys: longest standstill %d steps, top speed %.0f" % [worst, top])

func _show() -> void:
	Dev.args.erase("quit"); at(Vector3(0, 0.05, 60)); p.god = true; await steps(40); await snap("rest"); hold("forward"); await steps(30); await snap("run"); hold("slide"); await steps(8); await snap("slide"); let("slide"); await steps(20)
	let("forward"); await tap("melee"); await snap("punch"); await steps(40); p.view.pose("parry"); await steps(4); await snap("parry"); await steps(40)
	at(Vector3(0, 0.05, 50), Vector3.BACK, Vector3.ZERO, 0.5); await steps(10); await snap("marker"); hold("grapple"); await steps(4); await snap("hook_wave"); await steps(8); await snap("hook"); let("grapple"); await steps(20)
	at(Vector3(27, 5, 60), Vector3(0.35, 0, -1).normalized(), Vector3(5, 3, -15)); hold("forward"); await steps(20); await snap("wall_right")
	at(Vector3(27, 5, -60), Vector3(0.35, 0, 1).normalized(), Vector3(5, 3, 15)); hold("forward"); await steps(20); await snap("wall_left")
	at(Vector3(-100, 0.05, -50), Vector3.FORWARD); await steps(20); Game.flip_gravity(); await steps(8); await snap("flip"); await steps(120); await snap("upside_down"); Game.flip_gravity(); await steps(120)
	at(Vector3(0, 0.05, 0)); for i in 5: Pickup.drop(["health", "focus", "credits"][i % 3], Vector3(i * 1.5 - 3, 1, -8), 8)
	p.hp = 100; await steps(50); await snap("orbs"); await tap("focus"); await steps(20); await snap("focus"); print("SHOW done"); OS.kill(OS.get_process_id())
func _jitter() -> void:                     ## run with --fixed-fps 144: the camera must move the same distance each drawn frame
	at(Vector3(0, 0.05, 140)); hold("forward"); await steps(60); var a := INF; var b := 0.0; var last := p.view.eye; await get_tree().process_frame
	last = p.view.eye
	for i in 300: await get_tree().process_frame; var d := p.view.eye.distance_to(last); last = p.view.eye; a = minf(a, d); b = maxf(b, d)
	check("smooth camera", b - a < 0.006, "%.4f to %.4f m per frame" % [a, b]); get_tree().quit()
func _perf() -> void:
	for i in 30: dummy(Vector3(randf_range(-40, 20), 0.05, randf_range(-60, 20)))
	at(Vector3(0, 0.05, 60)); hold("forward"); await steps(60); var a := Time.get_ticks_usec()
	for i in 500: p._physics_process(1.0 / 60.0)
	var b := Time.get_ticks_usec()
	for i in 500: p.view._process(1.0 / 60.0)
	print("PERF step %.3f ms, frame %.3f ms" % [(b - a) / 500000.0, (Time.get_ticks_usec() - b) / 500000.0]); get_tree().quit()
