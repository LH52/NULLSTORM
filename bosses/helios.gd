extends Boss
## Sector 3. A dying star behind a golden mask. Obsidian pillars rise: hide from its light behind them.
## Phase 2: the mask breaks, the eye opens. Then supernova: dive into the core. Phase 3: a white dwarf that spins like a lighthouse.
var sun: BossPart
var eye_part: BossPart
var pivot: Node3D
var visage: Node3D
var upper: MeshInstance3D
var lower: MeshInstance3D
var rays: MeshInstance3D
var corona: MeshInstance3D
var core: BossPart
var m_sun: ShaderMaterial
var m_cor: ShaderMaterial
var m_arm: ShaderMaterial
var heat: ShaderMaterial
var lamp: OmniLight3D
var arms: Array[BossTendril] = []
var pillars: Array = []           ## {body, mesh, hook, at, h, hp, goal}
var at := Vector3(0, -60, -46)
var goal := Vector3(0, 30, -46)
var pace := 1.3
var at_v := Vector3.ZERO
var size := 17.0
var size_goal := 17.0
var look := Vector3.BACK
var mouth := 0.0
var _mouth := 0.0
var eye := 0.0
var eye_goal := 0.0
var see := 0.0
var nova := false
var nova_t := 0.0
var tries := 0
var env: Environment
var env_old := []
var burn := 0.0
var white := 0.0
var core_hook: BossFX.Hook
func _init() -> void: sector = 3; color = Color(1, .42, .06); enter_time = 5.5; death_time = 5.0; parry_reach = 18.0
func build() -> void:
	m_sun = BossFX.mat("sun"); m_cor = BossFX.mat("corona"); m_arm = BossFX.mat("tendril"); var s := SphereShape3D.new(); s.radius = 16; sun = BossPart.make(self, s, false); sun.size = 16; sun.mult = .75; sun.aim = .5; model.add_child(sun)
	pivot = Node3D.new(); sun.add_child(pivot); sun.mesh = BossFX.inst(BossFX.ball(1.0, 64), m_sun, pivot); corona = BossFX.inst(BossFX.quad(2.0), m_cor, sun); corona.sorting_offset = -30
	lamp = OmniLight3D.new(); lamp.light_color = Color(1, .5, .2); lamp.light_energy = 5; lamp.omni_range = 130; lamp.omni_attenuation = .7; sun.add_child(lamp)
	var gold := BossFX.mat("armor", {"col_a": Color(1, .45, .05), "col_b": Color(1, .12, .02), "base": Color(.75, .42, .12), "panel": .3}); visage = Node3D.new(); pivot.add_child(visage); upper = BossFX.inst(BossFace.mask(1.0, 1, 26, 34), gold, visage); lower = BossFX.inst(BossFace.mask(1.0, 2, 26, 34), gold, visage); visage.scale = Vector3.ONE * .86; visage.position.z = .2
	var k := BossMesh.new()                       # the crown of blades around the mask
	for i in 24:
		var a := TAU * i / 24.0; var l: float = [1.15, .55, .8, .55][i % 4]; var b := Basis(Vector3.BACK, a); k.xf = Transform3D(b, b * Vector3(0, 1.17, .1)); var w := .12 if i % 2 else .17
		k.blade([Vector2(-w, 0), Vector2(-w * .55, l * .5), Vector2(w * .5 * (1 if i % 4 == 0 else 0), l), Vector2(w * .7, l * .45), Vector2(w, 0)], .05, Color(.1, 0, 1, .2), Color(.9, 0, 1, .2))
	k.xf = Transform3D(); k.loft([BossMesh.ngon(48, 1.1, 1.1, .05), BossMesh.ngon(48, 1.24, 1.24, .0), BossMesh.ngon(48, 1.2, 1.2, .2), BossMesh.ngon(48, 1.1, 1.1, .05)], [Color(0, 0, 1, .8), Color(.8, 0, 1, 1), Color(0, 0, .8, .8)], false); rays = BossFX.inst(k.commit(), gold, pivot)
	var es := SphereShape3D.new(); es.radius = 6.5; eye_part = BossPart.make(self, es, false); eye_part.size = 6.5; eye_part.weak(1.8); eye_part.aim = 3.0; eye_part.mesh = sun.mesh; model.add_child(eye_part)
	var cs := SphereShape3D.new(); cs.radius = 5; core = BossPart.make(self, cs, false); core.size = 5; model.add_child(core); core.mesh = BossFX.inst(BossFX.ball(4.0, 32), BossFX.mat("plasma", {"col_a": Color(.7, .9, 1), "col_b": Color(.3, .5, 1), "bright": 3.5}), core); core.enable(false); core.aim = 0.0; core.hide(); core_hook = hook(core); core_hook.enable(false)
	for i in 7: arms.append(BossTendril.make(self, i, m_arm, 2.6, func(n: int) -> Vector3: var a := TAU * n / 7.0 + .3; return at + pivot.global_basis.orthonormalized() * Vector3(cos(a) * .9, sin(a) * .9, -.25) * size, func(n: int, c: float) -> Vector3: var a := TAU * n / 7.0 + .3 + sin(c * .5 + n) * .35; return at + pivot.global_basis.orthonormalized() * Vector3(cos(a), sin(a), .15 * sin(c + n * 2.0)) * size * (2.35 + .3 * sin(c * .9 + n * 1.3))))
	for i in 6: _pillar(Vector3(cos(TAU * i / 6.0 + .5), 0, sin(TAU * i / 6.0 + .5)) * (23.0 + 8.0 * (i % 2)), i)
	var cl := CanvasLayer.new(); cl.layer = -1; add_child(cl); var cr := ColorRect.new(); cr.set_anchors_preset(Control.PRESET_FULL_RECT); cr.mouse_filter = Control.MOUSE_FILTER_IGNORE; heat = BossFX.mat("heat"); cr.material = heat; cl.add_child(cr)
	var we := get_tree().root.find_children("*", "WorldEnvironment", true, false)
	if we: env = we[-1].environment; env_old = [env.background_energy_multiplier, env.ambient_light_energy]
