class_name Foe extends Enemy
## Everything the normal enemies share: fair attacks (tokens), walking with jumps, flying, legs, telegraph glow, parries, stagger.
enum {PARRY, DODGE, SHOT, HELP}          ## what the sign over its head says: punch it back, get away, it shoots, it helps its friends
const WARN := [Color(1, .78, .06), Color(1, .05, .05), Color(1, .4, .03), Color(.7, .32, 1)]
var title := "THE NULL"
var state := "move"
var st := 0.0                 ## time in this state
var tick := 0
var legs: Array[Leg] = []
var cords: Array[Cord] = []
var ground_up := Vector3.UP
var parry_open := false       ## a melee hit right now is a parry
var poise := 0.3              ## part of max_hp in one hit that staggers it
var stun := 0.0
var size := 1.0
var custom := false           ## moves itself (crab, worm)
var moving := Vector3.ZERO    ## what walk / fly want now
var climbs := 6.0             ## how high it may jump to follow
var hops := true
var heavy := false            ## shakes the ground
var aura: Node3D = null       ## elite node, see elites.gd
var haste := 1.0              ## time runs faster (elite)
var guard := 1.0              ## damage taken multiplier of allies (weaver), 1 is none
var second := Color.WHITE
var lights := 0.0             ## telegraph glow, set with heat()
var rig: Rig = null           ## people: arms, legs and poses, see rig.gd
var due := 0.0                ## length of the wind-up that runs now, 0 = none
var tell_kind := 0
var mass := 1.0               ## how hard it is to push. Set from the radius when it is 1
var solid := true             ## the player cannot walk through it
var _sign: MeshInstance3D
var _sign_pop := 0.0
var _struck := 99.0           ## seconds since the player hit it
var _thrown := 0.0
var _slot := 0
var _heat := 0.0
var _up := Vector3.UP
var _shape: CollisionShape3D
var _sep := Vector3.ZERO
var _turn := 0.0
var _turn_t := 0.0
var _side := 1.0
var _hop := 1.0
var _bend := Vector3.ZERO
var _bend_t := 0.0
var _mark := Vector3.ZERO
var _lazy := 0.0
var _tries := 0
var _was_air := false
var _sees := false
var _ask := 0.0
var _solid: Array = []
var _inv := Transform3D()

# ---- shared facts, refreshed once per physics frame ----
static var P: Player
static var pc := Vector3.ZERO           ## player center
static var pv := Vector3.ZERO           ## player velocity
static var _cam := Vector3.ZERO
static var _aim := Vector3.FORWARD
static var _frame := -1
static var _count := 0
static var prof := [0, 0, 0, 0]
static var _tokens := {}                ## foe -> [weight, off screen]
static func _facts() -> void:
	var f := Engine.get_physics_frames()
	if f == _frame: return
	_frame = f; P = Game.player if is_instance_valid(Game.player) else null
	if P: pc = P.center(); pv = P.velocity; _cam = P.aim_from(); _aim = P.aim_dir()
	for k in _tokens.keys():
		if not is_instance_valid(k) or k.dead or k.state == "move": _tokens.erase(k)
static func token_room() -> float: return minf(11.0, 3.0 + Game.depth() * 0.34)

func _ready() -> void:
	_count += 1; _slot = _count; tick = _slot; _side = 1.0 if _count % 2 else -1.0; _up = Game.up; ground_up = Game.up
	super()
	_shape = get_child(1)
	if not flying and height > radius:             # stands on a capsule, so that the body is above its legs
		var cap := CapsuleShape3D.new(); cap.radius = radius; cap.height = height + radius; _shape.shape = cap
	_place_shape()
	if _up.y < 0.0: model.rotation.z = PI
	floor_snap_length = 0.4; floor_max_angle = 0.95; max_slides = 3
	if mass == 1.0: mass = pow(radius, 2.0) * (1.0 + knock_resist * 4.0)
	mood({"tint": color, "tint2": second}); _mark = global_position
	if aura: aura.call("born")
func _place_shape() -> void: _shape.position = Game.up * (height if flying or height <= radius else (height + radius) * 0.5)
func mood(params: Dictionary) -> void:
	for m in _meshes():
		for k in params: m.set_instance_shader_parameter(k, params[k])
