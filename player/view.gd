class_name PlayerView extends Node3D
## Camera, arms and cable. Runs every drawn frame, apart from the physics steps, so that looking is instant and moving is smooth.
const EYE := 1.65
const EYE_LOW := 0.82
const REST := Vector3(0.28, -0.25, -0.3)
const LEFT := Vector3(-0.27, -0.255, -0.4)
var player: Player
var camera: Camera3D
var hand: Node3D
var right_arm: PlayerArm
var left_arm: PlayerArm
var eye := Vector3.ZERO            ## without shake: shots start here
var flip_roll := 0.0               ## the picture rolls back to upright after gravity flips
var _eye_h := EYE
var _glide := Vector3.ZERO         ## the body jumped (ledge, flip): the camera catches up
var _dip := 0.0
var _dip_v := 0.0
var _roll := 0.0
var _kick := 0.0                   ## recoil springs
var _kick_v := 0.0
var _kick_side := 0.0
var _hurt := Vector3.ZERO
var _hurt_v := Vector3.ZERO
var _shake_p := Vector3.ZERO
var _shake_r := Vector3.ZERO
var _fov := 0.0
var _bob := 0.0
var _bob_w := 0.0
var _sway := Vector2.ZERO
var _sway_v := Vector2.ZERO
var _yaw0 := 0.0
var _pitch0 := 0.0
var _vel := Vector3.ZERO
var _push := Vector3.ZERO
var _push_v := Vector3.ZERO
var _wall := 0.0                   ## a wall is right in front: pull the weapon in
var _switch := 0.0
var _slide := 0.0
var _pulse := 0.0
var _look_hold := 0.0
var _idle := 0.0
var _last_off := 0.0
# left hand
var _pose := ""                    ## "punch" "parry" "hook" "miss" "mantle" "slam"
var _pose_t := 0.0
var _left := Transform3D(Basis(), LEFT)
var _hooked := false
var grip := 1.0                    ## 1: the left hand holds the second gun of a pair, 0: it is free for the grapple, a punch or a parry
const GUN_DOWN := Vector3(-0.08, -0.5, 0.12)     ## where the left gun goes meanwhile, seen from its place
var cable: PlayerCable
var _marker: MeshInstance3D
var _marker_a := 0.0

func _init() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; top_level = true
	camera = Camera3D.new(); camera.near = 0.04; camera.far = 3000.0; camera.keep_aspect = Camera3D.KEEP_HEIGHT; add_child(camera)
	hand = Node3D.new(); hand.position = REST; camera.add_child(hand)
	right_arm = PlayerArm.new(); right_arm.right = true; hand.add_child(right_arm)
	left_arm = PlayerArm.new(); left_arm.position = LEFT; camera.add_child(left_arm)
	cable = PlayerCable.new(); add_child(cable)
	_marker = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE; _marker.mesh = q; _marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _marker.top_level = true
	var s := Shader.new(); s.code = MARK; var m := ShaderMaterial.new(); m.shader = s; _marker.material_override = m; _marker.visible = false; add_child(_marker)
const MARK := "shader_type spatial; render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled; global uniform vec4 accent_a : source_color; global uniform float world_time; uniform float a = 0.0; void fragment(){ vec2 p = UV * 2.0 - 1.0; float d = abs(p.x) + abs(p.y); float s = 0.72 - 0.22 * a; float line = smoothstep(0.07, 0.02, abs(d - s)); line *= step(0.16, min(abs(p.x), abs(p.y))) ; float dotty = smoothstep(0.12, 0.05, length(p)); ALBEDO = accent_a.rgb * 2.5; ALPHA = clamp(line + dotty, 0.0, 1.0) * a; }"
func _ready() -> void:
	camera.make_current(); _yaw0 = player.yaw; _fov = vertical_fov(Save.setting("fov")); camera.fov = _fov

static func vertical_fov(h: float) -> float: return rad_to_deg(2.0 * atan(tan(deg_to_rad(h) * 0.5) * 9.0 / 16.0))     ## the setting is horizontal at 16:9; wider screens see more

