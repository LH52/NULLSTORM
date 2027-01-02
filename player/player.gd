class_name Player extends CharacterBody3D
## The storm in human shape. Movement, grapple, melee, focus, health. Camera and arms are in view.gd.
## The origin is at the feet. Eyes at 1.65 along Game.up. yaw is a world heading, pitch is relative to Game.up.

const RUN := 15.0                 ## m/s on the ground
const SOFT_CAP := 32.0            ## air strafing gains speed up to here (times the speed stat)
const JUMP := 13.5
const DOUBLE := 13.0
const COYOTE := 0.13
const DASH_TIME := 0.15
const DASH_SPEED := 50.0
const SLAM_SPEED := 64.0
const WALL_TIME := 1.6            ## full wall run before you start to sink
const GRAPPLE_RANGE := 60.0
const PARRY_TIME := 0.25
const STAND := 1.8
const LOW := 1.0
const BUFFER := {"jump": 0.15, "dash": 0.15, "slide": 0.12, "grapple": 0.15, "melee": 0.22, "focus": 0.1, "overdrive": 0.1, "fire": 0.0, "alt": 0.0,
	"next_weapon": 0.1, "prev_weapon": 0.1, "weapon1": 0.1, "weapon2": 0.1, "weapon3": 0.1, "weapon4": 0.1}

var stats := Stats.new()
var hp := 100.0
var shield := 0.0
var dead := false
var invuln := 0.0             ## seconds
var god := false
var camera: Camera3D
var hand: Node3D              ## weapons are children of this
var weapons: Array[Weapon] = []
var slot := 0
var focus := 1.0              ## slow-time energy 0..1
var focusing := false
var dash_charges := 2.0
var grapple_cool := 0.0       ## 0..1, 0 is ready
var wallrunning := 0          ## -1 left, 1 right
var sliding := false
var grappling := false
var yaw := 0.0
var pitch := 0.0
# more that others may read
var dashing := false
var slamming := false
var climbing := false
var grapple_hint := {}        ## what the grapple would catch now: {point, kind: "world"|"node"|"enemy", node} or empty. For the crosshair
var parrying: bool:
	get: return _parry > 0.0
var using_pad := false
var weapon: Weapon:
	get: return weapons[slot] if slot < weapons.size() else null

var view: PlayerView
var _shape: CapsuleShape3D
var _col: CollisionShape3D
var _up := Vector3.UP
var _p0 := Vector3.ZERO       ## body position before and after the last physics step: the camera glides between them
var _p1 := Vector3.ZERO
# input
var _press := {}
var _was := {}
var _wish := Vector3.ZERO
var _stick := Vector2.ZERO
# movement
var _grounded := false
var _unground := 0.0
var _coyote := 0.0
var _jumps := 1
var _jump_cut := false        ## letting go of jump makes the jump shorter
var _fall := 0.0
var _land_t := 1.0
var _air_from := 0.0
var _slide_t := 0.0
var _slide_cool := 0.0
var _slide_dir := Vector3.ZERO
var _low := false
var _dash_t := 0.0
var _dash_dir := Vector3.ZERO
var _dash_v := 0.0
var _dash_exit := 0.0
var _slam_from := Vector3.ZERO
var _slam_time := 0.0
var _slam_hits: Array = []
var _bounce_t := 0.0          ## after a slam: jump now for a super jump
var _bounce := 0.0
var _wall_n := Vector3.ZERO
var _wall_t := 0.0
var _wall_lost := 0.0
var _wall_coyote := 0.0
var _wall_block := 0.0
var _wall_last := Vector3.ZERO
var _climb := 0.6
var _stuck := 0.0
var _step_d := 0.0
var _last_plat := Vector3.ZERO
# grapple
var _g := 0                   ## 0 off, 1 the hook flies, 2 attached
var _g_kind := ""
var _g_node = null
var _g_off := Vector3.ZERO
var _g_len := 0.0
var _g_t := 0.0
var _g_fly := 0.0
var _g_blocked := 0.0
var _g_cd := 0.0
var _g_cd_max := 1.0
var hoisting := false          ## the cable pulls you through a platform, onto it
var _hoist_to := Vector3.ZERO
var _hoist_t := 0.0
# melee
var _parry := 0.0
var _punch_cool := 0.0
var _lunge_t := 0.0
var _lunge_at = null
var _strike_mult := 1.0
# life
var _shield_wait := 0.0
var _steal := 0.0             ## lifesteal left in this second
var _focus_hold := 0.0
var _safe: Array = []         ## {p, up} places with solid ground
var _safe_t := 0.0
var _rescues := 0.0
var _max_hp := 100.0
var _last_slot := 0

func _ready() -> void:
	process_mode = PROCESS_MODE_PAUSABLE
	collision_layer = 2; collision_mask = 1; floor_max_angle = deg_to_rad(50); floor_block_on_wall = false; max_slides = 6; safe_margin = 0.02
	platform_on_leave = PLATFORM_ON_LEAVE_DO_NOTHING; platform_wall_layers = 0
	_col = CollisionShape3D.new(); _shape = CapsuleShape3D.new(); _shape.radius = 0.4; _shape.height = STAND; _col.shape = _shape; _col.position.y = STAND * 0.5; add_child(_col)
	view = PlayerView.new(); view.player = self; add_child(view); camera = view.camera; hand = view.hand
	hp = stats.v("max_hp"); _max_hp = hp; dash_charges = stats.v("dashes"); _up = Game.up; _orient(); _p0 = global_position; _p1 = _p0
	for a in BUFFER: _was[a] = Input.is_action_pressed(a)
	stats.changed.connect(_stat_changed)
	Events.enemy_killed.connect(_killed); Events.mite_killed.connect(_mite_killed); Events.hit_landed.connect(_hit_landed)
	Events.overdrive_started.connect(func(): dash_charges = stats.v("dashes"); focus = 1.0; view.pulse(1.0))
func _exit_tree() -> void:
	Game.unslow("focus")
func _notification(w: int) -> void:
	if w == NOTIFICATION_UNPAUSED:            # keys held in a menu are not fresh presses
		for a in BUFFER: _was[a] = Input.is_action_pressed(a)
		_press.clear()
func _stat_changed(k: String) -> void:
	if k == "max_hp":
		var m := stats.v("max_hp")
		if m > _max_hp and not dead: hp += m - _max_hp
		_max_hp = m; hp = minf(hp, m)
	elif k == "dashes": dash_charges = stats.v("dashes")

# ---------------------------------------------------------------- what others call
func center() -> Vector3: return global_position + _up * (0.5 if _low else 0.95)
func aim_from() -> Vector3: return view.eye
func aim_dir() -> Vector3: return flat_forward() * cos(pitch) + _up * sin(pitch)
func flat_forward() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func flat_right() -> Vector3: return flat_forward().cross(_up)
func speed() -> float: return velocity.length()
func on_ground() -> bool: return _grounded
func can_be_hit() -> bool: return not dead and invuln <= 0.0
func hurt(amount: float, from_pos: Vector3, source := "") -> void:
	if dead or god: return
	if _parry > 0.0 and source != "THE VOID" and _late_parry(amount, from_pos): return
	if invuln > 0.0: return
	amount *= stats.v("damage_taken") * 100.0 / (100.0 + maxf(-50.0, stats.v("armor")))
	if amount <= 0.0: return
	var top := stats.v("max_hp")
	if hp < top * 0.3: amount *= 0.7                                  # mercy when it is close
	invuln = 0.35; _shield_wait = 4.0; var total := amount
	if shield > 0.0:
		var a := minf(shield, amount); shield -= a; amount -= a
		if shield <= 0.0: Audio.play("shield_break"); FX.sphere(center(), Color(0.3, 0.8, 1), 2.5); Shots.clear_enemy(center(), 4.0)
	if amount >= hp and hp > top * 0.35: amount = hp - 1.0            # never from healthy to dead in one hit
	hp -= amount
	Audio.play("hurt", null, randf_range(0.94, 1.06)); view.hurt_kick(from_pos, clampf(total / 25.0, 0.3, 1.4)); FX.shake(clampf(total / 40.0, 0.15, 0.7))
	Events.player_hurt.emit(total, from_pos)
	if hp <= 0.0:
		if stats.v("revives") >= 1.0: _revive()
		else: _die(source if source != "" else _blame(from_pos))
func _blame(p: Vector3) -> String:
	var e = Combat.nearest_enemy(p, 12.0)
	return str(e.id).replace("_", " ").to_upper() if e and e.id != "" else "THE NULL"
