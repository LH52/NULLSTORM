class_name Boss extends Enemy
## Base of the five wardens: phases, attack schedule, parts, hazards, entrance and death.
## A fight has a shape that can be learned. Each phase has rounds: a fixed list of attacks, one at a time. After each attack the
## Warden goes back to its resting pose (settle). After the last one of a round it is spent (tire): it sinks down, its weak point
## lies open and hits count far more. Then it gets up and the next round begins.
## The root stays at the world origin; parts move. Attacks are timed with after() and during(), which a phase change or death cancels.
const HP := [12000.0, 30000.0, 44000.0, 115000.0, 200000.0, 700000.0, 1.1e6, 1.8e6, 2.8e6, 4.5e6]
const ORIGIN := Vector3.ZERO
const GOLD := Color(1, .82, .25)
var title := "WARDEN"
var sub := ""
var sector := 0
var phase := 0                ## 0, 1, 2
var phases_at := [0.67, 0.34] ## health fractions where the next phase starts
var mode := "enter"           ## enter, fight, shift (between phases), dying, gone
var mode_t := 0.0
var invulnerable := true
var parts: Array[BossPart] = []
var solid_rids: Array[RID] = []
var flashing := {}
var haz: Node3D
var hazards: Array = []
var tasks: Array = []         ## [time left, callable]
var ticks: Array = []         ## {t, dur, fn(t, delta), end}
const OPEN_TIME := 7.0         ## how long it is spent, the way down included
const GUARD := 0.6             ## damage that gets through while it fights
const OPEN := 1.7              ## ... and while it is spent
var busy := 1.0               ## time until the attack or the pause after it is over
var resting := false          ## in the pause between two attacks
var round_i := 0
var step := 0                 ## attacks done in this round
var opening := 0.0            ## time left in which it is spent
var opened := 0               ## how often that happened
var act := ""                 ## the attack that runs now, "" between attacks
var focus: BossPart           ## the part the player aims at
var core_pos := Vector3(0, 12, 0)
var parry_reach := 9.0
var enter_time := 4.0
var death_time := 4.2
var clock := 0.0              ## animation time
var stagger := 0.0
var beat_i := 0
var mats: Array[ShaderMaterial] = []
var _budget := 0.0
var _beat_t := 0.0
var _add_t := 8.0
var _boom := 0.0
var cling := 0.0              ## how long the player has been sitting on it
var _shake_t := 0.0           ## warning before it throws the player off
var _thrown := 0              ## it learns: less patience each time
var floor_y := 0.0           ## The Null moves the floor
var act_now := ""
var force := ""               ## tests: always this attack

# ---- for subclasses ----
func entrance(_t: float, _delta: float) -> void: pass
func animate(_delta: float) -> void: pass                 ## every physics frame, in every mode
func rounds() -> Array: return []                         ## of this phase: [[attack, ...], ...]. atk_<name>() returns how long the attack takes, all its parts included
func texts() -> Dictionary: return {}                     ## attack -> [name, what to do], shown under the health bar
func settle() -> void: pass                               ## back to the resting pose
func tire(_on: bool) -> void: pass                        ## on: sink down and show the weak point. off: get up again
func begin_shift(_p: int) -> float: return 4.0            ## start the change into phase p, returns how long it takes
func end_shift(_p: int) -> void: pass
func on_beat(_i: int) -> void: pass
func death(_t: float, _delta: float) -> void: pass
func burst() -> void: pass
func on_parried() -> void: pass
func part_hit(_p: BossPart, _hit: Hit) -> void: pass

static func hp_for(s: int) -> float:
	var i: int = s + 5 * int(Game.run.get("loop", 0) if Game.run else 0)
	return HP[mini(i, HP.size() - 1)] * pow(1.6, maxi(0, i - HP.size() + 1)) * (1.0 + 0.12 * (Game.run.get("collapse", 0) if Game.run else 0))
func _ready() -> void:
	collision_layer = 0; collision_mask = 0; motion_mode = MOTION_MODE_FLOATING; flying = true; is_boss = true; touch_damage = 0.0; knock_resist = 1.0; credits = 120 + sector * 60; active = true
	global_transform = Transform3D(); process_priority = 5
	model = Node3D.new(); add_child(model); haz = Node3D.new(); add_child(haz)
	max_hp = hp_for(sector) * Game.pace.boss; hp = max_hp; radius = 5.0; _budget = max_hp * 0.1
	Game.enemies.append(self)
	build(); reset_physics_interpolation()
	Events.beat.connect(_on_beat); Events.enemy_spawned.emit(self)
	_add_t = 9.0
	if not get_meta("silent", false): Events.announce.emit(title, sub, color)
	Audio.stinger("boss"); Audio.play("boss_roar")