## Adds a mesh made by Kit
func part(to: Node3D, mesh: Mesh, at := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = Kit.material("skin" if mesh.has_meta("ink") else "shell"); m.position = at; m.rotation = rot
	if radius < 0.8: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(m); _solid.append(m); return m
func pivot(to: Node3D, at := Vector3.ZERO) -> Node3D:
	var n := Node3D.new(); n.position = at; to.add_child(n); return n
func halo(to: Node3D, at: Vector3, s: float, c := Color(0, 0, 0, 0)) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = Kit.quad_mesh(); m.material_override = Kit.material("halo"); m.position = at; m.scale = Vector3.ONE * s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = s
	to.add_child(m); m.set_instance_shader_parameter("tint", c if c.a > 0.0 else color); return m
## A line of light in the world. Place it with aim_beam
func beam(c: Color, dash := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = Kit.beam_mesh(); m.material_override = Kit.material("beam"); m.top_level = true; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; m.visible = false; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m); m.set_instance_shader_parameter("tint", c); m.set_instance_shader_parameter("dash", dash); return m
static func aim_beam(m: MeshInstance3D, a: Vector3, b: Vector3, w: float, power := 1.0) -> void:
	var d := b - a; var l := d.length(); m.visible = l > 0.05 and w > 0.0
	if not m.visible: return
	m.global_transform = Transform3D(Basis.looking_at(d / l, Vector3.UP if absf(d.y / l) < 0.98 else Vector3.RIGHT).scaled_local(Vector3(w, w, l)), a)
	m.set_instance_shader_parameter("power", power); m.set_instance_shader_parameter("len", l)
func solid_parts() -> Array: return _solid.filter(func(m): return is_instance_valid(m))
func floor_level() -> float: return global_position.dot(Game.up) - (30.0 if flying else 0.0)

# ---- hooks ----
func pose(_delta: float) -> void: pass             ## animate, always called
func landed(_fall: float) -> void: pass
func flipped() -> void: pass
func on_stagger() -> void: pass

func go(s: String) -> void:
	state = s; st = 0.0; parry_open = false; due = 0.0
	if _sign: _sign.visible = false
	if s == "move": heat(0.0); _tokens.erase(self); _ask = 0.0
## The one way to begin an attack: state s is a wind-up of time seconds. A sign over the head says what comes and when, the body lights up in the same color.
## In ai: if st < due: still winding up. kind PARRY can also be punched back in the last third of it
func wind(s: String, kind: int, time: float, pitch := 1.0) -> void:
	go(s); due = time * Game.pace.tell; tell_kind = kind
	if _sign == null:
		_sign = MeshInstance3D.new(); _sign.mesh = Kit.quad_mesh(); _sign.material_override = Kit.material("tell"); _sign.top_level = true; _sign.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; _sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _sign.extra_cull_margin = 8.0; add_child(_sign)
	_sign.visible = true; _sign_pop = 0.0; _sign.set_instance_shader_parameter("kind", float(kind)); _sign.set_instance_shader_parameter("k", 0.0)
	for m in _meshes(): m.set_instance_shader_parameter("warn", WARN[kind])
	Audio.play("enemy_charge", center(), pitch * [1.25, .7, 1.0, 1.5][kind])
func winding() -> bool: return due > 0.0 and st < due
func sign_at() -> Vector3: return center() + Game.up * (maxf(radius, height if not flying else 0.0) * full_scale * .9 + 1.1 + (1.2 if aura else 0.0))
func heat(x: float) -> void:                       ## 0..1: the warning glow before an attack
	lights = x
	if absf(x - _heat) < 0.04 and not (x == 0.0 and _heat != 0.0): return
	_heat = x
	for m in _meshes(): m.set_instance_shader_parameter("charge", x)
func hurt_mult() -> float: return Game.enemy_damage_mult() * (1.0 - status.weaken.power if status.has("weaken") else 1.0)
func harm(amount: float, from := Vector3.INF) -> bool:          ## hurts the player, scaled by depth
	if P == null or not P.can_be_hit(): return false
	P.hurt(amount * hurt_mult(), center() if from == Vector3.INF else from, title); return true
func strike(amount: float, reach: float, at := Vector3.INF) -> bool:     ## melee contact
	return P != null and pc.distance_to(center() if at == Vector3.INF else at) < reach and harm(amount)
func sees() -> bool: return _sees
func seen() -> bool: return (center() - _cam).normalized().dot(_aim) > 0.55
## May it attack now? Few attack at once, and those behind your back must wait longer
func can_attack(weight := 1.0) -> bool:
	if P == null or P.dead or not _sees or P.invuln > 1.0: return false
	var on := seen(); _ask += get_physics_process_delta_time()
	if not on and _ask < 1.1: return false
	var sum := 0.0; var behind := 0
	for k in _tokens: sum += _tokens[k][0]; behind += 1 if _tokens[k][1] else 0
	if sum + weight > token_room() + (weight if _tokens.is_empty() else 0.0) or (not on and behind >= 2): return false
	_tokens[self] = [weight, not on]; _ask = 0.0; return true
func stagger(time: float) -> void:
	if is_boss: return
	stun = maxf(stun, time); _tokens.erase(self); go("move"); on_stagger()
func parried(p) -> void:                           ## the player hit it during parry_open
	if dead: return
	parry_open = false; var d: Vector3 = (center() - p.center()).normalized()
	stagger(1.6); velocity = Vector3.ZERO; FX.ring(center(), Color(1, 0.9, 0.4), 4.0, 0.35, d); Audio.play("shield_hit", center(), 1.4)
	var h := Hit.make(60.0 + max_hp * 0.25, "parry", center(), d); h.knock = 26.0; Combat.damage(self, h)
func take_hit(hit: Hit) -> float:
	if dead: return 0.0
	hit.damage *= guard
	if aura: aura.call("struck", hit)
	_struck = 0.0; var got := super(hit)
	var kick := push.length()
	if hit.knock > 14.0 and kick > 9.0 and not custom and knock_resist < .75:
		_thrown = .9
		if not flying and hit.dir.dot(Game.up) < .5: velocity += Game.up * minf(hit.knock * .22, 9.0) * (1.0 - knock_resist); _was_air = true
	if not dead and (hit.source == "melee" or hit.source == "slam" or got > max_hp * poise) and got > 3.0 and knock_resist < 0.75 and stun <= 0.0: stagger(0.3)
	return got
func die(hit: Hit = null) -> void:
	if dead: return
	_tokens.erase(self); if _sign: _sign.visible = false
	if aura: aura.call("fell", hit)
	Audio.play("enemy_die_big" if radius > 1.6 else "enemy_die", center(), randf_range(0.9, 1.12))
	Debris.burst(self, hit); super(hit)

func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 8.0); set_flash(_flash)
	if _sign and _sign.visible:
		if due <= 0.0 or st > due + .12: _sign.visible = false
		else: _sign_pop = minf(1.0, _sign_pop + delta * 7.0); _sign.global_position = sign_at() + get_global_transform_interpolated().origin - global_position; _sign.set_instance_shader_parameter("k", clampf(st / due, 0.0, 1.0)); _sign.set_instance_shader_parameter("pop", 1.0 + sin(_sign_pop * PI) * .35)
