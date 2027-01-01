extends Foe
## Rift eel: a long flying worm that swims around you, spits from its sides, then dives straight through you. Parry the head, or shoot the glowing tail.
const N := 13
const GAP := 1.05
var _seg: Array[Node3D] = []
var _body: Array[StaticBody3D] = []
var _path := PackedVector3Array()
var jaw: Node3D
var jaw2: Node3D
var _cool := 2.5
var _swim := 0.0
var _vel := Vector3.FORWARD
var _tell: MeshInstance3D
var _spit := 0
func _init() -> void: title = "RIFT EEL"; max_hp = 170.0; radius = 1.15; flying = true; speed = 19.0; touch_damage = 0.0; credits = 10; color = Color(0.0, 0.75, 1.0); second = Color(1, .3, .9); knock_resist = .8; poise = .45; spawn_time = 1.0
func build() -> void:
	custom = true; _vel = Vector3(randf() - .5, 0, randf() - .5).normalized() * speed
	part(model, Kit.made("eel_head", func(k: Kit):
		k.rails = 0b001001; k.loft([[Vector3(0, 0, .9), .5, .45], [Vector3(0, .1, .2), .75, .6], [Vector3(0, .15, -.5), .62, .42], [Vector3(0, .1, -1.3), .3, .16], [Vector3(0, .0, -1.7), .05, .04]], 6, .5)
		k.mirror = true; k.blade([Vector3(.5, .3, .3), Vector3(1.2, .7, .8), Vector3(1.5, .7, 1.9)], .26, .2); k.blade([Vector3(.3, .5, .3), Vector3(.5, 1.1, .9), Vector3(.45, 1.3, 1.9)], .2, .2); k.paint(1, 0); k.gem(Vector3(.48, .25, -.55), Vector3(.09, .12, .28), 5, Vector3.RIGHT)))
	halo(model, Vector3(0, .2, -.8), 2.6)
	for s in [-1.0, 1.0]:
		var j := pivot(model, Vector3(.35 * s, -.15, .1)); part(j, Kit.made("eel_jaw%d" % s, func(k: Kit): k.blade([Vector3(0, 0, 0), Vector3(.4 * s, -.15, -.9), Vector3(.1 * s, -.1, -2.0)], .2, .5); k.paint(1, 0); for i in 4: k.loft([[Vector3((.28 - i * .03) * s, -.1, -.6 - i * .3), .05, .05], [Vector3((.02 - i * .0) * s, -.1, -.75 - i * .3), 0, 0]], 4)))
		if s < 0: jaw = j
		else: jaw2 = j
	for i in N:
		var tail := i == N - 1; var f := 1.0 - pow(float(i) / N, 1.8) * .72; var n := pivot(self); n.top_level = true; n.scale = Vector3.ONE * .01; _seg.append(n)
		part(n, Kit.made("eel_tail" if tail else "eel_seg%d" % (i % 3), func(k: Kit):
			if tail: k.paint(1, 0, 1, 1); k.gem(Vector3(0, 0, .3), Vector3(.75, .9, .75), 6, Vector3.BACK); k.paint(0, 1.5); k.mirror = true; k.blade([Vector3(.2, 0, .4), Vector3(1.4, 0, 1.2), Vector3(1.9, 0, 2.8)], .5, .12); k.mirror = false; k.blade([Vector3(0, .2, .4), Vector3(0, 1.2, 1.2), Vector3(0, 1.5, 2.6)], .4, .12, Vector3.RIGHT)
			else:
				k.rails = 0b00100100; k.loft([[Vector3(0, 0, -.5), .36, .34], [Vector3(0, .05, -.2), .68, .62], [Vector3(0, 0, .45), .46, .42]], 8, .5); k.paint(1, 0); k.loft([[Vector3(0, 0, -.62), .34, .34], [Vector3(0, 0, -.45), .34, .34]], 8, .5); k.paint(0, 1.2); k.blade([Vector3(0, .5, -.25), Vector3(0, 1.0, .1), Vector3(0, 1.15, .7)], .2, .2, Vector3.RIGHT)
				if i % 3 == 0: k.mirror = true; k.blade([Vector3(.5, 0, -.2), Vector3(1.3, .15, .2), Vector3(1.7, .0, 1.1)], .28, .15)))
		n.set_meta("f", 1.0 if tail else f)
		if i % 2 == 0 or tail:       # the body can be hit too, less than the head; the tail more
			var b := StaticBody3D.new(); b.collision_layer = 4; b.collision_mask = 0; var c := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = 1.0 if tail else .95 * f; c.shape = s; b.add_child(c); b.set_meta("hurt", self); b.set_meta("weak", 2.2 if tail else .6); b.top_level = true; add_child(b); _body.append(b); b.set_meta("i", i)
	halo(_seg[N - 1], Vector3(0, 0, .3), 2.6, second); _tell = beam(color, .6)
	_path.resize(N * 4 + 4)
	for i in _path.size(): _path[i] = global_position - _vel.normalized() * i * GAP * .25
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length(); var want := Vector3.ZERO; var turn := 2.4; var sp := speed
	match state:
		"move":
			_swim += delta; var t := orbit(21.0, 9.0 + sin(_swim * .9 + _slot) * 6.0, .8); want = (t - center()).normalized(); want += Game.up.cross(want).normalized() * sin(_swim * 3.0) * .45
			if _cool <= 0.0 and l < 55.0 and can_attack(2.0): go("spit" if _spit % 2 == 0 else "coil"); _spit += 1; if state == "coil": Audio.play("enemy_charge", center(), .8)
		"spit":                          # broadside, one pair of orbs after another along the body
			want = (orbit(18.0, 6.0, 1.1) - center()).normalized(); sp *= .8; var i := int(st / .11)
			heat(.6)
			if i < N - 1 and i != int((st - delta) / .11):
				var p := _seg[i].global_position; var s := shoot_at(pc + pv * .35, 21.0, 8.0, p); s.size = 1.4; if i % 3 == 0: Audio.play("enemy_shoot", p, 1.1, -4.0)
			if st > 1.6: _cool = randf_range(1.6, 2.6); go("move")
		"coil":                          # stops, rears up, opens its jaws
			want = d.normalized(); sp = 4.0; turn = 7.0; heat(minf(1.0, st / .7)); aim_beam(_tell, center(), center() + _vel.normalized() * minf(l + 12.0, 60.0), .05 + st * .1, .8)
			if st > .75: _tell.visible = false; go("dive"); parry_open = true; heat(1.0); _vel = (pc + pv * clampf(l / 50.0, .1, .6) - center()).normalized() * 50.0; Audio.play("enemy_leap", center(), .6)
		"dive":
			want = d.normalized() if l > 9.0 and st < .5 else _vel.normalized(); turn = .7; sp = 52.0
			if strike(18.0, 2.6): parry_open = false; P.impulse(_vel.normalized() * 12.0 + Game.up * 7.0)
			if st > 1.15 or (st > .3 and not _clear(center(), center() + _vel.normalized() * 4.0)): _cool = randf_range(1.5, 2.5); go("move")
	if stun > 0.0: return
	_go(want, sp, turn, delta)