# ---- short signals from the player
func recoil(k: float) -> void: _kick_v += k * 9.0; _kick_side = randf_range(-1, 1) * k; _push_v.z += k * 1.5
func add_shake(o: Vector3, r: Vector3) -> void: _shake_p += o; _shake_r += r
func glide(d: Vector3) -> void: _glide = (_glide + d).limit_length(4.0)
func dip(x: float) -> void: _dip_v -= x * 2.2; _push_v.y -= x * 0.8
func step() -> void: pass
func pulse(x: float) -> void: _pulse = maxf(_pulse, x)
func snap() -> void:
	_glide = Vector3.ZERO; _eye_h = EYE; _vel = Vector3.ZERO; _yaw0 = player.yaw; _pitch0 = player.pitch; _place(); eye = camera.global_position
func flipped() -> void: flip_roll = wrapf(PI - flip_roll, -PI, PI); _pitch0 = player.pitch; pulse(1.0)
func switched() -> void: _switch = 1.0
func hurt_kick(from: Vector3, k: float) -> void:
	var d := (from - eye); var b := camera.global_basis; d = (d.normalized() if d.length() > 0.1 else -b.z)
	_hurt_v += Vector3(d.dot(b.z) * 0.8, 0.0, d.dot(b.x) * 1.5) * k * 1.6
func dash(dir: Vector3) -> void:
	var b := camera.global_basis; _push_v -= Vector3(dir.dot(b.x), dir.dot(b.y), dir.dot(b.z)) * 1.1; pulse(0.5)
func pose(p: String) -> void: _pose = p; _pose_t = 0.0
func punch() -> void: pose("punch"); _hurt_v += Vector3(-0.25, -0.35, 0.25)
func punch_hit() -> void: _hurt_v += Vector3(0.5, 0.3, -0.5); pulse(1.0)
func parry() -> void: pose("parry"); _hurt_v += Vector3(0.5, 0, 0); pulse(1.5)
func mantle() -> void:
	if _pose == "" : pose("mantle")
	_hurt_v += Vector3(-0.35, 0, 0.25)
func slam_start() -> void: pose("slam"); _hurt_v += Vector3(-0.5, 0, 0)
func hook(p: Vector3) -> void: pose("hook"); _hooked = true; cable.fire(p, player._g_fly)
func grab_miss() -> void: pose("miss")
func unhook() -> void:
	if _hooked: _hooked = false; cable.drop(); if _pose == "hook": pose("")

static func spring(x: float, v: float, k: float, damp: float, dt: float) -> Vector2:       ## stable for any frame time
	var n := maxi(1, ceili(dt / 0.008)); var h := dt / n
	for i in n: v += (-k * x - damp * v) * h; x += v * h
	return Vector2(x, v)
func _place() -> void:
	var p := player; var f := p.aim_dir(); var r := p.flat_right(); var b := Basis(r, r.cross(f), -f)
	var pos := p._p0.lerp(p._p1, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)) + p._up * _eye_h + _glide
	eye = pos
	b = b.rotated(f, flip_roll + _roll)
	b = b * Basis.from_euler(Vector3(_kick * 0.035 + _hurt.x * 0.12 + _shake_r.x, _kick_side * _kick * 0.008 + _hurt.y * 0.1 + _shake_r.y, _hurt.z * 0.14 + _shake_r.z))
	global_transform = Transform3D.IDENTITY; camera.global_transform = Transform3D(b.orthonormalized(), pos + p._up * _dip + b * _shake_p)