func _die(who: String) -> void:
	hp = 0.0; dead = true; _release(); _stop_focus(); sliding = false; slamming = false; dashing = false; wallrunning = 0
	if Game.run: Game.run.killed_by = who
	Events.player_died.emit()
func _revive() -> void:
	stats.add("revives", -1.0); hp = stats.v("max_hp") * 0.5; shield = stats.v("shield_max"); invuln = 2.5; focus = 1.0; dash_charges = stats.v("dashes")
	var h := Hit.make(450.0, "upgrade:revive", center(), _up); h.knock = 45.0; h.depth = 1; h.can_crit = false
	Combat.blast(center(), 18.0, h, 0.4); Shots.clear_enemy(center(), 40.0)
	FX.explosion(center(), Game.accent_a, 14.0); FX.ring(global_position, Color.WHITE, 24.0, 0.9, _up); FX.distort(center(), 16.0, 0.8); FX.flash(Color.WHITE, 0.8, 0.5); FX.glitch(0.9, 0.5); FX.shake(1.0)
	Audio.play("revive"); Game.slow("revive", 0.2, 0.7); launch(_up * 17.0); view.pulse(1.5)
	Events.announce.emit("NOT YET", "The storm refuses to die.", Game.accent_a)
func heal(amount: float) -> void:
	if dead or amount <= 0.0: return
	var a := minf(stats.v("max_hp") - hp, amount * stats.v("heal_mult"))
	if a <= 0.05: return
	hp += a
	if a >= 3.0: Audio.play("heal", null, 1.0, -4.0)
	Events.player_healed.emit(a)
func launch(v: Vector3) -> void:                 ## jump pads, explosions: sets velocity
	_cancel(); velocity = v; _leave_ground(0.12); _jumps = int(stats.v("air_jumps")); _jump_cut = false
	if v.dot(_up) > 8.0: Events.player_jumped.emit("pad"); view.dip(-0.5)
func impulse(v: Vector3) -> void:
	velocity += v
	if v.dot(_up) > 2.0: _leave_ground(0.1)
func recoil(kick: float) -> void: view.recoil(kick)
func add_shake(offset: Vector3, rot: Vector3) -> void: view.add_shake(offset, rot)      ## camera space, call each frame: summed, then forgotten
func teleport(x: Transform3D) -> void:
	_cancel(); _release(); _set_low(false); _up = Game.up; up_direction = _up
	global_position = x.origin; yaw = x.basis.get_euler().y; pitch = 0.0; velocity = Vector3.ZERO; _leave_ground(0.03); _fall = 0.0
	_orient(); reset_physics_interpolation(); _p0 = x.origin; _p1 = x.origin; _safe.clear(); view.snap(); force_update_transform()
func give_weapon(id: String) -> Weapon:          ## new weapon (max 4), or a level up when already owned
	for w in weapons:
		if w.id == id: w.level = mini(5, w.level + 1); return w
	var w := WeaponDB.make(id); w.player = self; hand.add_child(w); weapons.append(w); select(weapons.size() - 1); return w
func select(i: int) -> void:
	if i < 0 or i >= weapons.size(): return
	var old := weapon
	if i != slot: _last_slot = slot
	slot = i
	for k in weapons.size(): weapons[k].visible = k == i
	if old != weapon and old: old.unequipped()
	weapon.equipped(); view.switched()
	Events.weapon_changed.emit(weapon)

# ---------------------------------------------------------------- input
func _input(e: InputEvent) -> void:
	if not Game.playing() or dead: return
	if e is InputEventMouseMotion:
		using_pad = false
		var s: float = 0.0018 * Save.setting("sens"); var m: Vector2 = e.screen_relative * s
		look(m.x, -m.y if not Save.setting("invert_y") else m.y); return
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4): using_pad = true
	elif e is InputEventKey or e is InputEventMouseButton: using_pad = false
	if not e.is_pressed() or e.is_echo(): return
	for a in BUFFER:
		if e.is_action(a) and (not _was[a] or e is InputEventMouseButton) and e.is_action_pressed(a): _press[a] = BUFFER[a] + 0.001; _was[a] = true
func look(right: float, upward: float) -> void:      ## radians as seen on the screen, so it stays right while the camera rolls over
	var r := view.flip_roll; var x := right * cos(r) - upward * sin(r); var y := right * sin(r) + upward * cos(r)
	yaw = wrapf(yaw - x * _up.y, -PI, PI); pitch = clampf(pitch + y, -1.553, 1.553)
func _poll() -> void:                                 ## also sees Input.action_press from scripts
	for a in BUFFER:
		var d := Input.is_action_pressed(a)
		if d and not _was[a]: _press[a] = BUFFER[a] + 0.001
		_was[a] = d
func _take(a: String) -> bool:
	if not _press.has(a): return false
	_press.erase(a); return true
func _process(_delta: float) -> void:
	if Game.playing(): _poll()

# ---------------------------------------------------------------- the step
func _physics_process(delta: float) -> void:
	if Game.up != _up: _flip()
	_poll()
	if not is_equal_approx(global_position.distance_squared_to(_p1), 0.0): _p1 = global_position
	_p0 = _p1
	if dead: _dead_move(delta); _p1 = global_position; return
	if not Game.playing(): return
	var quick := 1.35 if focusing else 1.0             # in slow time you are a bit faster than the world
	var dt := delta * quick
	_timers(delta, dt); _orient()
	_stick = Input.get_vector("left", "right", "forward", "back", 0.15)
	_wish = (flat_right() * _stick.x - flat_forward() * _stick.y).limit_length(1.0)
	_actions(dt)
	_move(dt, quick)
	_grapple_step(dt)
	_melee_step(dt)
	var fire := Input.is_action_pressed("fire"); var alt := Input.is_action_pressed("alt"); var f1 := _take("fire"); var a1 := _take("alt")
	for k in weapons: k.step(dt, k == weapon, fire or f1, f1, alt or a1, a1)
	_out_of_world(delta)
	_p1 = global_position
	var real := delta / maxf(Engine.time_scale, 0.01)
	for a in _press.keys():
		_press[a] -= real
		if _press[a] <= 0.0: _press.erase(a)
	if Game.run: Game.run.top_speed = maxf(Game.run.top_speed, velocity.length())
func _timers(delta: float, dt: float) -> void:
	invuln -= delta; _unground -= dt; _slide_cool -= dt; _bounce_t -= dt; _wall_coyote -= dt; _wall_block -= dt; _land_t += dt; _rescues = maxf(0.0, _rescues - delta * 0.15)
	_steal = minf(_steal + delta * stats.v("max_hp") * 0.08, stats.v("max_hp") * 0.08)
	var n := stats.v("dashes")
	if dash_charges < n: dash_charges = minf(n, dash_charges + dt * 0.75 * stats.v("dash_recharge") * (1.5 if Style.active else 1.0))
	if _g == 0: _g_cd = maxf(0.0, _g_cd - dt)
	grapple_cool = 1.0 if _g > 0 else clampf(_g_cd / _g_cd_max, 0.0, 1.0)
	var regen := stats.v("regen")
	if regen != 0.0: hp = clampf(hp + regen * delta, 1.0, stats.v("max_hp"))
	_shield_wait -= delta; var sm := stats.v("shield_max")
	if shield > sm: shield = maxf(sm, shield - delta * 10.0)
	elif _shield_wait <= 0.0 and shield < sm: shield = minf(sm, shield + delta * maxf(12.0, sm * 0.4))
	_focus_step(delta / maxf(Engine.time_scale, 0.01))
func _focus_step(real: float) -> void:
	real = minf(real, 0.1)
	if _take("focus"):
		if focusing: _stop_focus()
		elif focus > 0.1:
			focusing = true; _focus_hold = 0.0; Game.slow("focus", 0.3);
			Audio.play("focus_on"); Events.focus_changed.emit(true); FX.ring(center(), Color(0.6, 0.4, 1), 12.0, 0.5, aim_dir()); view.pulse(0.6)
	if focusing:
		focus -= real * 0.22 * stats.v("focus_drain") / maxf(0.1, stats.v("focus_max"))
		if Input.is_action_pressed("focus"): _focus_hold += real
		elif _focus_hold > 0.28: _stop_focus()                       # held: ends on release. A tap: stays on until the next tap
		else: _focus_hold = 0.0
		if focus <= 0.0: focus = 0.0; _stop_focus()
	else: focus = minf(1.0, focus + real * 0.03 * stats.v("focus_gain"))