func _go(want: Vector3, sp: float, turn: float, delta: float) -> void:
	var c := center(); var dir := _vel.normalized()
	if (tick + _slot) % 4 == 0 and _bend_t <= 0.0:
		var r := cast(c, c + dir * (4.0 + sp * .22)); if r: _bend = (r.normal * 1.2 + Game.up * (.6 if r.normal.dot(Game.up) > -.3 else -.4) + dir * .4).normalized(); _bend_t = .3
	if _bend_t > 0.0: want = _bend; turn = maxf(turn, 7.0)
	if want.length() > .01:
		want = want.normalized(); var a := dir.angle_to(want)
		if a > .01 and a < 3.1: dir = dir.slerp(want, minf(1.0, turn * delta / a)).normalized()
		elif a >= 3.1: dir = dir.rotated(Game.up, .1)
	_vel = dir * lerpf(_vel.length(), sp, 1.0 - exp(-delta * 5.0)); velocity = _vel; moving = _vel; push = push.lerp(Vector3.ZERO, 1.0 - exp(-delta * 5.0))
	global_position += (_vel + push) * delta
func on_stagger() -> void: _tell.visible = false; _cool = 1.5
func parried(p) -> void: super(p); _vel = (center() - p.center()).normalized() * 20.0
func pose(delta: float) -> void:
	if stun > 0.0: global_position += Vector3(sin(age * 31.0), cos(age * 27.0), sin(age * 23.0)) * .03
	look(_vel, delta, 18.0); var open := .15 + lights * .75; jaw.rotation.y = lerpf(jaw.rotation.y, open, .2); jaw2.rotation.y = -jaw.rotation.y
	var c := global_position; var step := GAP * .25
	if _path[0].distance_to(c) > 12.0: for i in _path.size(): _path[i] = c + model.global_basis.z.normalized() * i * step
	var n := 0                           # lay down path points at equal distance
	while _path[0].distance_to(c) > step and n < 12: _path.insert(0, _path[0].move_toward(c, step)); _path.resize(N * 4 + 4); n += 1
	var grow := clampf(age / spawn_time, .02, 1.0); var k := clampf(_path[0].distance_to(c) / step, 0.0, 1.0)
	for i in N:
		var j := (i + 1) * 4 - 1; var p := _path[j].lerp(_path[j - 1], k); var q := _path[j - 3].lerp(_path[maxi(j - 4, 0)], k); var dir := q - p; var s := _seg[i]
		if dir.length() < .01: continue
		var wob := Game.up * sin(age * 6.0 - i * .7) * .16; var u := Game.up if absf(dir.normalized().dot(Game.up)) < .97 else Vector3.RIGHT
		s.global_transform = Transform3D(Basis.looking_at(dir, u).scaled(Vector3.ONE * float(s.get_meta("f")) * grow * full_scale), p + wob)
		if age < .1: s.reset_physics_interpolation()
	for b in _body: b.global_position = _seg[b.get_meta("i")].global_position
func lost() -> void: super(); for i in _path.size(): _path[i] = global_position
func _meshes() -> Array:
	if _mesh_cache.is_empty(): _mesh_cache = find_children("*", "MeshInstance3D", true, false).filter(func(m): return m != _tell)
	return _mesh_cache