func _flip() -> void:                              ## gravity turned: keep the middle where it is, fall to the other side
	global_position += (_up - Game.up) * height; _up = Game.up; ground_up = Game.up; _place_shape()
	if not flying: velocity = Game.up * -2.0 + velocity * 0.5
	flipped()
func _physics_process(delta: float) -> void:
	if dead: return
	_facts(); age += delta; tick += 1
	if Game.up != _up: _flip()
	if not active:
		if age < spawn_time: model.visible = true; _pose(delta); return
		active = true; _mark = global_position
	_statuses(delta)
	if dead: return
	var slow := haste
	if status.has("freeze"): slow *= maxf(0.0, 1.0 - status.freeze.power)
	var d := delta * slow; up_direction = Game.up; st += d; _hop -= d; _turn_t -= d; _bend_t -= d
	if tick % 12 == 0: _sees = P != null and not P.dead and center().distance_to(pc) < 130.0 and _clear(center(), pc)
	if stun > 0.0:
		stun -= delta; heat(0.0); moving = Vector3.ZERO
		if not custom: steer(Vector3.ZERO, d, 30.0)
	elif due > 0.0:
		var k := clampf(st / due, 0.0, 1.0); heat(.3 + .7 * k); if tell_kind == PARRY: parry_open = k > .66
	if stun <= 0.0 and slow > 0.05: var u0 := Time.get_ticks_usec(); ai(d); prof[0] += Time.get_ticks_usec() - u0
	if dead: return
	_struck += delta; _thrown -= delta
	if not custom: var u1 := Time.get_ticks_usec(); _move(delta, slow); prof[1] += Time.get_ticks_usec() - u1
	if (tick + 3) % 20 == 0 and is_instance_valid(Game.arena) and Game.arena.is_out(global_position): _fell()
	if solid and P and not P.dead: _body(delta)
	if touch_damage > 0.0:
		_touch -= delta
		if _touch <= 0.0 and P and P.can_be_hit() and pc.distance_to(center()) < radius + 1.0: _touch = 0.8; P.hurt(touch_damage * (1.0 - status.weaken.power if status.has("weaken") else 1.0), center(), title)
	# far away or behind you: fewer animation steps
	var far := global_position.distance_squared_to(_cam); var every := 1 if far < 900.0 and (far < 100.0 or seen()) else 2 if far < 4900.0 else 3
	if tick % every == 0: var u2 := Time.get_ticks_usec(); _pose(d * every); prof[2] += Time.get_ticks_usec() - u2