func _stop_focus() -> void:
	if not focusing: return
	focusing = false; Game.unslow("focus"); Audio.play("focus_off"); Events.focus_changed.emit(false)
func gain_focus(x: float) -> void: focus = minf(1.0, focus + x * stats.v("focus_gain"))

func _actions(_dt: float) -> void:
	if _take("overdrive"): Style.overdrive()
	for i in 4:
		if _take("weapon%d" % (i + 1)): select(i if i != slot else _last_slot)          # the same key again: back to the last weapon
	if weapons.size() > 1:
		if _take("next_weapon"): select((slot + 1) % weapons.size())
		if _take("prev_weapon"): select(posmod(slot - 1, weapons.size()))
	if hoisting: return
	if _press.has("dash") and dash_charges >= 1.0 and not dashing: _take("dash"); _dash()
	if _press.has("jump"): _try_jump()
	if _press.has("slide") and not dashing: _low_key()

# ---------------------------------------------------------------- movement
func _flat(v: Vector3) -> Vector3: return v - _up * v.dot(_up)
func _turned(h: Vector3, to: Vector3, most: float) -> Vector3:
	if h.length_squared() < 0.0001 or to.length_squared() < 0.0001: return h
	return h.rotated(_up, clampf(h.signed_angle_to(to, _up), -most, most))
func _orient() -> void:
	var f := flat_forward(); global_basis = Basis(f.cross(_up), _up, -f); up_direction = _up
func _run() -> float: return RUN * Game.pace.move * stats.v("speed") * (1.12 if Style.active else 1.0)
func _cap() -> float: return SOFT_CAP * Game.pace.move * stats.v("speed") * (1.12 if Style.active else 1.0)
func _leave_ground(t := 0.08) -> void: _unground = t; _grounded = false; _coyote = 0.0
func _cancel() -> void:
	if hoisting: _hoist_end(true)
	dashing = false; slamming = false; climbing = false; _lunge_t = 0.0; _stop_wall(); _stop_slide()
func _shift(d: Vector3) -> void:                       ## moves the body at once; the camera follows smoothly
	global_position += d; _p0 += d; view.glide(-d)
func _flip() -> void:
	var old := _up; var h := LOW if _low else STAND
	_up = Game.up; _cancel(); _leave_ground(0.1)
	_shift(old * h); pitch = -pitch; _orient(); reset_physics_interpolation()
	view.flipped(); _jumps = int(stats.v("air_jumps")); _safe_t = 0.0
func _set_low(on: bool) -> void:
	if on == _low: return
	if not on and test_move(global_transform, _up * (STAND - LOW)): return       # no room to stand
	_low = on; _shape.height = LOW if on else STAND; _col.position.y = _shape.height * 0.5

func _move(dt: float, quick: float) -> void:
	var ground := is_on_floor() and _unground <= 0.0
	if ground and not _grounded: _grounded = true; _landed()
	elif not ground and _grounded: _grounded = false; _air_from = global_position.dot(_up)
	if _grounded:
		_coyote = COYOTE; _jumps = int(stats.v("air_jumps")); _climb = 0.6; _wall_last = Vector3.ZERO; _last_plat = get_platform_velocity()
	else: _coyote -= dt
	if _low and not sliding: _set_low(false)
	if hoisting: _hoist_step(dt)
	elif dashing: _dash_step(dt)
	elif slamming: _slam_step(dt)
	elif _lunge_t > 0.0: _lunge_step(dt)
	elif _g == 2 and _g_kind != "yank": _swing(dt)
	elif _grounded: _ground(dt)
	elif not _wall(dt): _air(dt)
	_step_body(dt, quick)
func _ground(dt: float) -> void:
	var n := _floor_n(); var sp := velocity.length(); var h := _flat(velocity)
	h = h.normalized() * sp if h.length() > 0.01 else Vector3.ZERO
	var run := _run()
	if sliding:
		_slide_t += dt
		var down := (-_up).slide(n); var dir := _slide_dir.slide(n).normalized()
		sp = h.length() + dir.dot(down) * 44.0 * dt                                   # slopes speed you up
		if _slide_t > 0.35: sp -= (4.0 + minf(_slide_t, 2.0) * 5.0) * dt * clampf(n.dot(_up) * 8.0 - 6.9, 0.0, 1.0)
		_slide_dir = _turned(_slide_dir, _wish if _wish.length() > 0.3 else flat_forward(), 2.4 * dt).normalized(); h = _slide_dir * maxf(sp, 0.0)
		if (sp < 7.5 and not _low_ceiling()) or (_slide_t > 0.12 and not Input.is_action_pressed("slide")): _stop_slide()
	elif _wish.length() > 0.05:
		var w := _wish.normalized(); var top := run * minf(_wish.length() * 1.05, 1.0) * (0.55 if _low else 1.0)
		if sp <= top + 0.3: h = h.move_toward(w * top, 170.0 * stats.v("accel") * dt)
		elif h.dot(w) < -0.2 * sp: h = h.move_toward(w * top, 150.0 * dt)
		else:                                                                         # faster than running: it fades, and not at all right after landing
			if _land_t > 0.1: sp = maxf(top, sp - (10.0 + (sp - top) * 1.6) * dt)
			h = _turned(h, w, 11.0 * dt).normalized() * sp
	elif _land_t > 0.1 or sp < run: h = h.move_toward(Vector3.ZERO, 110.0 * dt)
	sp = h.length(); var v := h.slide(n)
	velocity = v.normalized() * sp if v.length() > 0.01 else Vector3.ZERO
	if not sliding:
		_step_d += sp * dt
		if _step_d > 2.9 + sp * 0.06: _step_d = 0.0; Audio.play("step", null, randf_range(0.9, 1.1), -9.0); view.step()
func _gravity(v: float, dt: float, scale_ := 1.0) -> float:
	var g := Game.GRAVITY * scale_
	if v > 0.0 and _jump_cut and not Input.is_action_pressed("jump"): g *= 2.1
	elif v < 0.0: g *= 1.15
	return maxf(v - g * dt, -78.0)
func _steer_air(h: Vector3, dt: float, grip := 1.0) -> Vector3:
	var run := _run(); var cap := _cap(); var sp := h.length()
	if _wish.length() > 0.05:
		var w := _wish.normalized()
		if h.dot(w) < -0.35 * sp: h = h.move_toward(w * run, 62.0 * grip * dt)
		elif sp < run * 0.98: h = h.move_toward(w * run * _wish.length(), 75.0 * grip * stats.v("accel") * dt)
		else:
			var t := minf(3.6 * grip * dt, h.angle_to(w)); h = _turned(h, w, t)
			if absf(_stick.x) > 0.4: h *= 1.0 + t * 3.6 * stats.v("accel") * clampf((cap - sp) / (cap - run), 0.0, 1.0) / sp      # air strafing: carving with the side keys adds speed
	sp = h.length()
	if sp > cap: h *= (sp - (sp - cap) * 0.55 * dt) / sp
	return h
func _air(dt: float) -> void:
	var v := velocity.dot(_up); var h := _steer_air(velocity - _up * v, dt, 1.0 if _wall_block <= 0.15 else 0.15)
	velocity = h + _up * _gravity(v, dt)
