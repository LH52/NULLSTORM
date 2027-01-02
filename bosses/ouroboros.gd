extends Boss
## Sector 0. A serpent of neon: circles, dives through the floor, can be ridden and grappled. Plates break off and show soft flesh.
## Phase 2: three snakes that form rings full of lasers. Phase 3: one flayed, burning ring around the whole arena.
const N := 42
var main: SerpentParts.Snake
var kids: Array = []                 ## the two extra heads of phase 2
var snakes: Array = []
var m_armor: ShaderMaterial
var m_flesh: ShaderMaterial
var hooks: Array = []
var orbit_a := 0.0
var orbit_r := 44.0
var orbit_h := 11.0
var naked := 0
func _init() -> void: sector = 0; color = Color(0, .9, 1); enter_time = 5.0; death_time = 4.6
func build() -> void:
	m_armor = BossFX.mat("armor", {"col_a": Color(0, .85, 1), "col_b": Color(1, 0, .55), "base": Color(.035, .03, .075)}); m_flesh = BossFX.mat("armor", {"col_a": Color(1, .05, .5), "col_b": Color(1, .25, .1), "base": Color(.08, .01, .05), "glow": 1.1})
	var m_throat := BossFX.mat("plasma", {"col_a": Color(1, .35, .1), "col_b": Color(1, 0, .5), "scale": .8})
	main = SerpentParts.make(self, N, 1.3, [m_armor, m_flesh, m_throat]); snakes = [main]
	for i in N:
		main.segs[i].armor = max_hp * 0.013; main.segs[i].mult = .7
		if i % 6 == 2: hooks.append(hook(main.segs[i], Vector3(0, 5.0, 0)))
	for k in 2:
		var s := SerpentParts.make(self, 0, .95, [m_armor, m_flesh, m_throat]); kids.append(s); s.head.enable(false); s.throat.enable(false); s.head.hide(); s.throat.hide(); s.head.position.y = -300; s.throat.position.y = -300
	main.start(Vector3(0, -38, -34), Vector3.UP); main.speed = 24.0; main.goal = func(_d): return Vector3(0, 60, -36)
	main.step(0.001)
func entrance(t: float, _delta: float) -> void:
	main.open = 1.0 if t > 1.5 and t < 4.0 else 0.0; FX.shake(.12)
	if t > 1.0 and not has_meta("roar"): set_meta("roar", true); Audio.play("boss_roar", Vector3(0, 10, -34)); main.speed = 38.0; main.turn = 2.2
	if t > 2.7: main.goal = _orbit(0)
func _orbit(k: int) -> Callable:       ## round the arena, in and out of the floor
	return func(_d: float) -> Vector3:
		var s: SerpentParts.Snake = snakes[k] if k < snakes.size() else main; var a := atan2(s.pos.z, s.pos.x)
		if k > 0: s.speed = 30.0 * (1.0 + clampf(angle_difference(a, atan2(main.pos.z, main.pos.x) + k * TAU / 3.0), -.6, .6))      # three snakes keep their distance: one broken ring
		a += .5; return Vector3(cos(a) * orbit_r, orbit_h + 4.5 * sin(a * 2.0 + clock * .25), sin(a) * orbit_r)
func settle() -> void:
	for k in snakes.size(): var s: SerpentParts.Snake = snakes[k]; s.open = 0.0; if s.ring.is_empty(): s.speed = 30.0; s.turn = 1.9; s.goal = _orbit(k)
func tire(on: bool) -> void:                      # lays its head down in front of you, mouth open
	if not on: main.open = 0.0; if phase == 2: _great_ring()
	if not on: return
	main.to_trail(); main.open = 1.0; main.turn = 3.4; var side := flat(main.pos - player_pos()).normalized(); var at := (floor_under(player_pos()) + side * 21.0).limit_length(48.0) + Vector3.UP * 6.5; var down := [false]
	main.goal = func(_d): var l := main.pos.distance_to(at); down[0] = down[0] or l < 5.0; main.speed = .3 if down[0] else clampf(l * 1.3, 6.0, 34.0); return player_pos() if down[0] else at