func _move(delta: float, slow: float) -> void:
	var air := not flying and not is_on_floor()
	if air: velocity -= Game.up * Game.GRAVITY * delta * slow
	push = push.lerp(Vector3.ZERO, 1.0 - exp(-delta * (2.2 if air and _thrown > 0.0 else 6.0))); var fall := velocity.dot(Game.up); var keep := velocity; var pushed := slow != 1.0 or push.length_squared() > 0.25
	velocity = velocity * slow + push; move_and_slide()
	if pushed: velocity = keep
	if _thrown > 0.0 and push.length_squared() > 130.0: _crash()
	if flying: return
	if is_on_floor():
		var v := velocity.dot(Game.up)
		if v < 0.0: velocity -= Game.up * v
		if _was_air and fall < -3.0: landed(-fall)
		_was_air = false
	else: _was_air = true
## Bodies are solid: the player is pushed out of them, light ones give way, heads are good to jump from
func _body(_delta: float) -> void:
	var up := Game.up; var d := pc - center(); var y := d.dot(up); var f := d - up * y; var l := f.length(); var r := radius * .8 + .42; var tall := maxf(radius, height if not flying else 0.0) + .75
	if l > r or absf(y) > tall or P.dashing or P.hoisting or P.grappling: return
	if y > tall * .62 and P.velocity.dot(up) < 2.0 and not P.slamming:
		if _touch < .5: _touch = .5                  # no bite while you bounce off
		P.velocity += up * (11.0 - P.velocity.dot(up)) + (f / maxf(l, .1)) * 4.0; P._leave_ground(.1); push -= up * 2.0; Audio.play("land", pc, 1.4, -4.0); return
	var n := f / l if l > .05 else P.flat_forward() * -1.0; var gap := r - l; var share := clampf(mass / (mass + 1.6), .12, 1.0)
	P.shove(n * gap * share); global_position -= n * gap * (1.0 - share)
	var into := P.velocity.dot(n)
	if into < 0.0: P.velocity -= n * into * share; if into < -9.0: push += n * into * (1.0 - share) * 1.2
## Thrown against a wall or into friends: that hurts too
func _crash() -> void:
	var v := push.length()
	if is_on_wall():
		_thrown = 0.0; var n := get_wall_normal(); push = push.bounce(n) * .35; stagger(.8); FX.impact(center() - n * radius, n, color); FX.shake(.2, center()); Audio.play("slam", center(), 1.5, -6.0)
		var h := Hit.make(minf(v, 45.0) * 1.1, "world", center(), -n); h.can_crit = false; Combat.damage(self, h); return
	if tick % 3 == 0:
		for e in Game.enemies:
			if e == self or not is_instance_valid(e) or e.dead or not e is Foe or e._thrown > 0.0 or e.center().distance_to(center()) > radius + e.radius: continue
			var d: Vector3 = (e.center() - center()).normalized(); var h := Hit.make(minf(v, 45.0) * .8, "world", e.center(), d); h.knock = v * .5; h.can_crit = false; push *= .5; Combat.damage(e, h); return
func _fell() -> void:                              ## off the map. Thrown down by the player: dead
	if flying or _struck > 5.0 or is_boss: lost(); return
	Style.add(40.0, "OUT OF THE RING"); set_meta("out", true); hp = 0.0; die(Hit.make(1.0, "world", center(), -Game.up))