func _exit_tree() -> void:
	Game.enemies.erase(self)
func center() -> Vector3: return focus.global_position if is_instance_valid(focus) and focus.alive else core_pos

var cost := 0.0               ## ms of script per physics frame, smoothed (tests)
func _physics_process(delta: float) -> void:
	if not Dev.on: _tick(delta); return
	var t := Time.get_ticks_usec(); _tick(delta); cost = lerpf(cost, (Time.get_ticks_usec() - t) / 1000.0, .02)
func _tick(delta: float) -> void:
	if Dev.args.has("bosslog") and int(age / 20.0) != int((age + delta) / 20.0): print("BOSS %s age %d phase %d hp %.2f %s pos %.0v" % [title, age, phase, hp / max_hp, mode, player_pos()])
	if mode == "gone": return
	delta *= 1.0 - (status.freeze.power if status.has("freeze") else 0.0)
	age += delta; clock += delta; mode_t += delta
	_budget = minf(_budget + delta * max_hp / (20.0 if opening > 0.0 else 60.0), max_hp * 0.08)
	_beat_t += delta
	if _beat_t > 0.6 * 120.0 / maxf(60.0, Audio.bpm) * 1.3: _on_beat(beat_i + 1)    # silence: keep the beat ourselves
	if not dead: _statuses(delta)
	match mode:
		"enter":
			entrance(mode_t, delta)
			if mode_t >= enter_time: mode = "fight"; mode_t = 0.0; invulnerable = false; busy = 0.6
		"fight":
			stagger -= delta
			if opening > 0.0:
				opening -= delta
				if opening <= 0.0: _get_up()
			else:
				busy -= delta * (0.0 if stagger > 0.0 else 1.0)
				if busy <= 0.0 and BossFX.alive_player(): _next()
			_adds(delta); _cling(delta)
		"shift":
			if mode_t >= mode_len: mode = "fight"; mode_t = 0.0; invulnerable = false; busy = 0.8; end_shift(phase)
		"dying": _dying(delta)
	if mode == "gone": return
	for x in tasks.duplicate():
		x[0] -= delta
		if x[0] <= 0.0 and x in tasks:
			tasks.erase(x); x[1].call()
	for k in ticks.duplicate():
		if not k in ticks: continue
		k.t += delta; k.fn.call(minf(k.t, k.dur), delta)
		if k.t >= k.dur:
			ticks.erase(k)
			if k.end.is_valid(): k.end.call()
	animate(delta)
	for h in hazards.duplicate():
		h.step(delta)
		if h.done: hazards.erase(h); h.queue_free()
	_pick_focus()
	if is_instance_valid(Game.player) and Game.player.dead and mode == "fight": busy = 2.0
var mode_len := 4.0
func _process(delta: float) -> void:
	if flashing.is_empty(): return
	for p in flashing.keys():
		if not is_instance_valid(p): flashing.erase(p); continue
		p.flash = maxf(0.0, p.flash - delta * 9.0); p.set_i("flash", p.flash)
		if p.flash <= 0.0: flashing.erase(p)
func set_flash(_x: float) -> void: pass
func _pick_focus() -> void:
	if not BossFX.alive_player(): focus = null; return
	var o: Vector3 = Game.player.aim_from(); var d: Vector3 = Game.player.aim_dir(); var best := -INF; focus = null
	for p in parts:
		if not p.alive or p.aim <= 0.0: continue
		var v := p.global_position - o; var l := maxf(v.length(), 0.5); var s := (v.dot(d) / l) * 2.0 + p.aim * 0.05 - l * 0.0015
		if s > best: best = s; focus = p
	if focus: radius = focus.size + 1.5