func _exit_tree() -> void: super(); _env(1.0)
func _env(x: float) -> void: if env: env.background_energy_multiplier = env_old[0] * x; env.ambient_light_energy = env_old[1] * lerpf(1.0, x, .6)
func _pillar(p: Vector3, i: int) -> void:
	var b := AnimatableBody3D.new(); b.sync_to_physics = false; b.collision_layer = 1; b.collision_mask = 0; var h := 13.0 + 3.0 * (i % 3); var c := CollisionShape3D.new(); c.shape = CylinderShape3D.new(); c.shape.radius = 3.3; c.shape.height = h; b.add_child(c)
	var k := BossMesh.new(); var g := RandomNumberGenerator.new(); g.seed = i; var r := []
	for y in 6: r.append(BossMesh.ngon(6, 3.9 - .25 * y + g.randf() * .5, 3.9 - .25 * y + g.randf() * .5, (y / 5.0 - .5) * h, Vector3(g.randf() - .5, g.randf() - .5, 0) * .7, y * .12))
	k.xf = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO); k.loft(r, [Color(0, 0, .3, .5), Color(.0, 0, .2, 1), Color(0, 0, .3, .5), Color(.03, 1, .4, 1), Color(0, 0, .4, .6)]); k.crystal(Transform3D(Basis(), Vector3(0, 0, h * .5)) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), 6, 2.6, 1.0, .5, Color(.5, 0, .5, 0), Color(.7, 0, .5, 0))
	var m := BossFX.inst(k.commit(), BossFX.mat("armor", {"col_a": Color(1, .4, .05), "col_b": Color(1, .1, .03), "base": Color(.05, .04, .055), "panel": .25, "glow": .6}), b); model.add_child(b); b.position = p + Vector3.DOWN * 40
	pillars.append({"body": b, "mesh": m, "hook": hook(b, Vector3(0, h * .5 + 1.5, 0)), "at": p, "h": h, "hp": 1.0, "y": -40.0, "goal": -40.0})
func raise_pillars() -> void:
	for x in pillars:
		x.hp = 1.0; x.goal = x.h * .5 - .6; x.mesh.set_instance_shader_parameter("charge", 0.0); FX.telegraph_circle(x.at, 5.0, .8, color)
		if BossFX.alive_player() and flat(player_pos() - x.at).length() < 4.5: Game.player.launch(Vector3.UP * 24)
func damage_pillar(x: Dictionary, d: float) -> void:
	if x.hp <= 0.0: return
	x.hp -= d; x.mesh.set_instance_shader_parameter("charge", 1.0 - maxf(0.0, x.hp))
	if x.hp <= 0.0: x.goal = -40.0; FX.explosion(x.at + Vector3.UP * 6, color, 9.0); Audio.play("explode_big", x.at); after(9.0, func(): if mode == "fight": x.hp = 1.0; x.goal = x.h * .5 - .6; x.mesh.set_instance_shader_parameter("charge", 0.0))