func _step_body(dt: float, quick: float) -> void:
	var before := global_position; var mine := velocity; var was := _grounded
	floor_snap_length = 0.0 if _unground > 0.0 or not was else 0.15 + mine.length() * dt * 0.7
	_fall = maxf(0.0, -mine.dot(_up)) if not was else 0.0
	velocity = mine * quick; move_and_slide(); velocity = mine
	var on := is_on_floor() and _unground <= 0.0
	# walking over an edge or crest: stay on the ground. Sliding or fast: fly
	if was and not on and _unground <= 0.0 and not sliding and not dashing and mine.length() < 19.0 and mine.dot(_up) > 0.0:
		velocity = _flat(mine); floor_snap_length = 0.5; apply_floor_snap(); on = is_on_floor()
	# own response to walls: glancing off keeps the speed
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		for k in c.get_collision_count():
			var n := c.get_normal(k); var nu := n.dot(_up); var into := velocity.dot(n)
			if into >= -0.01: continue
			if nu > 0.64:
				if not was and on: continue                                           # landing is handled next step
				continue
			if absf(nu) < 0.45:
				var dir := -_flat(n).normalized(); var flat := _flat(velocity)
				if not slamming and (_wish.dot(dir) > 0.3 or dashing or flat.dot(dir) > 8.0) and _mantle(dir, 0.75 if was else 2.0): continue
				var sp := velocity.length(); velocity = velocity.slide(n)
				if velocity.length() > sp * 0.7: velocity = velocity.normalized() * sp * (1.0 if wallrunning else 0.985)
			else:
				velocity = velocity.slide(n)
				if nu < -0.6: _jump_cut = false
	if dashing and velocity.length() < _dash_v * 0.5: _end_dash()
	# wedged somewhere: give the jump back and push out
	var moved := global_position - before
	if not on and moved.length() < 0.15 * dt and not climbing: _stuck += dt
	else: _stuck = 0.0
	if _stuck > 0.12:
		_coyote = COYOTE; _jumps = int(stats.v("air_jumps")); _stuck = 0.0; slamming = false
		var push := _up * 0.3
		for i in get_slide_collision_count(): push += _flat(get_slide_collision(i).get_normal()) * 0.35
		move_and_collide(push * 0.3); velocity = push * 6.0
	if on and was and moved.length() < mine.length() * dt * quick * 0.25 and get_slide_collision_count() > 1: velocity = velocity.limit_length(moved.length() / (dt * quick) + 3.0)
func _landed() -> void:
	var hit := _fall; _land_t = 0.0; _jump_cut = false; climbing = false; _stop_wall()
	var n := _floor_n(); var h := _flat(velocity)
	if slamming: _slam_land()
	else:
		if hit > 6.0: Audio.play("land_hard" if hit > 30.0 else "land", null, randf_range(0.95, 1.05), clampf(hit * 0.4 - 12.0, -10.0, 0.0))
		if hit > 30.0: FX.ring(global_position, Game.accent_a, 4.0, 0.35, n); FX.shake(0.15)
		view.dip(clampf(hit / 30.0, 0.05, 1.0))
	Events.player_landed.emit(hit)
	# falling onto a slope turns into speed
	if n.dot(_up) < 0.97 and not dashing:
		var s := velocity.slide(n); var fs := _flat(s)
		if fs.length() > h.length() and (Input.is_action_pressed("slide") or fs.dot(h) > 0.0): h = fs.normalized() * minf(s.length(), maxf(h.length(), _cap() * 1.3))
	velocity = h
	if Input.is_action_pressed("slide") and (_press.has("slide") or h.length() > 8.0 or _wish.length() > 0.3): _take("slide"); _start_slide()
	if Input.is_action_pressed("jump") and h.length() > RUN * Game.pace.move * 0.9 and not _press.has("jump") and _bounce_t <= 0.0: _press["jump"] = 0.05      # holding jump keeps hopping

func _try_jump() -> void:
	var boost := stats.v("jump"); var v := velocity.dot(_up); var h := _flat(velocity)
	if _g == 2 and _g_kind != "yank":
		_take("jump"); _release(); velocity += _up * 9.0 * boost; _jump_cut = false; _leave_ground(); Audio.play("jump", null, 1.2); Events.player_jumped.emit("jump"); return
	if not _grounded and (wallrunning != 0 or climbing or _wall_coyote > 0.0):
		_take("jump"); _wall_jump(h, v, boost); return
	if _grounded or _coyote > 0.0:
		_take("jump"); var kind := "jump"
		if _bounce_t > 0.0:
			v = _bounce * boost; _jump_cut = false; _bounce_t = 0.0
			Audio.play("jump", null, 0.7, 2.0); FX.ring(global_position, Color.WHITE, 7.0, 0.4, _up); FX.shake(0.25); view.pulse(0.8)
		else:
			v = JUMP * boost + clampf(v, 0.0, 14.0) * 0.55; _jump_cut = true
			if sliding:
				var sp := h.length(); h = h.normalized() * maxf(sp, minf(sp + 4.5, _cap() * 1.15)); v = JUMP * 0.95 * boost + clampf(velocity.dot(_up), 0.0, 14.0) * 0.55
			elif dashing: _end_dash(); h = h.normalized() * maxf(h.length(), 30.0 * stats.v("dash_speed"))
			Audio.play("jump", null, randf_range(0.96, 1.06))
		_stop_slide(); dashing = false; slamming = false
		h += _flat(_last_plat); velocity = h + _up * v; _leave_ground(); view.dip(-0.35); Events.player_jumped.emit(kind); return
	if _jumps > 0:
		_take("jump"); _jumps -= 1; slamming = false
		if dashing: _end_dash(); h = _flat(velocity)
		if _wish.length() > 0.2:                                                         # a second jump can also change direction
			var sp := maxf(h.length(), _run() * 0.95)
			h = _turned(h, _wish, 1.2).normalized() * sp if h.length() > 4.0 and h.dot(_wish) > -0.3 * h.length() else _wish.normalized() * maxf(_run(), h.length() * 0.75)
		velocity = h + _up * maxf(DOUBLE * boost, v + 5.0); _jump_cut = true; _leave_ground()
		Audio.play("double_jump", null, randf_range(0.96, 1.06)); FX.ring(global_position, Game.accent_a, 2.6, 0.3, _up); view.dip(-0.5); Events.player_jumped.emit("double")
func _low_key() -> void:
	if _grounded: _take("slide"); _start_slide(); return
	if slamming: _take("slide"); return
	var g := Combat.ground(global_position + _up * 0.2, 1.7)
	if g and velocity.dot(_up) < 3.0: _press["slide"] = 0.1; return                      # about to land: wait and slide
	_take("slide"); _release(); _stop_wall(); climbing = false; slamming = true; _slam_time = 0.0; _slam_from = global_position; _slam_hits.clear(); _jump_cut = false
	velocity = _flat(velocity) * 0.2 - _up * SLAM_SPEED; Audio.play("dash", null, 0.6); view.slam_start()

# slide
func _low_ceiling() -> bool: return _low and test_move(global_transform, _up * (STAND - LOW))
func _start_slide() -> void:
	if sliding: return
	var h := _flat(velocity); var sp := velocity.length(); var dir := h.normalized() if h.length() > 3.0 else (_wish.normalized() if _wish.length() > 0.2 else flat_forward())
	if _slide_cool <= 0.0: sp = maxf(sp, maxf(minf(sp + 6.0, _cap()), 20.0 * stats.v("speed"))); _slide_cool = 0.9
	sliding = true; _slide_t = 0.0; _slide_dir = dir; velocity = dir * sp; _set_low(true)
	Audio.play("slide", null, randf_range(0.95, 1.05)); Events.player_slid.emit(true); view.dip(0.25)
func _stop_slide() -> void:
	if not sliding: return
	sliding = false; _set_low(false); Events.player_slid.emit(false)

# dash
func _dash() -> void:
	_stop_wall(); _stop_slide(); slamming = false; climbing = false; _lunge_t = 0.0      # the cable stays: a dash on it is a boost
	dash_charges -= 1.0; var dir := _wish.normalized() if _wish.length() > 0.2 else flat_forward()
	var aim := aim_dir()
	if (_stick.y < -0.5 or _wish.length() < 0.2) and absf(_stick.x) < 0.6:
		if (not _grounded and absf(pitch) > 0.3) or pitch > 0.75: dir = aim                  # forward while looking up: fly up
	var hooked := _g == 2 and _g_kind != "yank"
	if hooked:                                                                                # without a side key: along the cable. With one: around the point
		var to := (grapple_point() - center()).normalized()
		dir = to if absf(_stick.x) < 0.4 and _stick.y < 0.5 else (dir - to * minf(0.0, dir.dot(to)) + to * 0.35).normalized()
	if _grounded and dir.dot(_up) < 0.0: dir = _flat(dir).normalized()
	var k: float = stats.v("dash_speed") * Game.pace.move; var flat := _flat(velocity).length()
	_dash_dir = dir; _dash_v = maxf(DASH_SPEED * k, flat + 14.0); _dash_exit = maxf(flat, 25.0 * k)
	if hooked: _dash_exit = maxf(velocity.length() + 8.0, 38.0 * k); _g_t = minf(_g_t, 2.0)
	dashing = true; _dash_t = DASH_TIME; invuln = maxf(invuln, DASH_TIME + 0.07); velocity = dir * _dash_v
	if dir.dot(_up) > 0.15: _leave_ground(0.1)
	Audio.play("dash", null, randf_range(0.95, 1.08)); FX.trail_puff(center(), Game.accent_a, 1.6); view.dash(dir); Events.player_dashed.emit(center(), dir)
	var close := 0
	for s: Shot in Shots.list:
		if not s.friendly and not s.dead and s.pos.distance_squared_to(center()) < 12.0: close += 1
	if close > 0: gain_focus(0.12); Style.add(20.0 + close * 5.0, "PHASED"); FX.ring(center(), Color(0.7, 0.9, 1), 4.0, 0.3, dir)