func lost() -> void:                               ## fell into the void: comes back
	global_position = Game.arena.spawn_point("air" if flying else "ground"); velocity = Vector3.ZERO; reset_physics_interpolation(); FX.spawn_in(center(), color, radius); _mark = global_position
func _pose(d: float) -> void:
	pose(d)
	if legs.is_empty() and cords.is_empty(): return
	var gt := model.global_transform; _inv = gt.affine_inverse()
	if legs:
		var on := is_on_floor() or not active or custom; var busy := [false, false]; var mv := velocity if not custom else moving
		for l in legs: if l.moving(): busy[l.group] = true
		for l in legs:
			if l.step(self, gt, _inv, mv, d, on, not busy[1 - l.group]) and heavy: FX.shake(0.12, l.foot); Audio.play("slam", l.foot, 1.7, -14.0)
	for c in cords: c.step(gt, _inv, d, age)

# ---- senses ----
static var _rq := PhysicsRayQueryParameters3D.new()
func cast(a: Vector3, b: Vector3) -> Dictionary:
	_rq.from = a; _rq.to = b; _rq.collision_mask = 1; return get_world_3d().direct_space_state.intersect_ray(_rq)
func _clear(a: Vector3, b: Vector3) -> bool: return cast(a, b).is_empty()
func player_ground() -> Vector3:                   ## the floor under the player
	var r := cast(pc, pc - Game.up * 30.0); return r.position if r else Vector3.INF
func flat(v: Vector3) -> Vector3: return v - Game.up * v.dot(Game.up)

# ---- walking ----
## want: wanted velocity. Goes around walls, jumps over gaps and up to platforms, never stands stuck
func walk(want: Vector3, delta: float, accel := 45.0) -> void:
	want = flat(want); moving = want
	if not is_on_floor(): steer(want * 0.6 + flat(velocity) * 0.4, delta, 6.0); _lazy = 0.0; _mark = global_position; return
	var sp := want.length()
	if sp > 0.5:
		if (tick + _slot) % 7 == 0: _probe(want / sp, sp)
		_lazy += delta
		if _lazy > 0.8:
			var gone := global_position.distance_to(_mark); _mark = global_position; _lazy = 0.0
			if gone < sp * 0.2: _unstick()
			elif gone > sp * 0.5: _tries = 0
	else: _lazy = 0.0; _mark = global_position
	if _turn_t > 0.0: want = want.rotated(Game.up, _turn)
	if (tick + _slot) % 6 == 0: _sep = flat(separation(radius * 2.0 + 2.2))
	steer(want + _sep * 7.0, delta, accel)
func _probe(d: Vector3, sp: float) -> void:
	var c := center(); var up := Game.up; var reach := radius + 1.0 + sp * 0.16; var r := cast(c, c + d * reach)
	if r and r.normal.dot(up) < 0.55:
		if _hop <= 0.0 and hops:             # low wall or step: jump onto it
			var top: Vector3 = r.position + d * (radius + 0.6); var t := cast(top + up * (climbs + 1.0), top - up * 1.0)
			if t and t.normal.dot(up) > 0.7 and (t.position - global_position).dot(up) < climbs and leap(t.position): return
		if _turn_t <= 0.1:
			for a in [0.7, 1.3, 1.9, 2.6]:
				if _clear(c, c + d.rotated(up, a * _side) * (reach + 2.0)): _turn = a * _side; _turn_t = 0.6; return
				if _clear(c, c + d.rotated(up, -a * _side) * (reach + 2.0)): _side = -_side; _turn = a * _side; _turn_t = 0.6; return
			_turn = PI; _turn_t = 0.5
		return
	var go_dir := d.rotated(up, _turn) if _turn_t > 0.0 else d; var e := global_position + go_dir * (radius * 0.6 + sp * 0.17) + up
	if cast(e, e - up * 4.5).is_empty():           # an edge
		if _hop <= 0.0 and hops:
			for k in [7.0, 11.0, 15.0, 20.0]:
				var q: Vector3 = global_position + go_dir * (k + radius) + up * 5.0; var f := cast(q, q - up * 12.0)
				if f and f.normal.dot(up) > 0.7 and leap(f.position): return
		velocity = velocity.lerp(Game.up * velocity.dot(up), 0.7); _turn = (_turn if _turn_t > 0.0 else 0.0) + 1.1 * _side; _turn_t = 0.45
	elif _hop <= 0.0 and hops and P and not P.dead and (pc - c).dot(up) > 3.5 and flat(pc - c).length() < 20.0 and (tick + _slot) % 3 == 0:
		var g := player_ground()                   # the player is on a platform: follow
		if g != Vector3.INF and (g - global_position).dot(up) > 2.0 and (g - global_position).dot(up) < climbs * 2.5: leap(g + flat(c - g).normalized() * 1.5)