## Nobody camps on a boss: a short ride is a reward, then it glows, roars and throws you off
func _cling(delta: float) -> void:
	if not BossFX.alive_player(): return
	var on := _ridden(); cling = cling + delta * (1.0 if on.collision_layer == 1 else .7) if on else maxf(0.0, cling - delta * .7)          # next to a weak point: twice the time, the blade needs it
	if _shake_t > 0.0:
		_shake_t -= delta; on.ping() if on else null
		if int(_shake_t * 8.0) != int((_shake_t + delta) * 8.0): FX.ring(player_pos(), Color(1, .1, .05), 3.0 + _shake_t * 7.0, .25, Game.up)
		if _shake_t <= 0.0: _shake_off(on)
	elif cling > maxf(.9, 1.7 - _thrown * .2) + (2.0 if opening > 0.0 else 0.0): _shake_t = .8; Audio.play("boss_roar", player_pos(), 1.5); Events.announce.emit("", "GET OFF!", Color(1, .25, .1)); FX.shake(.5)
func _ridden() -> BossPart:                     ## the part the player stands on, or the weak point they hang on
	var c := player_pos(); var q := PhysicsRayQueryParameters3D.create(c, c - Game.up * 2.6, 1); var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r and r.collider is BossPart: return r.collider
	for p in parts: if p.alive and p.aim > .5 and p.collision_layer != 1 and p.global_position.distance_to(c) < p.size + 3.0: return p
	return null
func _shake_off(p: BossPart) -> void:
	cling = 0.0
	if p == null: return
	_thrown += 1; var c := player_pos(); var away := flat(c - p.global_position); away = away.normalized() if away.length() > .5 else Vector3(0, 0, 1)
	FX.explosion(c - Game.up, Color(1, .2, .05), 5.0); FX.ring(c, Color(1, .2, .05), 16.0, .45, Game.up); FX.distort(c, 12.0, .5); FX.shake(.9); Audio.play("boss_slam", c, 1.2)
	hit_player(22.0, p.global_position); Game.player.launch(away * 34.0 + Game.up * 17.0); cling = 0.0
	if Dev.on: print("LOG boss threw the player off")

# ---- schedule ----
func after(sec: float, fn: Callable) -> void: tasks.append([sec, fn])
func during(sec: float, fn: Callable, end := Callable()) -> void: ticks.append({"t": 0.0, "dur": sec, "fn": fn, "end": end})
func cancel() -> void:                  ## stops everything that is planned or dangerous
	tasks.clear(); var old := ticks; ticks = []
	for k in old: if k.end.is_valid(): k.end.call()
	tasks.clear(); ticks.clear()
	for h in hazards: if is_instance_valid(h): h.queue_free()
	hazards.clear(); Shots.clear_enemy()
func _attack() -> float:
	var l := score()
	if l.is_empty(): return 1.0
	act = l[mini(step, l.size() - 1)]
	if force != "" and has_method("atk_" + force): act = force
	if Dev.args.has("bosslog"): print("BOSS attack %s at %.1f" % [act, age])
	act_now = act; return call("atk_" + act)
func score() -> Array: var r := rounds(); return r[round_i % r.size()] if r else []      ## the round that runs now
func _next() -> void:                   ## attack, pause, attack, pause, ... spent
	if force == "open": _spent(); return
	if not resting: busy = _attack(); resting = true; return
	resting = false; act = ""; step += 1
	if step >= score().size() and force == "": _spent(); return
	settle(); busy = maxf(.5, 1.3 - .2 * phase) + Game.pace.rest * .6
func _spent() -> void:
	opening = OPEN_TIME; opened += 1; cling = 0.0; tire(true); Audio.play("boss_hurt", core_pos, .7); FX.ring(core_pos, GOLD, 26.0, .8, Game.up); drop_health(1)
	if opened <= 2: Events.announce.emit("IT IS SPENT", "HIT IT NOW", GOLD)
	if Dev.args.has("bosslog"): print("BOSS spent at %.1f" % age)
func _get_up() -> void:
	opening = 0.0; step = 0; round_i += 1; resting = false; tire(false); settle(); busy = 1.6 + Game.pace.rest * .5; Audio.play("boss_roar", core_pos); FX.ring(core_pos, color, 40.0, .7, Game.up)
func _on_beat(i: int) -> void:
	_beat_t = 0.0; beat_i = i
	if mode != "gone" and not dead: on_beat(i)
func bsec() -> float: return 60.0 / maxf(60.0, Audio.bpm)