func animate(delta: float) -> void:
	for s in snakes: if s.segs or s.head.alive: s.step(delta)
	if dead: return
	for s in snakes:
		if s.head.alive and BossFX.alive_player() and mode == "fight" and opening <= 0.0 and Game.player.can_be_hit() and Game.player.center().distance_to(s.head.global_position - s.head.global_basis.z * 3.0) < 4.3 * s.big + .6:
			hit_player(22.0, s.head.global_position); Game.player.impulse(s.dir * 22.0 + Game.up * 8.0)
	core_pos = main.head.global_position

# ---- damage: plates break ----
func part_hit(p: BossPart, hit: Hit) -> void:
	if p.armor <= 0.0: return
	p.armor -= hit.damage; p.set_i("charge", 1.0 - p.armor / (max_hp * .013))
	if p.armor <= 0.0: strip(p); Style.add(40.0, "PLATE BROKEN"); drop_health(1)
func strip(p: BossPart, quiet := false) -> void:
	if p.has_meta("naked"): return
	p.set_meta("naked", true); p.armor = 0.0; p.mult = 1.0; p.weak(1.6); naked += 1; melt(p.mesh, .35)
	FX.explosion(p.global_position, color, 3.5 if quiet else 6.0); Audio.play("glass", p.global_position)
	if not quiet:
		for i in 8: bullet(p.global_position, Vector3(randfn(0, 1), randf_range(.2, 1.2), randfn(0, 1)).normalized() * 12.0, 8.0, Color(0, .9, 1), "shard", 2.2).drop = 10.0

# ---- attacks ----
func rounds() -> Array:
	return [[["lunge", "spines", "lunge"], ["breath", "lunge", "coil"]], [["volley", "gates"], ["spines", "volley", "gates"]], [["web", "noose", "lunge"], ["breath", "web", "spines", "lunge"]]][phase]
func texts() -> Dictionary: return {"lunge": ["LUNGE", "GET OUT OF THE CIRCLE"], "spines": ["SPINES", "WATCH THE BODY, FIND THE GAPS"], "breath": ["BREATH", "JUMP THE BEAM"], "coil": ["COIL", "OUT OVER ITS BACK"], "gates": ["GATES", "STAY BETWEEN THE LASERS"], "volley": ["THREE LUNGES", "KEEP MOVING"], "web": ["WEB", "JUMP THE LASERS"], "noose": ["NOOSE", "JUMP THE WAVES"]}
func atk_lunge() -> float:
	_lunge(main, 0.0)
	if phase == 2: after(4.4, _lunge.bind(main, 0.0)); return 9.0
	return 5.2
func _lunge(s: SerpentParts.Snake, delay: float) -> void:
	after(delay, func():
		s.to_trail(); var at := player_pos() + flat(s.pos - player_pos()).normalized() * 30.0 + Vector3.UP * 22.0; s.speed = 34.0; s.turn = 3.4; s.goal = func(_d): return at; s.open = 1.0; Audio.play("boss_charge", s.pos)
		after(1.1, func():
			var goal := floor_under(player_pos() + player_vel() * .35); s.speed = 7.0; s.turn = 9.0; s.goal = func(_d): return goal; FX.telegraph_circle(goal, 9.0, .8, color); FX.telegraph_line(s.pos, goal, 4.0, .75, color); Audio.play("boss_roar", s.pos)
			after(.75, func():
				s.speed = 78.0; s.turn = 1.2; s.goal = func(_d): return goal + (goal - s.pos).normalized() * 60.0
				_until_floor(s, func(): slam(floor_under(s.pos), 9.0); s.open = 0.0; s.speed = 40.0; s.turn = 1.9; after(.35, func(): s.speed = 32.0; s.goal = _orbit(snakes.find(s)))))))