func entrance(t: float, _d: float) -> void:
	FX.shake(.1); burn = t / 5.5
	if t > 1.6 and not has_meta("p"): set_meta("p", 1); raise_pillars(); Audio.play("boss_roar", at); FX.shake(.7)
	if t > 3.6 and not has_meta("r"): set_meta("r", 1); mouth = 1.0; Audio.play("boss_roar", at); FX.ring(at, color, 80, 1.0, Vector3.BACK); FX.flash(color, .4, .6); after(1.4, func(): mouth = 0.0)
func animate(delta: float) -> void:
	var g := glide(at, at_v, goal + Vector3(sin(clock * .5) * 2.0, sin(clock * .8) * 1.5, 0) * (0.0 if nova else 1.0), pace, delta); at = g[0]; at_v = g[1]; size = lerpf(size, size_goal, 1.0 - exp(-delta * 2.2)); _mouth = lerpf(_mouth, mouth, 1.0 - exp(-delta * 6.0)); eye = lerpf(eye, eye_goal, 1.0 - exp(-delta * 4.0))
	sun.position = at; var b := Basis.looking_at(-(player_pos() - at).normalized() if player_pos().distance_to(at) > 1.0 else Vector3.FORWARD, Vector3.UP); pivot.basis = Basis(pivot.basis.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), 1.0 - exp(-delta * 2.5))).scaled(Vector3.ONE * size); var f := pivot.global_basis.z.normalized()
	(sun.get_child(0) as CollisionShape3D).shape.radius = size * .96; sun.size = size; eye_part.position = at + f * size * .72; eye_part.size = size * .4; core_pos = at; core.position = at; corona.scale = Vector3.ONE * size / .28
	if rays.visible: rays.rotate_object_local(Vector3.BACK, delta * (.15 + _mouth)); lower.position = Vector3(0, -_mouth * .42, 0)
	m_sun.set_shader_parameter("eye", eye); m_sun.set_shader_parameter("see", see); m_sun.set_shader_parameter("pupil", .5 + .5 * sin(clock * 3.0) * .5)
	for a in arms: a.step(delta, clock)
	for x in pillars: x.y = lerpf(x.y, x.goal, 1.0 - exp(-delta * 2.5)); x.body.position = x.at + Vector3.UP * x.y
	white = maxf(0.0, white - delta * 1.2); var fl: float = Save.setting("flash"); heat.set_shader_parameter("t", clock); heat.set_shader_parameter("amount", clampf(burn, 0, 1) * (.35 + .12 * phase) * clampf(age, 0, 1)); heat.set_shader_parameter("white", white * .55 * fl); _env(1.0 - minf(burn, 1.0) * (.35 + .18 * phase)); lamp.light_energy = 5.0 + 4.0 * white + _mouth * 2.0
	if nova: _nova(delta)
	elif not dead and mode == "fight" and opening <= 0.0 and BossFX.alive_player() and player_pos().distance_to(at) < size + 1.5: hit_player(16.0, at); Game.player.launch((player_pos() - at).normalized() * 34.0 + Vector3.UP * 8)
func _mouth_at() -> Vector3: return at + pivot.global_basis.z.normalized() * size * 1.06 - pivot.global_basis.y.normalized() * size * (.5 if phase == 0 else 0.0)
func _shaded() -> bool:                            # a pillar stands between the player and the star
	var a := at; var q := PhysicsRayQueryParameters3D.create(a, player_pos(), 1); q.exclude = solid_rids; return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()

# ---- attacks ----
func rounds() -> Array: return [[["sweep", "lash", "comets"], ["geysers", "halo", "sweep"]], [["glare", "fan", "comets"], ["twin", "geysers", "glare"]], [["dive", "comets", "pulsar"], ["fan", "halo", "dive"]]][phase]
func texts() -> Dictionary: return {"sweep": ["SUN BEAM", "HIDE BEHIND A PILLAR"], "geysers": ["GEYSERS", "KEEP MOVING"], "lash": ["WHIPS", "STEP ASIDE"], "comets": ["COMETS", "PUNCH THEM BACK"], "halo": ["HALO", "GO THROUGH THE GAP"], "glare": ["GLARE", "HIDE BEHIND A PILLAR"], "fan": ["ALL ARMS", "STAND BETWEEN THE LINES"], "twin": ["TWIN BEAMS", "HIDE BEHIND A PILLAR"], "pulsar": ["LIGHTHOUSE", "JUMP THE LOW, SLIDE THE HIGH"], "dive": ["DIVE, FOUR TIMES", "GET OUT OF THE CIRCLE"]}
func settle() -> void: mouth = 0.0; eye_goal = 1.0 if phase else 0.0; goal = Vector3(0, 30, -46 if phase < 2 else -42); pace = 1.5
func tire(on: bool) -> void:                       # burnt out: sinks low and comes close
	if not on: raise_pillars(); return
	for x in pillars: x.hp = 0.0; x.goal = -40.0    # nothing stands between you and it
	mouth = 1.0; eye_goal = 1.3 if phase else 0.0; pace = 1.5; goal = Vector3(0, 23, -36) if phase < 2 else Vector3(0, 12, -20)