# ---- damage ----
func take_hit(hit: Hit) -> float:
	if dead: return 0.0
	var p := part_at(hit.pos)
	if p: p.ping()
	if invulnerable:
		if randf() < 0.2: Audio.play("shield_hit", hit.pos, 1.0, -8.0)
		return 0.0
	var d := hit.damage
	if status.has("mark"): d *= 1.0 + status.mark.power
	if p and not hit.weak: d *= p.mult
	d *= OPEN if opening > 0.0 else 1.0 if stagger > 0.0 else GUARD
	if hit.source.begins_with("arc"): d *= 1.2                 # lightning cannot aim at weak points
	d *= 1.0 + clampf((age - 200.0) / 130.0, 0.0, 2.0)          # long fights wear the boss down, so that no build gets stuck
	# strong builds melt a boss, but never skip its show: what comes too fast counts less
	var soft := minf(d, maxf(_budget, 0.0)); _budget -= soft; d = soft + (d - soft) * 0.3
	if p: part_hit(p, hit)
	on_hurt(hit); FX.damage_number(hit.pos, d, hit.crit, hit.element)
	if randf() < 0.04: Audio.play("boss_hurt", hit.pos)
	_lose(d, hit); return d
func _lose(d: float, hit: Hit) -> void:
	var gate: float = phases_at[phase] * max_hp if phase < phases_at.size() else 0.0
	hp = maxf(hp - d, gate)
	if hp > gate: return
	if phase < phases_at.size(): next_phase()
	else: die(hit)
func next_phase() -> void:
	if dead or mode == "shift" or mode == "dying": return
	if opening > 0.0: opening = 0.0; tire(false)
	round_i = 0; step = 0; resting = false; act = ""
	cancel(); phase += 1; mode = "shift"; mode_t = 0.0; invulnerable = true; stagger = 0.0; _budget = max_hp * 0.05; hp = minf(hp, phases_at[phase - 1] * max_hp)
	Audio.play("boss_phase"); Audio.stinger("boss"); FX.shake(0.9); FX.flash(color, 0.5, 0.4); FX.glitch(0.5, 0.35); FX.distort(core_pos, 40.0, 0.8); Game.slow("boss", 0.3, 0.45)
	mode_len = begin_shift(phase); Events.boss_phase.emit(self, phase); spawn_adds(1 + phase); drop_health(3)
func part_at(pos: Vector3) -> BossPart:
	var b: BossPart = null; var bd := INF
	for p in parts:
		if not p.alive: continue
		var d := p.global_position.distance_to(pos) - p.size
		if d < bd: bd = d; b = p
	return b
## a giant shot came back
func parried(pos: Vector3, power: float) -> void:
	if dead: return
	Style.add(120.0, "RETURN TO WARDEN"); FX.explosion(pos, Color(1, .9, .3), 12.0); FX.shake(0.7); Audio.play("boss_hurt", pos); Audio.play("explode_big", pos); Game.hitstop(0.1)
	var p := part_at(pos)
	if p: p.ping()
	if invulnerable: return
	stagger = 2.2; on_parried(); var d := max_hp * power; FX.damage_number(pos, d, true); _lose(d, Hit.make(d, "parry", pos))
func hit_player(dmg: float, from: Vector3) -> void:
	if BossFX.alive_player() and Game.player.can_be_hit() and not dead: Game.player.hurt(dmg * hurt_mult(), from, title)
func hurt_mult() -> float: return minf(1.0 + (Game.enemy_damage_mult() - 1.0) * 0.4, 2.6)

# ---- death ----
func die(hit: Hit = null) -> void:
	if dead: return
	dead = true; cancel(); mode = "dying"; mode_t = 0.0; invulnerable = true; hp = 0.0; _last_hit = hit
	for e in Game.enemies.duplicate(): if is_instance_valid(e) and e != self and not e.dead: e.die()
	Game.slow("boss", 0.25, 0.9); Audio.play("boss_die"); Audio.stinger("boss"); FX.flash(Color.WHITE, 0.6, 0.5); FX.shake(1.0)