func _until_floor(s: SerpentParts.Snake, fn: Callable) -> void:
	var box := [false]; during(2.0, func(_t, _d):
		if not box[0] and s.pos.y < 1.0: box[0] = true; fn.call(), func():
			if not box[0] and not dead and mode == "fight": s.open = 0.0; s.speed = 32.0; s.turn = 1.9; s.goal = _orbit(snakes.find(s)))
func atk_spines() -> float:                       # a wave of bolts runs down the body
	Audio.play("boss_charge", main.pos)
	for s in snakes:
		for i in s.segs.size():
			if i % 2 == (1 if phase == 2 else 0): continue
			var p: BossPart = s.segs[i]; after(.25 + i * .07, func(): p.set_i("charge", 1.6))
			after(.9 + i * .07, func():
				p.set_i("charge", 0.0)
				if p.global_position.y > .5: ring_shots(p.global_position, 9, 17.0, i * .35, 2, i, -p.global_basis.z, 0.0, 10.0, Color(1, .1, .6), "bolt"); Audio.play("enemy_shoot", p.global_position, 1.0, -6.0))
	return 1.6 + main.segs.size() * .07
func atk_breath() -> float:                       # hovers and sweeps a beam across the arena
	var s := main; s.to_trail(); var side := flat(s.pos).normalized(); var at := side * 46.0 + Vector3.UP * 15.0; s.speed = 36.0; s.turn = 3.0; s.goal = func(_d): return at
	after(1.0, func():
		s.speed = 2.5; s.turn = 6.0; s.open = 1.0; var mid := atan2(player_pos().z - s.pos.z, player_pos().x - s.pos.x); var w: float = [-1.0, 1.0].pick_random(); var from := mid - w * 1.0; Audio.play("boss_charge", s.pos)
		var line := func(t: float) -> Array:
			var a := from + w * 2.1 * inout(clampf(t, 0, 2.6) / 2.6); var m := s.head.global_position + s.dir * 7.0; return [m, Vector3(m.x + cos(a) * 110.0, lerpf(-14.0, -3.0, .5 + .5 * sin(t * 3.0)), m.z + sin(a) * 110.0)]
		s.goal = func(_d): return line.call(0.0 if b_box[0] == null or not is_instance_valid(b_box[0]) else b_box[0].t - 1.0)[1]
		b_box[0] = beam(s.pos, s.pos, 2.6, 1.0, 2.6, 22.0, Color(1, .15, .5), line); b_box[0].snd = "boss_beam"
		after(3.7, func(): s.open = 0.0; s.speed = 32.0; s.turn = 1.9; s.goal = _orbit(0)))
	return 5.6
var b_box := [null]
func atk_coil() -> float:                         # wraps the player: get out over the back, or ride it
	var s := main; var c := floor_under(player_pos()); var a := [atan2(s.pos.z - c.z, s.pos.x - c.x)]; s.speed = 48.0; s.turn = 4.0; FX.telegraph_circle(c, 17.0, 1.2, Color(1, .1, .6))
	s.goal = func(d: float) -> Vector3: a[0] = atan2(s.pos.z - c.z, s.pos.x - c.x) + .5; return c + Vector3(cos(a[0]) * 17.0, 2.6 + 5.5 * clampf((clock - t0[0]) / 5.0, 0, 1), sin(a[0]) * 17.0)
	t0[0] = clock
	for k in 9: after(1.6 + k * .42, func():
		for i in range(k % 3, N, 3):
			var p: BossPart = s.segs[i]
			if p.global_position.distance_to(c) < 24.0: bullet(p.global_position, (c + Vector3(randfn(0, 3), 1.2, randfn(0, 3)) - p.global_position).normalized() * 13.0, 9.0, Color(1, .1, .6)))
	after(5.6, func(): s.speed = 32.0; s.turn = 1.9; s.goal = _orbit(0))
	return 6.4