func _floor_n() -> Vector3:       # get_floor_normal() is zero in the step after leaving the floor
	var n := get_floor_normal(); return n if n.length_squared() > 0.5 else _up
func _dash_step(dt: float) -> void:
	_dash_t -= dt
	if _grounded: velocity = _dash_dir.slide(_floor_n()).normalized() * _dash_v
	else: velocity = _dash_dir * _dash_v
	if _g == 2 and _g_kind != "yank":                       # the rope stays tight, and nobody dashes past the hook
		var d := grapple_point() - center(); var l := maxf(d.length(), 0.01); var near: float = _g_node.radius + 2.8 if _g_kind == "pull" and is_instance_valid(_g_node) else 2.4
		if l > _g_len and velocity.dot(d) < 0.0: velocity = velocity.slide(d / l).normalized() * _dash_v; _dash_dir = velocity / _dash_v
		_g_len = minf(_g_len, l + 0.1); _leave_ground(0.05)
		if l < near + 1.5 and velocity.dot(d) > 0.0: _end_dash(); return
	if _dash_t <= 0.0: _end_dash()
func _end_dash() -> void:
	if not dashing: return
	dashing = false; var d := velocity.normalized() if velocity.length() > 1.0 else _dash_dir
	if _g == 2 and _g_kind != "yank": velocity = d * _dash_exit; _land_t = 0.0; _jump_cut = false; return
	var flat := _flat(d); var v := d.dot(_up) * _dash_exit
	velocity = flat * _dash_exit + _up * (v * 0.72 if v > 0.0 else v); _land_t = 0.0; _jump_cut = false

# ground slam
func _slam_step(dt: float) -> void:
	_slam_time += dt; velocity = _steer_air(_flat(velocity), dt, 0.4).limit_length(12.0) - _up * (SLAM_SPEED + _slam_time * 30.0)
	for e in Game.enemies.duplicate():
		if is_instance_valid(e) and not e.dead and not e in _slam_hits and e.center().distance_to(center()) < e.radius + 1.6:
			_slam_hits.append(e); var h := Hit.make(50.0 * stats.v("slam_damage"), "slam", e.center(), -_up); h.knock = 20.0; Combat.damage(e, h); FX.hit_spark(e.center(), _up, h)
	if _slam_time > 3.0: slamming = false
func _slam_land() -> void:
	slamming = false; var fall := maxf(0.0, (_slam_from - global_position).dot(_up)); var power := clampf(fall / 25.0, 0.1, 1.0); var area := stats.v("area")
	var r := (5.0 + 6.0 * power) * area; var p := global_position + _up * 0.3
	var h := Hit.make((40.0 + minf(fall, 45.0) * 5.0) * stats.v("slam_damage"), "slam", p, _up); h.knock = 18.0 + 16.0 * power
	Combat.blast(p, r, h, 0.5)
	_bounce_t = 0.28; _bounce = clampf(sqrt(2.0 * Game.GRAVITY * (fall * 0.85 + 4.0)), 17.0, 36.0)
	FX.ring(p, Game.accent_a, r * 1.15, 0.45, _up); FX.ring(p, Color.WHITE, r * 0.6, 0.25, _up); FX.explosion(p, Game.accent_b, 1.5 + 3.0 * power); FX.distort(p, r, 0.35); FX.shake(0.35 + 0.5 * power)
	Audio.play("slam", null, 1.1 - 0.3 * power); view.dip(1.6); view.pulse(0.5 + power); invuln = maxf(invuln, 0.15); Events.player_slammed.emit(p, power)

# walls
func _find_wall() -> Dictionary:
	var sp := get_world_3d().direct_space_state; var c := global_position + _up * 1.0; var r := flat_right(); var f := flat_forward(); var vd := _flat(velocity).normalized()
	var best := {}; var bd := 9.0
	var dirs: Array = [-_wall_n] if wallrunning != 0 or climbing else []
	dirs.append_array([r, -r, (r + f).normalized(), (f - r).normalized(), f, vd])
	for d: Vector3 in dirs:
		if d.length_squared() < 0.5: continue
		var q := PhysicsRayQueryParameters3D.create(c, c + d * 0.95, 1); var h := sp.intersect_ray(q)
		if h.is_empty() or absf(h.normal.dot(_up)) > 0.38: continue
		var dist: float = (c - h.position).dot(h.normal)
		if dist < bd: bd = dist; best = h
		if d == -_wall_n: break
	return best if bd < 0.85 else {}
func _wall(dt: float) -> bool:                          ## true: handled the velocity of this step
	if slamming or _grounded: return false
	var v := velocity.dot(_up); var h := _flat(velocity); var active := wallrunning != 0 or climbing
	if not active and (_wish.length() < 0.2 or v > 15.0): return false
	var w := _find_wall()
	if w.is_empty():
		if active:
			_wall_lost += dt
			if _wall_lost > 0.07 or climbing:
				_wall_coyote = 0.2; _stop_wall(); climbing = false
				return false
			velocity = h + _up * v; return true
		return false
	_wall_lost = 0.0; var n := _flat(w.normal).normalized()
	if not active:
		if _wall_block > 0.0 and n.dot(_wall_last) > 0.5: return false
		if _wish.dot(n) > 0.25: return false
		if Combat.ground(global_position + _up * 0.1, 0.9 if v < 0.0 else 0.35): return false
	elif _wish.dot(n) > 0.6: _wall_last = n; _wall_block = 0.25; _wall_coyote = 0.2; _wall_n = n; _stop_wall(); climbing = false; return false
	var head_on := _wish.length() > 0.2 and _wish.normalized().dot(n) < -0.85 and flat_forward().dot(n) < -0.75
	if not wallrunning and head_on and (h - n * h.dot(n)).length() < 12.0:             # straight into it: run up a little, then a ledge can be caught
		_wall_n = n
		if _climb > 0.0:
			climbing = true; _climb -= dt; velocity = -n * 1.5 + _up * maxf(v - 20.0 * dt, 10.5); _wall_probe(n); return true
		climbing = false; _wall_coyote = 0.15
		velocity = -n * 1.0 + _up * maxf(_gravity(v, dt), -9.0); _wall_probe(n); return true
	climbing = false
	var along := h - n * h.dot(n); var fresh := wallrunning == 0
	if fresh:
		var wd := _wish - n * _wish.dot(n)
		if along.length() < 4.0: along = (wd.normalized() if wd.length() > 0.2 else flat_forward().slide(n).normalized()) * 4.0
		along = along.normalized() * maxf(maxf(h.length(), along.length()), 18.0 * stats.v("speed"))
		if n.dot(_wall_last) < 0.8 or _wall_t > 90.0: _wall_t = 0.0                        # a different wall: full time again
		v = clampf(v, -3.0, 9.0); _jumps = int(stats.v("air_jumps")); _jump_cut = false; _wall_n = n
		Audio.play("wallrun", null, randf_range(0.95, 1.05)); Events.player_wallran.emit(true)
	wallrunning = 1 if (-n).dot(flat_right()) > 0.0 else -1
	# follow bends with the speed kept
	var sp := maxf(h.length() if not fresh else 0.0, along.length()); _wall_t += dt
	if n.dot(_wall_n) < 0.999 or fresh: along = along.normalized() * sp
	_wall_n = n; var run := 18.0 * stats.v("speed")
	if _wish.length() > 0.2:
		var wd := _wish - n * _wish.dot(n)
		if along.dot(wd) < -0.5 * along.length(): along = along.move_toward(wd.normalized() * run, 60.0 * dt)
		elif along.length() < run: along = along.normalized() * minf(run, along.length() + 40.0 * dt)
	else: along = along.move_toward(Vector3.ZERO, 8.0 * dt)
	if along.length() > _cap(): along *= 1.0 - 0.3 * dt
	var g := 0.0 if v <= 0.0 else 22.0
	if _wall_t > WALL_TIME: v = maxf(v - (_wall_t - WALL_TIME) * 22.0 * dt, -14.0)
	elif v < 0.0: v = minf(0.0, v + 30.0 * dt)
	else: v = maxf(0.0, v - g * dt)
	var gap: float = (global_position + _up - w.position).dot(n) - 0.42
	velocity = along - n * clampf(gap * 12.0, -2.0, 6.0) + _up * v
	if along.length() < 3.0: _wall_last = n; _wall_block = 0.3; _stop_wall()
	_step_d += along.length() * dt
	if _step_d > 3.4: _step_d = 0.0; Audio.play("step", null, randf_range(1.05, 1.25), -7.0); view.step()
	return true
