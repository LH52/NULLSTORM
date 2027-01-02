class_name Weapon extends Node3D
## Base of every weapon. It is a child of the camera's hand node. Subclasses build a viewmodel under rig in build(), move it in animate() and act in tick().
var id := ""
var title := ""
var color := Color.CYAN
var damage := 10.0
var rate := 8.0               ## shots per second
var heat_per_shot := 0.04     ## heat reaches 1: overheated until it is cool. Overdrive: no heat
var cool_rate := 0.45         ## slower just after a shot, faster when not in hand: switching pays
var heat := 0.0
var overheated := false
var level := 1                ## 1..5, raised by finding the weapon again
var evolved := false          ## at level 5, with a special upgrade. Changes how it works
var player: Player
var muzzle: Node3D
var cool := 0.0               ## time until the next shot
var alt_cool := 0.0
var alt_time := 1.0
var charge := 0.0             ## 0..1, what the weapon is charging (rail, locks, eaten mass, ...). The HUD may show it
var tip: Node3D               ## the point of the model where shots leave; muzzle is kept on the same place on screen
var rig: Node3D               ## all visible parts
var color2 := Color(1, 0, 0.8)
var mats: Array[ShaderMaterial] = []
var t := 0.0                  ## animation clock
var flash := 0.0              ## 1 on a shot, falls fast
var held := false
var _idle := 1.0
var _draw := 1.0
var _hide := 0.0
var _p := Vector3.ZERO
var _pv := Vector3.ZERO
var _r := Vector3.ZERO
var _rv := Vector3.ZERO
var rest_pos := Vector3.ZERO
var rest_rot := Vector3.ZERO   ## degrees

func build() -> void: pass
func animate(_delta: float) -> void: pass      ## each drawn frame while visible
func tick(_delta: float, _fire: bool, _fire_now: bool, _alt: bool, _alt_now: bool) -> void: pass     ## held / just pressed. Called each physics frame while in hand
func hint() -> Array: return []                ## [text, color] under the crosshair, if the player must know what comes next
func background(_delta: float) -> void: pass    ## called when not in hand
func equipped() -> void: pass
func unequipped() -> void: pass
func on_evolve() -> void: pass

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	muzzle = Node3D.new(); muzzle.position = Vector3(0, 0, -0.8); add_child(muzzle)
	_rebuild(); visibility_changed.connect(_seen)