func _sweep(from: float, to: float, warm: float, time: float, width := 4.2, hot := 24.0) -> void:
	var done := {}
	var b := beam(Vector3.ZERO, Vector3.ONE, width, warm, time, hot, color, func(t: float) -> Array: var a := lerpf(from, to, inout(maxf(t, 0.0) / time)); var m := _mouth_at(); return [m, Vector3(m.x + cos(a) * 130, -18, m.z + sin(a) * 130)], true); b.snd = "boss_beam"
	during(warm + time, func(t: float, d: float):
		if t < warm or not is_instance_valid(b): return
		for x in pillars: if x.hp > 0.0 and flat(b.end - x.at).length() < 5.5: damage_pillar(x, d * .9)
		if int(t * 20) % 3 == 0 and b.end.y < 2.0: FX.impact(b.end, Vector3.UP, color))
func _dir() -> float: return atan2(player_pos().z - at.z, player_pos().x - at.x)
func atk_sweep() -> float:
	mouth = 1.0; var a := _dir(); var w: float = [-1.0, 1.0].pick_random(); Audio.play("boss_charge", at); _sweep(a - w * 1.0, a + w * 1.0, 1.3, 3.0); after(4.3, func(): mouth = 0.0); return 5.0
func atk_twin() -> float:
	var a := _dir(); Audio.play("boss_charge", at); _sweep(a - 1.2, a + .12, 1.3, 2.4, 3.4); _sweep(a + 1.2, a - .12, 1.3, 2.4, 3.4); after(3.0, func(): _sweep(_dir() - .9, _dir() + .9, 1.0, 1.6, 3.4)); return 6.4
func atk_geysers() -> float:
	for i in 9 + phase * 3: after(.1 + i * .33, func(): var p := floor_under(player_pos() + player_vel() * .55 * float(i % 3 != 1) + Vector3(randfn(0, 1), 0, randfn(0, 1)) * 3.0); FX.telegraph_circle(p, 4.2, 1.05, color); beam(p + Vector3.DOWN, p + Vector3.UP * 60, 7.0, 1.05, .45, 18.0, color); after(1.05, func(): FX.explosion(p, color, 4.0); FX.shake(.25, p)))
	return 1.8 + (9 + phase * 3) * .33
func atk_lash() -> float:
	for i in 5: after(i * .7, func(): arms[(i * 3) % 7].lash(player_pos() + player_vel() * .3))
	return 4.8
func atk_fan() -> float:                            # all arms at once, like the spokes of a wheel
	var a := _dir(); Audio.play("boss_roar", at)
	for r in 2: for i in 7: after(r * 2.3 + i * .05, func(): var b := a + (i - 3 + .5 * r) * .3; arms[i].lash(at * Vector3(1, 0, 1) + Vector3(cos(b), 0, sin(b)) * 60, 1.25))
	after(4.6, func(): wave(flat(at), 32.0, 130.0)); return 5.8
func atk_comets() -> float:
	mouth = .8; var m := BossFX.mat("sun", {"scale": 2.5})
	for i in 4 + phase: after(.5 + i * .65, func(): if BossFX.alive_player(): var p := _mouth_at(); var v := (player_pos() + player_vel() * .5 - p).normalized() * (38.0 + phase * 5); giant(p, v, BossFX.ball(1.0, 20), m, 3.0, 26.0, .35, 20.0).power = .035; Audio.play("enemy_shoot", p); FX.ring(p, color, 8.0, .4, v.normalized()))
	after(3.6, func(): mouth = 0.0); return 4.4