func _wall_probe(n: Vector3) -> void: _mantle(-n, 2.0)
func _stop_wall() -> void:
	if wallrunning == 0: return
	wallrunning = 0; _wall_lost = 0.0; _wall_last = _wall_n; Events.player_wallran.emit(false)
func _wall_jump(h: Vector3, v: float, boost: float) -> void:
	var n := _wall_n; var along := h - n * h.dot(n); var look := flat_forward(); var out := maxf(0.0, look.dot(n))
	# away from the wall, and further the more you look away
	var side := 11.5 + 6.0 * out; var keep := along.length() + 2.5
	h = along.normalized() * minf(keep, maxf(_cap(), along.length())) * (1.0 - 0.35 * out) + n * side
	velocity = h + _up * maxf(12.8 * boost, v * 0.5 + 8.0); _jump_cut = true
	climbing = false; _stop_wall(); _wall_last = n; _wall_block = 0.35; _wall_coyote = 0.0; _climb = 0.35; _leave_ground()
	_jumps = int(stats.v("air_jumps")); dash_charges = minf(stats.v("dashes"), dash_charges + 0.25)
	Audio.play("walljump", null, randf_range(0.95, 1.05)); FX.ring(global_position + _up * 0.8 - n * 0.4, Game.accent_b, 2.5, 0.3, n); view.dip(-0.5); Events.player_jumped.emit("wall")
func _mantle(dir: Vector3, most: float) -> bool:         ## up and over a lip, at once. The camera glides after
	var p := global_position; var sp := get_world_3d().direct_space_state; var v := velocity.dot(_up)
	if v > 14.0: return false
	for ahead in [0.75, 0.5]:
		var a: Vector3 = p + dir * ahead + _up * (most + 0.1); var q := PhysicsRayQueryParameters3D.create(a, a - _up * (most + 0.05), 1); var r := sp.intersect_ray(q)
		if r.is_empty() or r.normal.dot(_up) < 0.66: continue
		var rise: float = (r.position - p).dot(_up)
		if rise < 0.03: continue
		var t := global_transform; var lift := _up * (rise + 0.05)
		if test_move(t, lift): continue
		t.origin += lift
		if test_move(t, dir * 0.45): continue
		_shift(lift + dir * 0.45); climbing = false; _stop_wall(); _climb = 0.6
		var h := _flat(velocity)
		if rise > 0.8:
			h = h.normalized() * maxf(h.length(), 9.0) if h.dot(dir) > 1.0 else dir * 9.0
			view.mantle(); Audio.play("land", null, 1.3, -6.0)
		velocity = h + _up * clampf(v, 0.0, 2.0) if not _grounded else h
		return true
	return false

func _dead_move(delta: float) -> void:
	velocity = _flat(velocity) * exp(-delta * (5.0 if is_on_floor() else 0.5)) + _up * (velocity.dot(_up) - Game.GRAVITY * delta); move_and_slide()

# ---------------------------------------------------------------- grapple
func find_grapple() -> Dictionary:                      ## generous: points first, then enemies near the crosshair, then the world
	var from := view.eye; var dir := aim_dir(); var reach := GRAPPLE_RANGE * stats.v("grapple_range"); var best := {}; var bs := 1.0
	for n in get_tree().get_nodes_in_group("grapple"):
		if not n is Node3D or not n.is_inside_tree(): continue
		var d: Vector3 = n.global_position - from; var l := d.length()
		if l > reach * 1.25 or l < 3.0: continue
		var s := dir.angle_to(d) / 0.24
		if s < bs and _open(from, n.global_position): bs = s; best = {"point": n.global_position, "kind": "node", "node": n}
	for e in Game.enemies:
		if not is_instance_valid(e) or e.dead: continue
		var d: Vector3 = e.center() - from; var l := d.length()
		if l - e.radius > reach or l < e.radius + 1.0: continue
		var s := maxf(0.0, dir.angle_to(d) - atan(e.radius / l)) / 0.075
		if s < 1.0 and s * 0.8 < bs and _open(from, e.center()): bs = s * 0.8; best = {"point": e.center(), "kind": "enemy", "node": e}
	if best: return best
	var space := get_world_3d().direct_space_state; var b := Basis.looking_at(dir, _up if absf(dir.dot(_up)) < 0.98 else flat_forward())
	for i in 9:
		var a := (i - 1) * PI / 4.0; var d := dir if i == 0 else (dir + (b.x * cos(a) + b.y * sin(a)) * 0.075).normalized()
		var q := PhysicsRayQueryParameters3D.create(from, from + d * reach, 1); var r := space.intersect_ray(q)
		if r and from.distance_to(r.position) > 3.0: return {"point": r.position, "kind": "world", "node": r.collider}
		if r: return {}
	return {}
func _open(a: Vector3, b: Vector3) -> bool:
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
	return r.is_empty() or r.position.distance_to(b) < 2.5
func grapple_point() -> Vector3:
	if is_instance_valid(_g_node) and _g_node is Node3D and _g_node.is_inside_tree():
		return _g_node.center() if _g_kind in ["pull", "yank"] else _g_node.to_global(_g_off)
	return _g_off
var _hint_n := 0
func _grapple_step(dt: float) -> void:
	if hoisting: return
	if _g == 0:
		_hint_n += 1
		if _press.has("grapple") and _g_cd <= 0.0:
			_take("grapple"); var t := find_grapple()
			if t: _fire_hook(t)
			else: Audio.play("grapple_fire", null, 1.4, -10.0); _g_cd = 0.15; _g_cd_max = 1.0; view.grab_miss()
		elif _hint_n % 4 == 0: grapple_hint = find_grapple() if _g_cd <= 0.0 else {}
		return
	grapple_hint = {}; _g_t += dt
	if not Input.is_action_pressed("grapple") and not (_g_kind in ["pull", "yank"]) and not (_g == 1): _fly_off(); return
	if _g_kind in ["pull", "yank"] and (not is_instance_valid(_g_node) or _g_node.dead): _release(); return
	var p := grapple_point(); var d := p - center(); var l := d.length()
	if _g == 1:
		if _g_t < _g_fly: return
		_g = 2; _g_t = 0.0; grappling = true; _g_len = l; _g_blocked = 0.0
		Audio.play("grapple_hit", p); FX.impact(p, -d / maxf(l, 0.1), Game.accent_a); FX.ring(p, Game.accent_a, 2.0, 0.25, -d / maxf(l, 0.1)); Events.player_grappled.emit(p, _g_node if _g_kind in ["pull", "yank"] else null)
		if _g_kind != "yank":
			var dash := dashing; _cancel(); dashing = dash; _jumps = int(stats.v("air_jumps")); _jump_cut = false      # hooked in the middle of a dash: it goes on
			if d.dot(_up) > -1.0 or not _grounded: _leave_ground(0.12)
			velocity += d / maxf(l, 0.1) * 8.0 + _up * 2.0                                       # an immediate tug
		if _g_kind in ["world", "node"] and not Input.is_action_pressed("grapple"): _fly_off()
		return
	if _g_kind == "yank":
		_g_node.push = -d / maxf(l, 0.1) * clampf(l * 6.0, 30.0, 62.0); _g_node.velocity = Vector3.ZERO
		if l < _g_node.radius + 2.9 or _g_t > 1.2: _arrive()
func _fire_hook(t: Dictionary) -> void:
	_g_node = t.node; _g_kind = t.kind; var p: Vector3 = t.point
	if t.kind == "enemy":
		var e = t.node; _g_kind = "pull" if e.is_boss or e.radius > 1.5 or e.knock_resist > 0.7 or e.elite == "giant" else "yank"
	else: _g_off = t.node.to_local(p) if is_instance_valid(t.node) else p
	_g = 1; _g_t = 0.0; _g_fly = clampf(p.distance_to(center()) / 330.0, 0.02, 0.2)
	Audio.play("grapple_fire", null, randf_range(0.95, 1.05)); view.hook(p)