func _rebuild() -> void:
	if rig: rig.queue_free()
	mats.clear(); rig = Node3D.new(); add_child(rig); tip = Node3D.new(); tip.position = Vector3(0, 0, -0.8); rig.add_child(tip)
	build()
	for m in rig.find_children("*", "GeometryInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_draw = 0.0; _pose()
## The final form. Called once by the upgrades at level 5
func evolve() -> void:
	if evolved: return
	evolved = true; level = maxi(level, 5); title = WeaponDB.LIST.get(id, {}).get("evolve_title", title); heat = 0.0; overheated = false
	on_evolve(); _rebuild(); _draw = -0.6
	sfx("evolve")
	if is_inside_tree(): FX.flash(color, 0.5, 0.4); FX.ring(player.center(), color, 9.0, 0.7, Game.up); FX.shake(0.5)
func step(delta: float, in_hand: bool, fire := false, fire_now := false, alt := false, alt_now := false) -> void:
	cool = maxf(0.0, cool - delta); alt_cool = maxf(0.0, alt_cool - delta); _idle += delta
	heat = maxf(0.0, heat - cool_rate * delta * (1.5 if overheated else 1.35 if not in_hand else 0.3 if _idle < 0.35 else 1.0))
	if Style.active: heat = 0.0
	if overheated and heat <= 0.0: overheated = false
	if in_hand != held:
		held = in_hand
		if held: equipped()
		else: unequipped()
	_place_muzzle()
	if in_hand: tick(delta, fire, fire_now, alt, alt_now)
	else: background(delta)
func in_left_hand() -> bool: return false         ## true: a second gun sits in the left hand. That hand lets go of it to grapple or punch, see free_hand()
## 0: the left hand holds its gun, 1: it is busy and the gun hangs out of sight
func free_hand() -> float: return 1.0 - player.view.grip if is_instance_valid(player) and player.view else 0.0
func ready_to_fire() -> bool: return cool <= 0.0 and not overheated
## Call for each shot: handles fire rate, heat, recoil, sound and the event
func fired(alt := false, kick := 0.6, sound := "") -> void:
	if alt: alt_cool = alt_time
	else:
		cool = 1.0 / (rate * player.stats.v("fire_rate") * (1.35 if Style.active else 1.0))
		add_heat(heat_per_shot)
	player.recoil(kick); FX.muzzle(muzzle.global_position, color, player.aim_dir()); flash = 1.0
	sfx(sound if sound != "" else id, null, randf_range(0.95, 1.05)); Events.weapon_fired.emit(self, alt)
func add_heat(x: float) -> void:
	_idle = 0.0
	if Style.active: return
	heat += x * player.stats.v("heat")
	if heat >= 1.0: heat = 1.0; overheated = true; sfx("overheat"); jolt(0.02, 3.0)
func power() -> float: return damage * (1.0 + 0.25 * (level - 1))
func shots() -> int: return 1 + int(player.stats.v("shot_count"))
func area() -> float: return player.stats.v("area")
func haste() -> float: return player.stats.v("fire_rate") * (1.35 if Style.active else 1.0)
func spread_dir(degrees: float, i := 0, n := 1) -> Vector3:      ## i of n: an even fan when there are several shots
	var d := player.aim_dir(); var s := deg_to_rad(degrees * player.stats.v("spread")); var b := Basis.looking_at(d, Game.up if absf(d.dot(Game.up)) < 0.98 else Vector3.RIGHT)
	var yaw := (i - (n - 1) / 2.0) * deg_to_rad(3.0) if n > 1 else 0.0
	return (d.rotated(b.y, yaw + randf_range(-s, s)).rotated(b.x, randf_range(-s, s))).normalized()
func projectile(dir: Vector3, speed: float, dmg: float) -> Shot:    ## a friendly shot with the player's stats. Change it, then Shots.fire(it)
	var s := Shot.new(); s.friendly = true; s.pos = player.aim_from() + dir * 0.6; s.vel = dir * speed * player.stats.v("shot_speed"); s.damage = dmg; s.source = id; s.color = color; s.off = muzzle.global_position - s.pos
	s.pierce = int(player.stats.v("pierce")); s.bounce = int(player.stats.v("bounce")); s.homing = player.stats.v("homing")
	return s

# ---- helpers for the types ----
func prop(pos: Vector3, life: float, ticker := Callable()) -> WpnProp: var o := WpnProp.make(world(), pos, life, ticker); o.maker = self; return o
func new_target(r: float) -> WpnTarget: var o := WpnTarget.new(r); o.maker = self; return o
func world() -> Node: return Game.arena if is_instance_valid(Game.arena) else player.get_parent()
func make_hit(dmg: float, pos := Vector3.ZERO, dir := Vector3.FORWARD, knock := 4.0, proc := 1.0, element := "") -> Hit:
	var h := Hit.make(dmg, id, pos, dir); h.knock = knock; h.proc = proc; h.element = element; return h
func aim(length := 120.0, width := 0.0) -> Dictionary: return Combat.ray(player.aim_from(), player.aim_from() + player.aim_dir() * length, [], width)
func wall(a: Vector3, d: Vector3, l: float) -> Vector3:          ## where the world stops a line
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + d * l, 1)); return r.position if r else a + d * l
func alive(e) -> bool: return is_instance_valid(e) and not e.dead
func near(pos: Vector3, r: float) -> Array:                       ## living enemies that touch a sphere
	var o := []
	for e in Game.enemies: if alive(e) and e.center().distance_to(pos) < r + e.radius: o.append(e)
	return o
func on_line(a: Vector3, b: Vector3, w: float) -> Array:          ## living enemies that touch a thick line
	var o := []
	for e in Game.enemies:
		if alive(e):
			var c: Vector3 = e.center()
			if Geometry3D.get_closest_point_to_segment(c, a, b).distance_to(c) < w + e.radius: o.append(e)
	return o