var _last_hit: Hit
func _dying(delta: float) -> void:
	if is_instance_valid(Game.player) and not Game.player.dead: Game.player.invuln = maxf(Game.player.invuln, 0.3)
	var k := clampf(mode_t / death_time, 0.0, 1.0); death(mode_t, delta); _boom -= delta
	if _boom <= 0.0 and k < 0.97:
		_boom = lerpf(0.32, 0.06, k); var l := parts.filter(func(x): return x.alive)
		if l:
			var p: BossPart = l.pick_random(); var at: Vector3 = p.global_position + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * p.size * 0.5
			FX.explosion(at, [color, Color.WHITE, Game.accent_b].pick_random(), randf_range(3, 6) + k * 4.0); FX.shake(0.25 + k * 0.3, at); Audio.play("explode_big", at, randf_range(0.8, 1.3), -6.0)
	if mode_t >= death_time:
		mode = "gone"; burst(); FX.flash(Color.WHITE, 1.0, 0.8); FX.shake(1.0); FX.distort(core_pos, 70.0, 1.2)
		for i in 5: FX.explosion(core_pos + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * 7.0, [color, Color.WHITE].pick_random(), 14.0)
		for i in 4: FX.ring(core_pos, [color, Color.WHITE][i % 2], 30.0 + i * 20.0, 0.8 + i * 0.3, Vector3(randfn(0, .4), 1, randfn(0, .4)).normalized())
		Audio.play("explode_big"); Game.slow("boss", 0.2, 0.9)
		for p in parts: p.enable(false)
		if Game.run: Game.run.kills += 1
		died.emit(self); Events.enemy_killed.emit(self, _last_hit if _last_hit else Hit.make(0, "world"))
		if is_inside_tree(): get_tree().create_timer(3.8, false).timeout.connect(queue_free)
## Dissolves one mesh over time, then hides it
func melt(m: GeometryInstance3D, time: float, delay := 0.0) -> void:
	var w := create_tween(); w.tween_method(func(x: float): m.set_instance_shader_parameter("dissolve", x), 0.0, 1.0, time).set_delay(delay); w.tween_callback(m.hide)

# ---- dangerous things ----
func beam(a: Vector3, b: Vector3, width: float, warm: float, dur: float, dmg := 18.0, col = null, path := Callable(), occlude := false) -> BossFX.Beam:
	var h := BossFX.Beam.new(); h.mesh = BossFX.tube(); h.material_override = BossFX.shared("beam"); h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; h.boss = self
	h.a = a; h.b = b; h.width = width; h.warm = warm; h.dur = dur; h.dmg = dmg; h.path = path; h.occlude = occlude; h.color = col if col != null else color
	haz.add_child(h); hazards.append(h); h.set_instance_shader_parameter("col", h.color); h.set_instance_shader_parameter("wid", width); h.step(0.0); h.reset_physics_interpolation(); return h
func wave(pos: Vector3, speed_ := 22.0, max_r := 75.0, dmg := 16.0, gap_at := 0.0, gap_w := 0.0, inward := false) -> BossFX.Wave:
	var h := BossFX.Wave.new(); h.mesh = BossFX.wall_ring(); h.material_override = BossFX.shared("wave"); h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; h.boss = self
	h.speed = speed_; h.max_r = max_r; h.dmg = dmg; h.gap_at = gap_at; h.gap_w = gap_w; h.inward = inward; h.r = max_r if inward else 1.0; h.color = color
	haz.add_child(h); h.base = pos; h.global_position = pos + Game.up * h.high * 0.95; if Game.up.y < 0.0: h.rotation.x = PI
	hazards.append(h)
	h.set_instance_shader_parameter("col", color); h.set_instance_shader_parameter("gap_at", gap_at); h.set_instance_shader_parameter("gap_w", gap_w); h.step(0.0); h.reset_physics_interpolation(); return h
## Something huge lands: explosion, wave, shake
func slam(pos: Vector3, r: float, dmg := 24.0, with_wave := true) -> void:
	FX.explosion(pos, color, r); FX.ring(pos + Vector3.UP * 0.3, color, r * 2.2); FX.shake(0.8, pos); FX.distort(pos, r * 2.0, 0.4); Audio.play("boss_slam", pos)
	if BossFX.alive_player() and Game.player.center().distance_to(pos) < r:
		hit_player(dmg, pos); Game.player.impulse(((Game.player.center() - pos).normalized() + Game.up) * 14.0)
	if with_wave: wave(Vector3(pos.x, floor_y, pos.z))
func bullet(pos: Vector3, vel: Vector3, dmg := 10.0, col = null, look := "orb", size := 1.6) -> Shot:
	var s := Shot.new(); s.pos = pos; s.vel = vel; s.damage = dmg * hurt_mult() / maxf(0.01, Game.enemy_damage_mult()); s.color = col if col != null else color; s.look = look; s.size = size; s.radius = 0.32 * size; s.life = 7.0; s.owner_node = self; return Shots.fire(s)