var t0 := [0.0]
func atk_gates() -> float:                        # each snake bites its tail; the ring is full of rotating lasers and crosses the arena
	var n := snakes.size()
	for k in n:
		var s: SerpentParts.Snake = snakes[k]; var ang := atan2(s.pos.z, s.pos.x) if k == 0 else atan2(snakes[0].pos.z, snakes[0].pos.x) + k * TAU / 3.0; var d := Vector3(cos(ang), 0, sin(ang)); var r := (s.segs.size() + 1) * 5.9 * .5 / PI + 4.0
		after(k * 1.5, func():
			s.to_ring(d * 62.0 + Vector3.UP * (r - 3.0), d, r, 1.1 * (1 if k % 2 else -1)); Audio.play("boss_charge", d * 60.0)
			var spokes := 4 + phase
			for i in spokes:
				var path := func(_t: float) -> Array:
					if s.ring.is_empty(): return [Vector3(0, -200, 0), Vector3(0, -201, 0)]
					var b := BossFX.along(Vector3.ZERO, d); var a: float = -s.ring.a * .55 + TAU * i / spokes; return [s.ring.at, s.ring.at + (b.x * cos(a) + b.z * sin(a)) * (r - 1.0)]
				beam(Vector3.ZERO, Vector3.ONE, .9, 1.5, 5.6, 18.0, Color(1, .1, .55), path).snd = "boss_laser" if i == 0 else ""
			during(7.0, func(t: float, _dl: float): if not s.ring.is_empty(): s.ring.at = d * (62.0 - 124.0 * inout(maxf(0.0, t - 1.3) / 5.6)) + Vector3.UP * (r - 3.0), func(): if not dead: s.to_trail(); s.speed = 30.0; s.goal = _orbit(k)))
	return 7.5 + n * 1.2
func atk_volley() -> float:
	for k in snakes.size(): _lunge(snakes[k], k * 1.5)
	return 7.8
func atk_web() -> float:                          # lasers between the segments of the great ring
	if main.ring.is_empty(): _great_ring()
	for w in 3:
		after(.9 + w * 2.3, func():
			for i in 5:
				var p: BossPart = main.segs[(i * 8 + w * 3) % main.segs.size()]; var q: BossPart = main.segs[(i * 8 + w * 3 + 15 + w * 2) % main.segs.size()]
				beam(p.global_position, q.global_position, 1.0, 1.0, 1.25, 16.0, Color(1, .2, .5), func(_t): return [Vector3(p.global_position.x, 1.3 + .6 * (i % 2), p.global_position.z), Vector3(q.global_position.x, 1.3 + .6 * (i % 2), q.global_position.z)]))
	return 8.2
func atk_noose() -> float:                        # the ring closes in
	if main.ring.is_empty(): _great_ring()
	during(6.5, func(t: float, _d): if not main.ring.is_empty(): main.ring.r = 52.0 - 30.0 * sin(clampf((t - .8) / 5.7, 0, 1) * PI); main.ring.spin = .35 + 1.1 * sin(t / 6.5 * PI))
	for k in 4: after(1.2 + k * 1.2, func(): var a := randf() * TAU; wave(Vector3.ZERO, 20.0, main.ring.get("r", 50.0), 16.0, a, .35, true); Audio.play("boss_slam"))
	for k in 12: after(1.0 + k * .42, func(): for i in range(k % 4, N, 4): var p: BossPart = main.segs[i]; bullet(p.global_position, (Vector3(0, 1.3, 0) - p.global_position).normalized().rotated(Vector3.UP, .25 * (1 if k % 2 else -1)) * 15.0, 9.0, Color(1, .35, .1)))
	return 7.4
func _great_ring() -> void: main.to_ring(Vector3(0, 7, 0), Vector3.UP, 52.0, .35)