func atk_halo() -> float:
	var n := 26 + phase * 2; var w: int = [-2, 2].pick_random(); var g: int = Game.rng.randi() % n
	for k in 9: after(.5 + k * .42, func(): var d := (player_pos() - at).normalized(); ring_shots(at + d * (size + 1), n, 19.0, 0.0, 5, g + k * w, d, 1.15, 11.0, Color(1, .6, .15) if k % 2 else Color(1, .15, .1)); Audio.play("enemy_shoot", at))
	after(2.5, func(): wave(flat(at), 30.0, 130.0)); return 5.2
func atk_glare() -> float:                          # everything in the light burns
	if pillars.filter(func(x): return x.hp > 0.0).size() < 2: raise_pillars()
	Events.announce.emit("HIDE FROM THE LIGHT", "", color); Audio.play("boss_eye", at); eye_goal = .35; FX.telegraph_circle(flat(at) + Vector3.BACK * 40, 60.0, 2.0, Color(1, .5, .1))
	after(2.0, func():
		eye_goal = 1.25; Audio.play("boss_beam", at); FX.shake(.7)
		for i in 12: var a := _dir() + (i - 5.5) * .2; beam(at, flat(at) + Vector3(cos(a) * 150, 0, sin(a) * 150), 3.0, .05, 2.5, 0.0, color, Callable(), true).snd = ""
		var tick := [0.0]
		during(2.6, func(_t, d: float):
			white = .75 if not _shaded() else .25; tick[0] -= d; FX.shake(.15)
			for x in pillars: damage_pillar(x, d * .17)
			if tick[0] <= 0.0:
				tick[0] = .5
				if BossFX.alive_player() and not _shaded(): hit_player(13.0, at)))
	after(4.8, func(): eye_goal = 1.0); return 5.6
func atk_pulsar() -> float:                         # a lighthouse in the middle: jump the low beams, slide under the high ones
	goal = Vector3(0, 9, 0); pace = 2.2; var w: float = [-1.0, 1.0].pick_random(); FX.telegraph_circle(Vector3.ZERO, 12.0, 1.3, color)
	for i in 4: beam(Vector3.ZERO, Vector3.ONE, 1.5, 1.6, 6.0, 20.0, Color(.6, .85, 1) if i % 2 else color, func(t: float) -> Array: var a := TAU * i / 4.0 + w * (maxf(t, 0.0) * .55 + pow(maxf(t, 0.0), 2.0) * .07); var y := 1.0 if i % 2 == 0 else 3.4; return [at * Vector3(1, 0, 1) + Vector3(0, y, 0), at * Vector3(1, 0, 1) + Vector3(cos(a) * 80, y, sin(a) * 80)]).snd = "boss_beam" if i == 0 else ""
	for k in 4: after(2.2 + k * 1.3, func(): ring_shots(at, 24, 15.0, k * .13, 4, k * 7, Vector3.UP, -.22, 10.0, Color(.6, .85, 1)))
	after(7.8, func(): goal = Vector3(0, 30, -42); pace = 1.5); return 8.6
func atk_dive() -> float:
	for r in 4:
		after(r * 1.5, func(): var p := floor_under(player_pos() + player_vel() * .3).limit_length(56); set_meta("to", p); goal = at + Vector3.UP * 7; pace = 4.0; FX.telegraph_circle(p, 10.5, .95, color); FX.telegraph_line(at, p, 6.0, .9, color); Audio.play("boss_charge", at))
		after(r * 1.5 + .85, func(): goal = (get_meta("to") as Vector3) + Vector3.UP * 7; pace = 13.0)
		after(r * 1.5 + 1.05, func(): slam(get_meta("to"), 10.5, 25.0); ring_shots((get_meta("to") as Vector3) + Vector3.UP * 1.3, 18, 17.0, r * .2, 3, r * 5))
	after(6.4, func(): goal = Vector3(0, 30, -42); pace = 1.6); return 7.2

# ---- phases ----
func begin_shift(p: int) -> float:
	mouth = 1.0
	for a in arms: a.calm()
	if p == 1:
		after(1.2, func(): FX.shatter(at + Vector3.BACK * size, Color(1, .6, .1), 16.0); FX.explosion(at + pivot.global_basis.z, color, 20.0); Audio.play("glass", at); melt(upper, 1.3); melt(lower, 1.0); melt(rays, 2.2, .4); create_tween().tween_property(visage, "scale", Vector3.ONE * 1.5, 1.3))
		after(2.4, func(): eye_goal = 1.0; m_sun.set_shader_parameter("anger", 1.0); Audio.play("boss_eye", at); Audio.play("boss_roar", at); FX.distort(at, 60, 1.0); FX.shake(.9); raise_pillars())
		return 4.2
	visage.hide(); rays.hide(); nova = true; nova_t = 0.0; tries = 0; eye_goal = 0.0; goal = Vector3(0, 30, 0); pace = 1.4; size_goal = 23.0; see = .6; core.show(); core_hook.enable(true); sun.enable(false); eye_part.enable(false); raise_pillars()
	Events.announce.emit("SUPERNOVA", "GRAPPLE INTO THE CORE", Color(.7, .9, 1)); return 60.0