func _swing(dt: float) -> void:
	var p := grapple_point(); var d := p - center(); var l := maxf(d.length(), 0.01); var dir := d / l
	if _g_kind == "pull":
		velocity = velocity.move_toward(dir * 52.0, 330.0 * dt); _leave_ground(0.05)
		if not is_instance_valid(_g_node): _release(); return
		if l < _g_node.radius + 2.8 or _g_t > 2.5: _arrive()
		return
	var k := 1.15 if _g_kind == "node" else 1.0; var s := stats.v("speed")
	var v := velocity.dot(_up); velocity += _up * (_gravity(v, dt, 0.55) - v)
	if _wish.length() > 0.05: velocity += _wish * 30.0 * dt
	var look := clampf(0.35 + 0.65 * aim_dir().dot(dir), 0.25, 1.0)                          # look at the point: pulled in. Look past it: swing around it
	var rs := velocity.dot(dir); velocity += dir * minf(95.0 * k * look * dt, maxf(0.0, 38.0 * s * k - rs))
	rs = velocity.dot(dir)
	var aimed := clampf((aim_dir().dot(dir) - 0.75) * 5.0, 0.0, 1.0)                           # looking right at it: fly straight there instead of circling
	velocity = velocity.lerp(dir * rs, 1.0 - exp(-(5.0 if _g_kind == "node" else 1.5) * aimed * dt)) if rs > 0.0 else velocity
	if l >= _g_len and rs < 0.0: velocity -= dir * rs                                       # the rope is tight
	_g_len = minf(_g_len, l + 0.1); var cap := 50.0 * s * k
	if velocity.length() > cap: velocity = velocity.normalized() * lerpf(velocity.length(), cap, minf(1.0, 9.0 * dt))
	if _grounded and dir.dot(_up) > 0.05: _leave_ground(0.1)
	_g_blocked = 0.0 if _open(center(), p) else _g_blocked + dt
	if (l < 3.4 or _g_blocked > 0.1 or is_on_ceiling() or is_on_wall()) and _g_t > 0.05 and _hoist(p): return
	if _g_kind == "node" and l < 7.0 and rs <= 0.0 and _g_t > 0.2: _fly_off(); return            # just passed it
	if l < (3.2 if _g_kind == "node" else 2.4) or _g_blocked > 0.35 or _g_t > 5.0: _fly_off()
## Under a platform or at its side: the cable pulls you up through it, so that no edge can hold you. True: it found a place to stand on top
func _hoist(hook: Vector3) -> bool:
	var me := global_position; var in_dir := _flat(hook - me); in_dir = in_dir.normalized() if in_dir.length() > 0.3 else flat_forward()
	if (hook - me).dot(_up) < 0.3: return false
	var roof := test_move(global_transform, _up * 3.0) or test_move(global_transform, _up * 0.5 + in_dir * 1.2)
	var sp := get_world_3d().direct_space_state; var b: WorldBuilder = Game.arena.b if is_instance_valid(Game.arena) else null
	var fit := PhysicsShapeQueryParameters3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.38; cap.height = STAND - 0.1; fit.shape = cap; fit.collision_mask = 1
	var flat_hook := hook - _up * (hook - me).dot(_up); var best = null; var low := INF
	for at: Vector3 in [flat_hook + in_dir, flat_hook + in_dir * 2.2, flat_hook, flat_hook + in_dir * 4.0, me + in_dir, me + in_dir * 2.5, me]:
		var from := at + _up * 17.0
		for i in 6:                                                                           # every floor above, the highest first
			var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(from, at + _up * 0.4, 1))
			if r.is_empty(): break
			from = r.position - _up * 0.1; var rise: float = (r.position - me).dot(_up)
			if r.normal.dot(_up) < 0.8 or rise >= low - 0.5: continue
			if rise > 3.6 and not roof and (b == null or b.deck_at(r.position, 0.1) == null): continue      # the top of a wall is no roof
			fit.transform = Transform3D(global_basis, r.position + _up * (STAND * 0.5 + 0.1))
			if sp.intersect_shape(fit, 1).is_empty(): best = r.position; low = rise
	if best == null: return false
	_release(); _cancel(); _set_low(false); hoisting = true; _hoist_to = best + _up * 0.06; _hoist_t = 0.0; collision_mask = 0; _leave_ground(0.1)
	FX.ring(best, Game.accent_a, 3.5, 0.35, _up); Audio.play("dash", null, 1.25, -5.0); view.mantle(); return true
func _hoist_step(dt: float) -> void:
	_hoist_t += dt; var d := _hoist_to - global_position; var l := d.length(); var v: float = 42.0 * Game.pace.move
	if l < v * dt * 1.5 or _hoist_t > 0.9: _hoist_end(true); return
	velocity = d / l * v; _leave_ground(0.05)
func _hoist_end(arrive: bool) -> void:
	hoisting = false; collision_mask = 1
	if arrive: _shift(_hoist_to - global_position)
	velocity = (flat_forward() * 9.0 if _wish.length() > 0.2 else Vector3.ZERO) + _up * 3.0; _jumps = int(stats.v("air_jumps")); _jump_cut = false
func _fly_off() -> void:
	if _g == 2 and _g_kind in ["world", "node"]:
		var sp := velocity.length()
		if sp > 12.0: velocity += velocity.normalized() * 2.5
		if _g_kind == "node" and velocity.dot(aim_dir()) > 0.0: velocity = velocity.slerp(aim_dir() * velocity.length(), 0.65)      # anchors fling you where you look
		velocity += _up * (6.0 if _g_kind == "node" else 3.5); _jump_cut = false; view.dip(-0.3)
	_release()
func _release() -> void:
	if _g == 0: return
	var base := 0.25 if _g_kind == "node" else (1.5 if _g_kind in ["pull", "yank"] else 1.1)
	if _g == 1: base = 0.3
	_g_cd_max = maxf(0.05, base * stats.v("grapple_cooldown")); _g_cd = _g_cd_max; _g = 0; grappling = false; _g_node = null; view.unhook()
func _arrive() -> void:
	var e = _g_node; var pull := _g_kind == "pull"; _release()
	if is_instance_valid(e):
		if not pull: e.push = Vector3.ZERO
		if e.center().distance_to(center()) < e.radius + 4.0: invuln = maxf(invuln, 0.3); _punch(e, 1.6)
	if pull: velocity = _flat(velocity) * 0.2 + _up * 10.0; _jump_cut = false; _jumps = int(stats.v("air_jumps"))

# ---------------------------------------------------------------- fists
func _melee_step(dt: float) -> void:
	_punch_cool -= dt
	if _press.has("melee") and _punch_cool <= 0.0: _take("melee"); _punch(null, 1.0)
	if _parry > 0.0:
		_check_parry(); _parry -= dt
func _punch(at, mult: float) -> void:
	_punch_cool = 0.42; _parry = PARRY_TIME; _strike_mult = mult; _lunge_t = 0.0; Audio.play("punch", null, randf_range(0.92, 1.08)); view.punch(); Events.player_meleed.emit(center())
	if at == null: at = _melee_target(8.0, 0.45)
	_lunge_at = at
	if at and at.center().distance_to(center()) > at.radius + 2.6: _lunge_t = 0.17; _release(); _stop_slide(); _stop_wall(); slamming = false; dashing = false
	else:
		if at == null and _wish.length() > 0.2 and velocity.length() < _run() + 4.0: velocity += flat_forward() * 4.0
		_strike()
func _melee_target(reach: float, cone: float):
	var best = null; var bs := INF; var dir := aim_dir()
	for e in Game.enemies:
		if not is_instance_valid(e) or e.dead: continue
		var d: Vector3 = e.center() - view.eye; var l := d.length()
		if l - e.radius > reach: continue
		var a := maxf(0.0, dir.angle_to(d) - atan(e.radius / maxf(l, 0.1)))
		if a < cone and a + l * 0.05 < bs and Combat.sees(view.eye, e.center()): bs = a + l * 0.05; best = e
	return best
func _lunge_step(dt: float) -> void:
	_lunge_t -= dt; var e = _lunge_at
	if not is_instance_valid(e) or e.dead: _lunge_t = 0.0; _strike(); return
	var d: Vector3 = e.center() - center(); velocity = d.normalized() * maxf(46.0, velocity.length())
	if d.dot(_up) > 0.5: _leave_ground(0.05)
	if d.length() < e.radius + 2.4 or _lunge_t <= 0.0:
		_lunge_t = 0.0; velocity = _flat(velocity).limit_length(maxf(12.0, _run())) + _up * 4.0; _leave_ground(0.05); _jump_cut = false; _strike()