# ---- phases ----
func begin_shift(p: int) -> float:
	for s in snakes: s.to_trail()
	if p == 1:        # the body tears into three
		main.goal = func(_d): return Vector3(0, 70, 0)
		main.speed = 30.0; main.open = 1.0; FX.shake(.6)
		after(1.5, func():
			for k in 2:
				var cut := [14, 28][k] as int; var s: SerpentParts.Snake = kids[k]; s.segs.assign(main.segs.slice(cut, cut + 14)); var at: Vector3 = s.segs[0].global_position; FX.explosion(at, color, 14.0); FX.shake(.8, at); Audio.play("explode_big", at); FX.lightning(at, main.pos, color, .5)
				s.spacing = main.spacing; s.start(at, Vector3.UP if at.y < 0 else s.segs[0].global_basis.z * -1.0); s.trail = _rest(s.segs); s.pos = at + s.dir * 2.0; s.head.show(); s.throat.show(); s.head.global_position = at; s.head.enable(true); s.throat.enable(true); s.head.reset_physics_interpolation(); s.snap = 4.0; s.speed = 30.0; s.open = 1.0; snakes.append(s); s.goal = _orbit(k + 1)
			main.segs = main.segs.slice(0, 14); main.goal = _orbit(0))
		after(3.2, func(): for s in snakes: s.open = 0.0)
		return 4.2
	# phase 3: one body again, without armor, a ring around the world
	for k in 2:
		var s: SerpentParts.Snake = kids[k]; s.goal = func(_d): return Vector3(0, 8, 0)
	after(1.2, func():
		for k in 2:
			var s: SerpentParts.Snake = kids[k]; main.segs.append_array(s.segs); s.segs = []; s.head.enable(false); s.throat.enable(false); melt(s.head.mesh, .5); melt(s.throat.mesh, .5); var j: Node3D = s.jaw; get_tree().create_timer(.5, false).timeout.connect(j.hide); FX.explosion(s.head.global_position, color, 12.0)
		snakes = [main]; _great_ring(); main.snap = 1.2
		for i in main.segs.size(): after(.3 + i * .05, strip.bind(main.segs[i], true)))
	after(3.4, func(): color = Color(1, .15, .45); FX.ring(Vector3.UP, color, 70.0, 1.0); Audio.play("boss_roar"); m_flesh.set_shader_parameter("glow", 1.35); m_armor.set_shader_parameter("col_a", Color(1, .1, .4)); m_armor.set_shader_parameter("col_b", Color(1, .6, .1)))
	return 4.8
func _rest(segs: Array) -> PackedVector3Array:
	var o := PackedVector3Array(); var l := segs.duplicate(); l.reverse(); o.append(l[0].global_position + l[0].global_basis.z * 40.0)
	for s in l:
		while o[-1].distance_to(s.global_position) > SerpentParts.Snake.STEP: o.append(o[-1].move_toward(s.global_position, SerpentParts.Snake.STEP))
	return o

func death(t: float, _delta: float) -> void:      # rears up over the middle and burns from tail to head
	for s in snakes: s.to_trail(); s.open = 1.0; s.speed = 20.0; s.turn = 2.5; s.goal = func(_d): return Vector3(0, 34, 0) + Vector3(cos(clock * 1.6), sin(clock * 2.0) * .4, sin(clock * 1.6)) * 12.0
	var n := int(t / death_time * 46.0)
	for s in snakes:
		for i in s.segs.size():
			if s.segs.size() - i < n * s.segs.size() / 42.0 and s.segs[i].alive:
				var p: BossPart = s.segs[i]; p.enable(false); FX.explosion(p.global_position, color, 6.0); melt(p.get_meta("flesh"), .25); melt(p.mesh, .2)
				if p.has_meta("fin"): melt(p.get_meta("fin"), .25)
func burst() -> void:
	for s in snakes:
		melt(s.head.mesh, .8); melt(s.throat.mesh, .5); var j: Node3D = s.jaw; get_tree().create_timer(.6, false).timeout.connect(j.hide)
	for h in hooks: h.enable(false)