func _nova(delta: float) -> void:                   # 9 seconds to reach the core, else it bursts
	nova_t += delta; var k := clampf(nova_t / 9.0, 0, 1); core.set_i("charge", k); size_goal = 23.0 + 5.0 * k; white = maxf(white, k * .25); FX.shake(.1 + k * .25); see = .6 + .25 * sin(nova_t * 6.0)
	if int(nova_t) != int(nova_t - delta): FX.ring(at, Color(.7, .9, 1), 20 + 8 * nova_t, .7); Audio.play("boss_charge", at, .8 + k * .6)
	if not BossFX.alive_player(): return
	var d := player_pos().distance_to(at)
	if d < size and d > 7.0: Game.player.impulse((at - player_pos()).normalized() * 60.0 * delta)
	if d < 7.5: _dive_done(); return
	if nova_t >= 9.0:
		tries += 1; nova_t = 0.0; FX.flash(Color(1, .8, .5), 1.0, .8); white = 1.3; FX.explosion(at, color, 30.0); FX.ring(at, color, 120.0, 1.2); FX.sphere(at, color, 90, .8); Audio.play("explode_big", at); wave(Vector3.ZERO, 34.0, 90.0)
		if not _shaded(): hit_player(30.0, at)
		for x in pillars: damage_pillar(x, .6)
		if tries >= 2: _dive_done()
func _dive_done() -> void:
	nova = false; mode_t = 0.0; mode_len = 3.2; core_hook.enable(false); core.hide(); see = 0.0; Game.player.invuln = 2.0; Game.player.launch((flat(player_pos() - at).normalized() if flat(player_pos() - at).length() > .5 else Vector3.BACK) * 26 + Vector3.UP * 16); Style.add(250.0, "STAR DIVER"); FX.flash(Color.WHITE, .9, .6); Game.slow("boss", .2, .7); FX.explosion(at, Color(.7, .9, 1), 26.0); FX.sphere(at, color, 80, .9); Audio.play("explode_big", at); Audio.play("boss_hurt", at); FX.distort(at, 80, 1.2)
	color = Color(.55, .8, 1); size_goal = 8.0; m_sun.set_shader_parameter("dwarf", 1.0); m_cor.set_shader_parameter("col", Color(.35, .6, 1)); m_cor.set_shader_parameter("power", 1.7); lamp.light_color = Color(.5, .7, 1); m_arm.set_shader_parameter("col_a", Color(.5, .8, 1)); m_arm.set_shader_parameter("col_b", Color(.15, .1, 1)); heat.set_shader_parameter("col", Color(.2, .35, 1)); goal = Vector3(0, 30, -42); drop_health(3)
	after(1.6, func(): eye_goal = 1.2; Audio.play("boss_eye", at))
func cancel() -> void: super(); nova = false; pace = 1.4; goal = Vector3(0, 30, -46 if phase < 2 else -42)
func end_shift(p: int) -> void:
	mouth = 0.0; sun.enable(true); eye_part.enable(true)
	if p == 2: sun.mult = 1.0
func death(t: float, _d: float) -> void:
	goal = Vector3(0, 30, -24); eye_goal = 1.4; size_goal = 8.0 + 22.0 * inout(t / 4.2) if t < 4.3 else 1.0; white = t / 5.0 * .7; burn = 1.0
	for a in arms: a.thick = maxf(.1, a.thick - _d * .6)
	if t > 4.3: pace = 2.0; size = lerpf(size, 1.0, .12)
func burst() -> void:
	mode = "blown"; eye_goal = 0.0; burn = 0.0; size_goal = .1; melt(sun.mesh, .5)
	for a in arms: a.hide()
	for i in 4: FX.sphere(at, [Color(1, .6, .2), Color(.6, .8, 1)][i % 2], 40 + i * 30.0, .8 + i * .3)
	create_tween().tween_method(func(x: float): m_cor.set_shader_parameter("power", x), 4.0, 0.0, 1.6)
	for x in pillars: x.goal = -40.0