func _strike() -> void:
	var dir := aim_dir(); var eye := view.eye; var base := 60.0 * stats.v("melee_damage") * _strike_mult; var n := 0; var killed := false; var done: Array = []; var at := eye + dir * 1.8
	var r := Combat.ray(eye, eye + dir * 4.2)
	var list: Array = []
	if is_instance_valid(_lunge_at) and not _lunge_at.dead: list.append(_lunge_at)
	if r.target and not r.target in list: list.append(r.target)
	for e in Game.enemies:
		if not is_instance_valid(e) or e.dead or e in list: continue
		var d: Vector3 = e.center() - eye; var l := d.length()
		if l - e.radius < 3.2 and dir.angle_to(d) - atan(e.radius / maxf(l, 0.1)) < 0.75: list.append(e)
	for e in list:
		if e in done or not is_instance_valid(e): continue
		done.append(e); var c: Vector3 = e.center() if e.has_method("center") else r.point
		if c.distance_to(eye) > 9.0 and e != r.target: continue
		var h := Hit.make(base * (1.0 if n == 0 else 0.6), "melee", r.point if e == r.target else c, dir); h.knock = 30.0
		Combat.damage(e, h, r.collider if e == r.target else null); FX.hit_spark(h.pos, -dir, h); at = h.pos; n += 1
		if h.killed or (is_instance_valid(e) and e.get("dead") == true): killed = true
	var mh := Hit.make(base, "melee", eye + dir * 1.8, dir); mh.knock = 20.0; n += Swarm.blast(eye + dir * 1.8, 2.8, mh)
	_lunge_at = null
	if n > 0:
		Audio.play("punch_hit", null, randf_range(0.9, 1.05)); Game.hitstop(0.1 if killed else 0.055); FX.shake(0.45 if killed else 0.3); FX.ring(at, Color.WHITE, 2.5, 0.2, dir); view.punch_hit()
		if killed: _punch_cool = 0.16; FX.distort(at, 3.0, 0.25)
	elif r.collider: FX.impact(r.point, r.normal, Game.accent_a); FX.shake(0.12)
func _check_parry() -> void:
	var dir := aim_dir(); var n := Shots.reflect(center() + dir * 1.2, 3.6, dir, 4.0 * stats.v("melee_damage"))
	for e in Game.enemies.duplicate():
		if not is_instance_valid(e) or e.dead or e.get("parry_open") != true or not e.has_method("parried"): continue
		if e.center().distance_to(center()) < e.radius + 4.5: e.parried(self); n += 1
	if n > 0: _parried(n)
func _parried(n: int) -> void:
	_parry = minf(_parry, 0.12); invuln = maxf(invuln, 0.4); _punch_cool = minf(_punch_cool, 0.12); dash_charges = minf(stats.v("dashes"), dash_charges + 1.0)
	heal(8.0 + 4.0 * minf(n, 4)); gain_focus(0.3)
	if Game.run: Game.run.parries += n
	var c := view.eye + aim_dir() * 1.2
	Game.hitstop(0.13); FX.ring(c, Color(1, 0.9, 0.3), 7.0, 0.35, aim_dir()); FX.ring(c, Color.WHITE, 3.0, 0.2, aim_dir()); FX.flash(Color(1, 0.95, 0.6), 0.45, 0.18); FX.distort(c, 5.0, 0.3); FX.shake(0.5)
	Audio.play("parry", null, randf_range(0.97, 1.05)); view.parry(); Events.player_parried.emit(c, n)
func _late_parry(amount: float, from_pos: Vector3) -> bool:       ## it reached us inside the window, before our step saw it: still a parry
	for s: Shot in Shots.list:
		if s.friendly or (s.pos - s.vel.normalized() * 3.0).distance_to(from_pos) > 0.3: continue
		if not s.parryable or s.dead or s.vel.normalized().dot(aim_dir()) > 0.3: return false
		var b := Shot.new(); b.pos = view.eye + aim_dir(); b.vel = aim_dir() * 80.0; b.damage = amount * 4.0 * stats.v("melee_damage"); b.source = "parry"; b.friendly = true; b.color = Color(1, 0.9, 0.3); b.look = s.look; b.blast = 3.0
		b.target = Combat.nearest_enemy(b.pos + b.vel * 0.25, 45.0); b.homing = 5.0 if b.target else 0.0
		Shots.fire.call_deferred(b); _parried(1); return true
	for e in Game.enemies:                                           # a body attack
		if is_instance_valid(e) and not e.dead and e.center().distance_to(from_pos) < 0.5 and (from_pos - center()).normalized().dot(aim_dir()) > 0.0:
			if e.is_boss: return false
			var h := Hit.make(amount * 3.0 * stats.v("melee_damage"), "parry", from_pos, aim_dir()); h.knock = 40.0; _parried(1); Combat.damage(e, h); return true
	return false

# ---------------------------------------------------------------- life
func _killed(e, h: Hit) -> void:
	if dead: return
	gain_focus(0.3 if e.is_boss else 0.06)
	dash_charges = minf(stats.v("dashes"), dash_charges + 0.2)
	var src := h.source if h else ""; var low := hp < stats.v("max_hp") * 0.4
	if src == "melee": heal(10.0); _orbs(e.center(), 2, 5.0)
	elif e.elite != "": _orbs(e.center(), 3, 6.0)
	elif low and randf() < 0.35: _orbs(e.center(), 1, 8.0)
	if src == "parry": gain_focus(0.1); _orbs(e.center(), 1, 6.0)
func _mite_killed(pos: Vector3, h: Hit) -> void:
	if dead: return
	gain_focus(0.008)
	if h and h.source == "melee": hp = minf(stats.v("max_hp"), hp + 1.0 * stats.v("heal_mult"))
	elif hp < stats.v("max_hp") * 0.4 and randf() < 0.03: _orbs(pos, 1, 5.0)
func _orbs(pos: Vector3, n: int, amount: float) -> void:
	for i in n: Pickup.drop("health", pos, amount)
func _hit_landed(_t, h: Hit) -> void:
	var l := stats.v("lifesteal")
	if l <= 0.0 or dead or h.source == "enemy" or h.source == "world": return
	var a := minf(h.damage * l, _steal); _steal -= a; hp = minf(stats.v("max_hp"), hp + a * stats.v("heal_mult"))
func _out_of_world(delta: float) -> void:
	if not is_instance_valid(Game.arena): return
	_safe_t -= delta
	if _grounded and _safe_t <= 0.0 and get_floor_normal().dot(_up) > 0.9 and get_platform_velocity().length() < 0.1:
		_safe_t = 0.2; var p := global_position; var ok := true
		for d in [Vector3(1.3, 0, 0), Vector3(-1.3, 0, 0), Vector3(0, 0, 1.3), Vector3(0, 0, -1.3)]:
			if Combat.ground(p + d + _up * 0.5, 1.2).is_empty(): ok = false; break
		if ok and (_safe.is_empty() or _safe[-1].p.distance_to(p) > 2.0):
			_safe.append({"p": p, "up": _up})
			if _safe.size() > 40: _safe.pop_front()
	if not Game.arena.is_out(global_position): return
	var out := global_position; var best = null; var bd := INF
	for s in _safe:
		if s.up == _up and _flat(s.p - out).length() < bd and not Combat.ground(s.p + _up * 0.5, 2.0).is_empty(): bd = _flat(s.p - out).length(); best = s.p
	var keep := _safe.duplicate(); var y := yaw; var pt := pitch; var to: Vector3 = best if best != null else Game.arena.player_start.origin
	teleport(Transform3D(Basis(), to + _up * 0.5)); yaw = y; pitch = clampf(pt, -0.4, 0.4); _safe = keep; _orient(); view.snap()
	if _rescues < 2.0 and not god: hp = maxf(1.0, hp - 15.0); _shield_wait = 4.0; Events.player_hurt.emit(15.0, out)          # it hurts, but it never kills
	_rescues += 1.0; invuln = 1.2; velocity = _up * 15.0 + _flat(-to).limit_length(5.0); _leave_ground(0.15); dash_charges = stats.v("dashes")
	Audio.play("hurt"); FX.glitch(0.8, 0.4); FX.flash(Game.accent_b, 0.5, 0.3); FX.ring(to, Game.accent_a, 7.0, 0.5, _up); FX.shake(0.4)