func _process(delta: float) -> void:
	if not is_instance_valid(player): return
	var p := player; var ts := maxf(Engine.time_scale, 0.001); var real := minf(delta / ts, 0.05)
	var dt := lerpf(delta, real, 0.55)                 # arms and camera springs slow down only half in slow time
	_pad_look(real)
	# ---- motion seen by the camera
	var v := p.velocity; var flat := v - p._up * v.dot(p._up); var sp := v.length(); var b0 := camera.global_basis; var local := b0.inverse() * v
	_eye_h = lerpf(_eye_h, EYE_LOW if p._low else EYE, 1.0 - exp(-dt * 16.0)); _glide *= exp(-dt * 13.0)
	flip_roll = flip_roll * exp(-real * 5.0) if absf(flip_roll) > 0.4 else move_toward(flip_roll, 0.0, real * 2.0)
	var d := spring(_dip, _dip_v, 190.0, 19.0, dt); _dip = clampf(d.x, -0.55, 0.3); _dip_v = d.y
	var k := spring(_kick, _kick_v, 260.0, 21.0, dt); _kick = clampf(k.x, -0.5, 3.0); _kick_v = k.y
	for a in 3:
		var hs := spring(_hurt[a], _hurt_v[a] * 10.0, 220.0, 18.0, dt); _hurt[a] = clampf(hs.x, -1.2, 1.2); _hurt_v[a] = hs.y / 10.0
	var tilt := 0.0
	if p.wallrunning != 0: tilt = p.wallrunning * 0.24
	elif p.sliding: tilt = -0.055
	elif p.dashing: tilt = -p._dash_dir.dot(b0.x) * 0.09
	else: tilt = -clampf(local.x / 30.0, -1.0, 1.0) * 0.045
	if p._g == 2: tilt -= clampf((p.grapple_point() - eye).normalized().dot(b0.x), -1, 1) * 0.1
	if p.dead: tilt = 0.9; _eye_h = lerpf(_eye_h, 0.35, 1.0 - exp(-real * 3.0))
	_roll = lerpf(_roll, tilt, 1.0 - exp(-dt * 9.0))
	_place(); _shake_p = Vector3.ZERO; _shake_r = Vector3.ZERO
	# ---- lens
	var fast := clampf((sp - 15.0) / 32.0, 0.0, 1.0); var want: float = Save.setting("fov") + (fast * 13.0 + (9.0 if p.dashing else 0.0) + (5.0 if p.slamming else 0.0) + (4.0 if Style.active else 0.0)) * Game.pace.fx - (5.0 if p.focusing else 0.0)
	_fov = lerpf(_fov, vertical_fov(minf(want, 150.0)), 1.0 - exp(-dt * (16.0 if p.dashing else 7.0))); camera.fov = _fov
	var lines := clampf((sp - 20.0) / 30.0, 0.0, 1.0); if p.dashing: lines = 1.0
	FX.speed_lines(lines * Game.pace.fx if Save.setting("speed_lines") and not p.dead else 0.0)
	_arms(dt, real, flat.length(), local); _mark(real)

func _pad_look(real: float) -> void:
	if not Game.playing() or player.dead: return
	var s := Input.get_vector("look_left", "look_right", "look_down", "look_up", 0.12); var l := s.length()
	if l < 0.01: _look_hold = 0.0; return
	_look_hold = minf(1.0, _look_hold + real * 2.2) if l > 0.92 else 0.0                  # at full tilt it speeds up
	var rate := pow(l, 1.9) * (3.6 + 3.0 * _look_hold) * float(Save.setting("pad_sens")); s = s / l * rate * Vector2(1.0, 0.72)
	if Save.setting("invert_y"): s.y = -s.y
	var e = Combat.nearest_enemy(eye + player.aim_dir() * 16.0, 22.0)
	if e and player.using_pad:                                                               # light help, pad only: slower over a target, and a small pull
		var d: Vector3 = e.center() - eye; var a := maxf(0.0, player.aim_dir().angle_to(d) - atan(e.radius / maxf(1.0, d.length())))
		var near := clampf(1.0 - a / 0.14, 0.0, 1.0); s *= 1.0 - 0.45 * near
		var b := camera.global_basis; d = d.normalized(); s += Vector2(d.dot(b.x), d.dot(b.y)) * 2.2 * near
	player.look(s.x * real, s.y * real)