## n bullets around an axis. gap: this many neighbors are missing, starting at index gap_i
func ring_shots(pos: Vector3, n: int, spd: float, turn := 0.0, gap := 0, gap_i := 0, axis := Vector3.UP, rise := 0.0, dmg := 10.0, col = null, look := "orb") -> void:
	var b := BossFX.along(Vector3.ZERO, axis)
	for i in n:
		if gap > 0 and posmod(i - gap_i, n) < gap: continue
		var a := TAU * i / n + turn; bullet(pos, (b.x * cos(a) + b.z * sin(a) + b.y * rise).normalized() * spd, dmg, col, look)
func giant(pos: Vector3, vel: Vector3, mesh: Mesh, m: Material, size: float, dmg := 26.0, homing := 0.0, wave_r := 0.0) -> BossFX.Giant:
	var s := bullet(pos, vel, dmg, null, "orb", 0.5); s.trail = false; s.radius = minf(size, 2.3); s.blast = minf(size * 1.6, 7.0); s.homing = homing; s.life = 8.0
	var g := BossFX.Giant.new(); g.mesh = mesh; g.material_override = m; g.s = s; g.boss = self; g.size = size; g.wave = wave_r; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; haz.add_child(g); g.global_position = pos; hazards.append(g); return g
func hook(parent: Node3D, at := Vector3.ZERO) -> BossFX.Hook:
	var h := BossFX.Hook.new(); parent.add_child(h); h.position = at; return h

# ---- help for the player ----
func _adds(delta: float) -> void:
	_add_t -= delta
	if _add_t > 0.0: return
	_add_t = 18.0; drop_health(1)          # helpers come only with a new phase: this is a duel
func spawn_adds(n: int) -> void:
	if Dev.args.has("noadds"): return
	var l := []
	for id in EnemyDB.LIST: if EnemyDB.LIST[id].weight > 0.0 and EnemyDB.LIST[id].from <= Game.depth() and EnemyDB.LIST[id].cost <= 3 + sector: l.append(id)
	if l.is_empty() or not is_instance_valid(Game.arena): return
	for i in n:
		if Game.enemies.size() > 9: return
		var id: String = l.pick_random(); var e := EnemyDB.make(id); e.position = Game.arena.spawn_point(EnemyDB.LIST[id].kind); Game.arena.add_child.call_deferred(e); e.reset_physics_interpolation.call_deferred()
func drop_health(n: int) -> void:
	for i in n: Pickup.drop("health", Game.arena.spawn_point("ground") + Vector3.UP if i % 2 and is_instance_valid(Game.arena) else player_pos() + Vector3(randfn(0, 5), 3, randfn(0, 5)), 9.0)
func player_pos() -> Vector3: return Game.player.center() if is_instance_valid(Game.player) else Vector3(0, 1, 0)
func player_vel() -> Vector3: return Game.player.velocity if is_instance_valid(Game.player) else Vector3.ZERO
func floor_under(p: Vector3) -> Vector3: return Vector3(p.x, floor_y, p.z)
static func flat(v: Vector3) -> Vector3: return Vector3(v.x, 0, v.z)
## Moves like something heavy: speeds up and slows down, no jerk. v is the velocity, k how fast (the same feeling as 1 - exp(-k * t)). Returns [place, velocity]
static func glide(x: Vector3, v: Vector3, to: Vector3, k: float, delta: float) -> Array:
	var w := 1.7 * k; var e := 1.0 / (1.0 + w * delta + .48 * pow(w * delta, 2.0) + .235 * pow(w * delta, 3.0)); var c := x - to; var q := (v + c * w) * delta; return [to + (c + q) * e, (v - q * w) * e]
static func toward(d: Vector3) -> Basis:                   ## looks along d, also straight up or down
	if d.length() < .01: return Basis()
	d = d.normalized(); return Basis.looking_at(d, Vector3.UP if absf(d.y) < .98 else Vector3.FORWARD)
static func out(t: float) -> float: return 1.0 - pow(1.0 - clampf(t, 0, 1), 3.0)      ## ease out
static func inout(t: float) -> float: return smoothstep(0.0, 1.0, clampf(t, 0, 1))