func in_cone(degrees: float, length: float, sight := true) -> Array:      ## sorted: closest to the crosshair first
	var o := []; var f := player.aim_from(); var d := player.aim_dir(); var k := cos(deg_to_rad(degrees))
	for e in Game.enemies:
		if not alive(e): continue
		var v: Vector3 = e.center() - f; var l := v.length()
		if l > length + e.radius: continue
		var dt := v.dot(d) / maxf(l, 0.01) + minf(0.3, e.radius / maxf(l, 0.5) * 0.3)
		if dt > k and (not sight or Combat.sees(f, e.center())): o.append([-dt, e])
	o.sort_custom(func(x, y): return x[0] < y[0])
	return o.map(func(x): return x[1])
func rocket_jump(pos: Vector3, radius: float, strength: float) -> void:   ## own explosions throw the player and never hurt
	var d := player.center() - pos
	if d.length() < radius: player.impulse((d.normalized() + Game.up * 0.35).normalized() * strength * (1.0 - 0.5 * d.length() / radius))

## detail sounds of the weapons, made from the sounds of the game: [name, pitch, volume]
const SFX := {"arc_lock": ["laser_sight", 1.6, -4], "arc_node": ["arc_alt", 1, 0], "arc_sky": ["meteor", 1.5, -4], "blade_dash": ["dash", 1.2, 3], "blade_heavy": ["blade", .7, 4], "blade_hit": ["punch_hit", 1.3, -2], "blade_mark": ["laser_sight", 1.3, 0], "blade_finish": ["blade_alt", 1.5, 4], "blade_tear": ["glass", .8, 1], "chaos_bust": ["ui_deny", .6, 6], "chaos_clone": ["summon", 1.3, 0], "chaos_dice": ["land_hard", 1.3, 0], "chaos_fall": ["boss_laser", 1.8, -12], "chaos_fish": ["pickup_focus", 1.2, 0], "chaos_gravity": ["gravity_flip", 1.3, -5], "chaos_jackpot": ["card_legendary", 1, 4], "chaos_laser": ["sun", 1.2, 0], "chaos_meteor": ["meteor", 1, -1], "chaos_piano": ["boss_slam", 1.2, -2], "chaos_reel": ["ui_hover", 1, 14], "chaos_roll": ["explode_small", 1, 0], "chaos_slam": ["slam", 1, 0], "chaos_sun": ["sun_charge", 1, 0], "chaos_win": ["card_rare", 1, 4], "chaos_zap": ["arc", 1.2, 0], "pulse_charge": ["singularity_charge", 1.7, 0], "rail_perfect": ["hit_crit", .8, 10], "rail_ready": ["hit_crit", 1.5, 6], "rail_smite": ["meteor", 1.25, -2], "rail_toss": ["glass", 1.4, 2], "saw_bounce": ["shield_hit", 1.4, 0], "saw_catch": ["grapple_hit", 1.5, 0], "saw_cut": ["hit", 1.3, 6], "saw_fling": ["saw", .7, 4], "saw_hot": ["hit_crit", 1.1, 4], "shatter_boom": ["explode_big", 1, 0], "singularity_boom": ["collapse", .8, 2], "singularity_pull": ["wind", 1, -10], "sun_start": ["sun_charge", 1.5, -3], "swarm_boom": ["explode_big", 1.1, 0], "swarm_lock": ["laser_sight", 1.5, 0], "swarm_ride": ["boost", 1, -4]}
func sfx(sound: String, pos = null, pitch := 1.0, volume := 0.0) -> void:
	var m: Array = SFX.get(sound, [sound, 1.0, 0.0]); Audio.play(m[0], pos, pitch * m[1], volume + m[2])