## Jump along an arc to land at a point. False when it is not possible
func leap(to: Vector3, arc := 2.0, max_speed := 30.0) -> bool:
	var up := Game.up; var d := to - global_position; var y := d.dot(up); var h := d - up * y; var g := Game.GRAVITY
	var top := maxf(y, 0.0) + arc; var vy := sqrt(2.0 * g * top); var t := vy / g + sqrt(2.0 * (top - y) / g); var l := h.length()
	if l / t > max_speed: t = l / max_speed; vy = y / t + 0.5 * g * t
	if vy > 42.0: return false
	_hop = 1.3; velocity = h / t + up * vy; _was_air = true; global_position += up * 0.1; _lazy = 0.0; Audio.play("enemy_leap", center(), randf_range(0.9, 1.1)); return true
func _unstick() -> void:
	_tries += 1; _side = -_side; _hop = 0.0
	if _tries > 3: _tries = 0; FX.spawn_in(center(), color, radius); lost(); Audio.play("teleport", center()); return
	for i in 5:
		var q := global_position + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)) + Game.up * 7.0; var f := cast(q, q - Game.up * 14.0)
		if f and f.normal.dot(Game.up) > 0.7 and leap(f.position, 3.0): return
	leap(global_position, 4.0); _turn = randf_range(-PI, PI); _turn_t = 0.8

# ---- flying ----
func fly(to: Vector3, sp: float, delta: float, accel := 28.0) -> void:
	if Game.up.y > 0.0: to.y = maxf(to.y, -3.0)          # does not follow you into the void
	var c := center(); var d := to - c; var l := d.length(); var want := d / maxf(l, 0.01) * minf(sp, l * 2.2); moving = want
	var k := (tick + _slot) % 9
	if k == 0 and l > 2.0:
		var r := cast(c, c + d / l * minf(l, radius + 3.0 + sp * 0.35))
		if r: _bend = (r.normal + Game.up * (0.9 if r.normal.dot(Game.up) > -0.3 else -0.6) + (d / l).cross(Game.up) * 0.7 * _side).normalized() * sp; _bend_t = 0.35
	elif k == 4:
		var r := cast(c, c - Game.up * (radius + 2.5))
		if r: _bend = (want * 0.4 + Game.up * sp * 0.8); _bend_t = 0.16
	elif k == 7: _sep = separation(radius * 2.0 + 3.5)
	elif k == 2:
		_lazy += delta * 9.0
		if _lazy > 1.2:
			if want.length() > 4.0 and c.distance_to(_mark) < 0.6:
				_tries += 1; _side = -_side; _bend = Vector3(randf() - 0.5, randf() - 0.1, randf() - 0.5).normalized() * sp; _bend_t = 0.5
				if _tries > 4: _tries = 0; lost()
			else: _tries = 0
			_lazy = 0.0; _mark = c
	if _bend_t > 0.0: want = _bend
	steer(want + _sep * 8.0, delta, accel)
## A place around the player: angle drifts, so that flyers circle
func orbit(dist: float, high: float, turn: float) -> Vector3:
	var up := Game.up; var h := flat(center() - pc); h = h.normalized() if h.length() > 0.1 else Vector3.RIGHT
	return pc + h.rotated(up, turn * _side) * dist + up * high
func look(d: Vector3, delta: float, turn := 8.0) -> void: face(d if flying else flat(d), delta, turn)
## Shots in an even fan or ring. Returns them
func fan(dir: Vector3, count: int, angle: float, sp: float, dmg: float, from: Vector3, axis := Vector3.ZERO) -> Array[Shot]:
	var o: Array[Shot] = []; var ax := axis if axis != Vector3.ZERO else Game.up
	for i in count: o.append(shoot_at(from + dir.rotated(ax, (i - (count - 1) * 0.5) * angle), sp, dmg, from))
	return o
## The look of everything that cannot be parried
static func red(s: Shot) -> Shot: s.parryable = false; s.color = Color(1, 0.12, 0.12); s.look = "star"; return s