func _arms(dt: float, real: float, flat: float, local: Vector3) -> void:
	var p := player; _idle += dt
	# sway: the arms lag behind the look
	var look := Vector2(wrapf(p.yaw - _yaw0, -PI, PI) * p._up.y, p.pitch - _pitch0); _yaw0 = p.yaw; _pitch0 = p.pitch
	_sway_v += look.limit_length(0.25) * 9.0
	for a in 2:
		var s := spring(_sway[a], _sway_v[a], 150.0, 17.0, dt); _sway[a] = clampf(s.x, -0.45, 0.45); _sway_v[a] = s.y
	# inertia: changes of speed push them
	var dv := (local - _vel).limit_length(30.0); _vel = local; _push_v -= dv * 0.016
	for a in 3:
		var s := spring(_push[a], _push_v[a], 170.0, 18.0, dt); _push[a] = clampf(s.x, -0.14, 0.14); _push_v[a] = s.y
	var run := p._grounded and not p.sliding and flat > 1.0; var wr := p.wallrunning != 0
	_bob_w = lerpf(_bob_w, clampf(flat / 15.0, 0.0, 1.2) if run or wr else 0.0, 1.0 - exp(-dt * 10.0)); _bob += dt * clampf(flat, 6.0, 22.0) * 0.72
	var bob := Vector3(cos(_bob) * 0.012, -absf(sin(_bob)) * 0.016 + 0.008, 0) * _bob_w
	var breathe := Vector3(0, sin(_idle * 1.7) * 0.003, 0)
	_slide = lerpf(_slide, 1.0 if p.sliding else 0.0, 1.0 - exp(-dt * 12.0)); _switch = move_toward(_switch, 0.0, dt * 5.5)
	# room in front of the weapon
	var block := 0.0; var q := PhysicsRayQueryParameters3D.create(eye, eye + p.aim_dir() * 1.35, 1); var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r: block = clampf(1.0 - eye.distance_to(r.position) / 1.35, 0.0, 1.0)
	_wall = lerpf(_wall, block, 1.0 - exp(-dt * 14.0))
	var sw := _switch * _switch
	hand.position = REST + bob + breathe + _push + Vector3(-_sway.x * 0.1, -_sway.y * 0.08, _kick * 0.055 + _wall * 0.3) + Vector3(-0.05, 0.03, 0.03) * _slide + Vector3(0.0, -0.32, 0.1) * sw + Vector3(0, -0.05, 0) * _wall
	hand.rotation = Vector3(_kick * 0.085 - _sway.y * 0.5 + _push.y * 0.6 - sw * 1.1 + _wall * 0.45, _sway.x * 0.55 + _push.x * 0.8, _sway.x * 0.4 + _slide * 0.38 - _roll * 0.35 + cos(_bob) * 0.012 * _bob_w)
	_left_arm(dt, real, bob)
	_pulse = move_toward(_pulse, 0.0, real * 1.8)
	var g := 1.0 + _pulse * 2.0 + (1.2 if p.focusing else 0.0)
	right_arm.step(dt, g, "grip", p._parry); left_arm.step(dt, g + (1.5 if p._parry > 0.0 else 0.0), _finger_pose(), p._parry)
func _holds() -> bool: return is_instance_valid(player.weapon) and player.weapon.in_left_hand()
func _finger_pose() -> String:
	if _pose == "" and _holds(): return "grip"
	match _pose:
		"punch", "slam": return "fist"
		"parry": return "flat"
		"hook": return "open" if _pose_t < 0.1 or not _hooked else "grab"
		"miss": return "open"
		"mantle": return "flat"
	if player.wallrunning == -1: return "flat"
	return "open" if player.focusing else "rest"