# ---- viewmodel ----
func part(mesh: Mesh, mat: Material, parent: Node3D = null, pos := Vector3.ZERO, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = mat; m.position = pos; m.rotation_degrees = rot; m.scale = sc; (parent if parent else rig).add_child(m); return m
func pivot(pos := Vector3.ZERO, rot := Vector3.ZERO, parent: Node3D = null) -> Node3D:
	var p := Node3D.new(); p.position = pos; p.rotation_degrees = rot; (parent if parent else rig).add_child(p); return p
func mat(kind: String, params := {}) -> ShaderMaterial:           ## a viewmodel material that gets heat, charge, flash and the draw effect
	if not params.has("glow"): params.glow = color
	var m := WpnMat.make(kind, params); mats.append(m); return m
func jolt(back: float, up := 0.0, roll := 0.0, side := 0.0) -> void:      ## recoil of the model: meters back, degrees up
	_pv += Vector3(side, 0, back) * 30.0; _rv += Vector3(up, side * 200.0, roll) * 30.0
func screen_point(n: Node3D) -> Vector3:      ## the place in the world that looks the same as this part of the viewmodel
	var cam := player.camera
	if cam == null: return n.global_position
	var x := cam.global_transform; var v := x.affine_inverse() * n.global_position; var k := absf(cam.get_camera_projection()[1][1]) * tan(deg_to_rad(WpnMat.VM_FOV / 2))
	return x * Vector3(v.x / k, v.y / k, v.z)
func _place_muzzle() -> void:
	if is_instance_valid(tip) and tip.is_inside_tree(): muzzle.global_position = screen_point(tip)
func _seen() -> void:
	if visible and _hide <= 0.0: _draw = 0.0; sfx("weapon_swap"); _pose()
	elif not visible and _hide <= 0.0 and is_instance_valid(player) and player.weapon != self and is_visible_in_tree() == false and get_parent().is_visible_in_tree():
		_hide = 0.09; _reshow.call_deferred()                     # stays for a moment to fly out of the picture
func _reshow() -> void:
	if player.weapon == self: _hide = 0.0; return
	visible = true
func _pose() -> void:
	var d := clampf(_draw / 0.18, 0.0, 1.0); var e := 1.0 - pow(1.0 - d, 3.0); var h := 1.0 - _hide / 0.09 if _hide > 0.0 else 0.0
	rig.position = rest_pos + _p + Vector3(0.1 * (1 - e) + 0.15 * h, -0.42 * (1 - e) - 0.5 * h * h, 0.18 * (1 - e))
	rig.rotation_degrees = rest_rot + _r + Vector3(-38.0 * (1 - e) - 40.0 * h, 30.0 * (1 - e), -50.0 * (1 - e) + 30.0 * h)
func _process(delta: float) -> void:
	if _hide > 0.0:
		_hide -= delta
		if _hide <= 0.0 or player.weapon == self:
			if player.weapon == self: _hide = 0.0; _draw = 0.0
			else: _hide = 0.001; visible = false; _hide = 0.0; return
	if not is_visible_in_tree(): return
	_draw += delta; flash = maxf(0.0, flash - delta * 9.0); t += delta
	var left := minf(delta, 0.1)
	while left > 0.0:
		var s := minf(left, 0.012); left -= s
		_pv += (-_p * 520.0 - _pv * 30.0) * s; _p += _pv * s; _rv += (-_r * 420.0 - _rv * 26.0) * s; _r += _rv * s
	_p = _p.clamp(Vector3.ONE * -0.25, Vector3.ONE * 0.25); _r = _r.clamp(Vector3.ONE * -60.0, Vector3.ONE * 60.0)
	_pose(); animate(delta)
	var shake := 0.004 * clampf(maxf(charge, heat - 0.5) * 1.5 - 0.5, 0.0, 1.0)
	if shake > 0.0: rig.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake
	var asm := clampf(_draw / 0.3, 0.0, 1.0); var hot := maxf(heat, 0.75 + 0.25 * sin(t * 30.0) if overheated else 0.0)
	for m in mats: m.set_shader_parameter(&"heat", hot); m.set_shader_parameter(&"charge", charge); m.set_shader_parameter(&"assemble", asm); m.set_shader_parameter(&"flash", flash)
	_place_muzzle()