func _left_arm(dt: float, real: float, bob: Vector3) -> void:
	var p := player; _pose_t += real; var t := _pose_t; var pos := LEFT; var rot := Vector3(0.25, -0.25, 0.25); var rate := 16.0
	match _pose:
		"punch":                                         # out at once, back with ease
			if t < 0.15: pos = Vector3(-0.06, -0.1, -0.66); rot = Vector3(0.36, -0.42, 0.75); rate = 60.0
			elif t < 0.2: rate = 20.0; pos = Vector3(-0.1, -0.14, -0.58); rot = Vector3(0.34, -0.4, 0.6)
			else: _pose = ""
		"parry":
			if t < 0.28: pos = Vector3(-0.07, -0.1, -0.52); rot = Vector3(1.25, 0.25, 0.25); rate = 60.0
			else: _pose = ""
		"hook":
			if _hooked:
				var l := camera.global_basis.inverse() * (p.grapple_point() - camera.global_position); l = l.normalized()
				if l.z > -0.25: l.z = -0.25; l = l.normalized()
				pos = Vector3(-0.2, -0.17, -0.18) + l * 0.36; rot = Vector3(asin(clampf(l.y, -1, 1)), -atan2(l.x, -l.z), 0.6); rate = 40.0
		"miss":
			if t < 0.2: pos = Vector3(-0.2, -0.15, -0.5); rot = Vector3(0.3, 0, 0.2); rate = 40.0
			else: _pose = ""
		"mantle":
			if t < 0.22: pos = Vector3(-0.2, -0.36 - t * 0.6, -0.5); rot = Vector3(0.1, -0.3, 0.1); rate = 30.0
			else: _pose = ""
		"slam":
			if p.slamming: pos = Vector3(-0.2, -0.1, -0.5); rot = Vector3(-0.9, -0.2, 0.3); rate = 30.0
			elif t > 0.12: _pose = ""
	if _pose == "":
		if p.wallrunning == -1: pos = Vector3(-0.44, -0.08, -0.42); rot = Vector3(0.9, 0.55, 1.0)
		elif p.sliding: pos = LEFT + Vector3(0.0, 0.05, -0.05); rot = Vector3(0.35, -0.1, -0.1)
		elif p.focusing: pos = LEFT + Vector3(0.07, 0.11, -0.08); rot = Vector3(0.9, -0.2, 0.25)
		elif p.dashing: pos = LEFT + Vector3(-0.05, -0.05, 0.12)
		elif not p._grounded: pos = LEFT + Vector3(-0.03, 0.05, 0.0); rot = Vector3(0.4, -0.3, 0.1)
		pos += Vector3(-bob.x, bob.y, 0) * 1.3
	pos += _push * 0.8 + Vector3(-_sway.x * 0.07, -_sway.y * 0.06, _wall * (0.16 if _pose == "" else 0.0))
	var w := 1.0 - exp(-maxf(dt, real * 0.7) * rate)
	_left.origin = _left.origin.lerp(pos, w); _left.basis = Basis(_left.basis.get_rotation_quaternion().slerp(Quaternion.from_euler(rot), w)); left_arm.transform = Transform3D(_left.basis.scaled(Vector3.ONE * 1.2), _left.origin)
	if _holds():                                         # the mirror image of the right hand, and both move as one
		grip = move_toward(grip, 1.0 if _pose == "" else 0.0, real * (7.0 if _pose == "" else 16.0)); var e := smoothstep(0.0, 1.0, grip)
		var g := hand.transform * Transform3D(Basis(), Vector3(-2.0 * hand.position.x, 0, 0) + GUN_DOWN * (1.0 - e)); left_arm.transform = left_arm.transform.interpolate_with(g, e)
	else: grip = 1.0
	cable.update(left_arm.palm(), p.grapple_point() if p._g > 0 else cable.end, real)

func _mark(real: float) -> void:                      ## shows which anchor the grapple will take
	var h := player.grapple_hint; var on: bool = not h.is_empty() and h.kind != "world" and not player.dead and is_instance_valid(h.node)
	_marker_a = move_toward(_marker_a, 1.0 if on else 0.0, real * 9.0); _marker.visible = _marker_a > 0.01
	if on: _marker.global_position = h.node.center() if h.kind == "enemy" else h.node.global_position
	if _marker.visible:
		var d := _marker.global_position.distance_to(eye); _marker.global_basis = (camera.global_basis * Basis(Vector3.FORWARD, _idle * 1.5)).scaled(Vector3.ONE * (0.25 + d * 0.055)); _marker.material_override.set_shader_parameter("a", _marker_a)
