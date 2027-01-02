extends Foe
## DRAGON: a long jade dragon with antlers and a red mane. Swims around you, breathes fireballs, then rears up, opens its jaws and dives through you. Punch the head, or shoot the glowing pearl on its tail.
const JADE := Color("1c7f74"); const BELLY := Color("3a4a5c"); const MANE := Color("2fd0a8"); const IVORY := Color("cfe6ee")
const N := 13
const GAP := 1.05
var _seg: Array[Node3D] = []
var _hits: Array[StaticBody3D] = []
var _path := PackedVector3Array()
var jaw: Node3D
var _cool := 2.5
var _swim := 0.0
var _vel := Vector3.FORWARD
var _tell: MeshInstance3D
var _spit := 0
var _n := 0
func _init() -> void: title = "DRAGON"; max_hp = 170.0; radius = 1.35; flying = true; speed = 16.0; touch_damage = 0.0; credits = 10; color = Color(.2, 1, .7); second = Color(1, .6, .2); knock_resist = .8; poise = .45; spawn_time = 1.0
func build() -> void:
	custom = true; _vel = Vector3(randf() - .5, 0, randf() - .5).normalized() * speed
	part(model, Kit.painted("dragon_head", func(k: Kit):
		k.ink(JADE, true); k.loft([[Vector3(0, .1, 1.1), .55, .55], [Vector3(0, .2, .5), .78, .72], [Vector3(0, .25, -.1), .72, .6], [Vector3(0, .15, -.8), .5, .36], [Vector3(0, .12, -1.5), .42, .28], [Vector3(0, .1, -1.85), .25, .18], [Vector3(0, .1, -1.95), 0, 0]], 14); k.ink(BELLY, true); k.orb(Vector3(0, .32, -1.65), Vector3(.28, .17, .24), 7, 10)
		k.ink(MANE); for i in 13: var a := -1.9 + i * .317; var d := Vector3(sin(a), cos(a), 0); k.spike(Vector3(0, .15, .55) + d * .6, Vector3(0, .15, 1.5 + .25 * (i % 2)) + d * 1.25, .2, 5); k.mirror = true
		k.ink(MANE); k.spike(Vector3(.4, .55, -.45), Vector3(.75, .85, .2), .14, 5); k.ink(Color(1, .9, .3), true, false, .9); k.smooth = false; k.box(Vector3(.5, .42, -.55), Vector3(.1, .09, .42), .3, Basis(Vector3.RIGHT, .35) * Basis(Vector3.UP, .35)); k.ink(JADE.darkened(.2), false, true); k.loft([[Vector3(.2, .75, .5), .05, .04], [Vector3(.42, .68, -.1), .22, .09], [Vector3(.4, .5, -.75), .13, .07], [Vector3(.2, .28, -1.7), .04, .04]], 6, .5)
		k.ink(IVORY, true); k.smooth = true; k.tube_(Vector3(.35, .75, .2), Vector3(.7, 1.45, .8), .12, .09); k.tube_(Vector3(.7, 1.45, .8), Vector3(.8, 1.9, 1.5), .09, .04); k.tube_(Vector3(.62, 1.3, .7), Vector3(1.1, 1.75, .6), .07, .03); k.ink(IVORY); for i in 5: k.spike(Vector3(.4 - i * .05, .02, -.75 - i * .25), Vector3(.38 - i * .05, -.3 - (.12 if i == 4 else 0.0), -.8 - i * .25), .07, 5)))
	for q in 2: var c := Cord.make(self, Vector3(.35 - .7 * q, .1, -1.6), Vector3(.9 - 1.8 * q, .2, .6), 2.8, .05, 1.0, 0.0); c.wave = .3
	jaw = pivot(model, Vector3(0, -.1, .1)); part(jaw, Kit.painted("dragon_jaw", func(k: Kit): k.ink(BELLY, true); k.loft([[Vector3(0, -.1, .2), .5, .22], [Vector3(0, -.12, -.6), .42, .18], [Vector3(0, -.08, -1.4), .28, .12], [Vector3(0, -.05, -1.75), 0, 0]], 12); k.ink(Color("c42f45"), true); k.orb(Vector3(0, .06, -.8), Vector3(.22, .07, .65), 6, 9); k.ink(MANE); k.spike(Vector3(0, -.2, -1.0), Vector3(0, -.9, -.9), .16, 5); k.mirror = true; k.ink(IVORY); for i in 4: k.spike(Vector3(.33 - i * .05, .0, -.75 - i * .22), Vector3(.32 - i * .05, .28, -.8 - i * .22), .06, 5)))
	for i in N:
		var tail := i == N - 1; var f := 1.0 - pow(float(i) / N, 1.8) * .62; var n := pivot(self); n.top_level = true; n.scale = Vector3.ONE * .01; _seg.append(n)
		part(n, Kit.painted("dragon_tail" if tail else "dragon_seg%d" % (1 if i in [2, 8] else 0), func(k: Kit):
			if tail: k.ink(Color(1, .75, .3), true, false, 1.0); k.orb(Vector3(0, 0, .5), Vector3(.75, .75, .75), 9, 13); k.ink(MANE); for q in 9: var a := q * TAU / 9; k.spike(Vector3(cos(a) * .4, sin(a) * .4, .7), Vector3(cos(a) * 1.3, sin(a) * 1.3, 2.3), .26, 4)
			else:
				k.ink(JADE, true); k.loft([[Vector3(0, 0, -.85), .0, .0], [Vector3(0, 0, -.7), .62, .6], [Vector3(0, .02, -.1), .74, .7], [Vector3(0, 0, .55), .6, .58], [Vector3(0, 0, .7), .0, .0]], 13); k.ink(BELLY, true); k.orb(Vector3(0, -.3, -.05), Vector3(.52, .47, .6), 7, 11); k.ink(JADE.lightened(.25)); for q in 5: var a := (q - 2) * .55; k.spike(Vector3(sin(a) * .66, cos(a) * .62, -.2), Vector3(sin(a) * .8, cos(a) * .76, .35), .16, 3)
				k.ink(MANE); k.blade([Vector3(0, .62, -.35), Vector3(0, 1.15, .05), Vector3(0, 1.45, .8)], .3, .2, Vector3.RIGHT); k.neon(); k.arc(.74, .035, .06, 0, TAU, 10, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, .48)))
				if i in [2, 8]: k.mirror = true; k.ink(JADE, true); k.tube_(Vector3(.55, -.25, 0), Vector3(1.15, -.55, .35), .24, .16); k.tube_(Vector3(1.15, -.55, .35), Vector3(1.2, -1.15, -.1), .15, .11); k.ink(IVORY); for q in 3: k.spike(Vector3(1.2 + (q - 1) * .1, -1.2, -.15), Vector3(1.2 + (q - 1) * .2, -1.45, -.5), .07, 4)))
		n.set_meta("f", 1.0 if tail else f)
		if i % 2 == 0 or tail:       # the body can be hit too, less than the head; the tail more
			var b := StaticBody3D.new(); b.collision_layer = 4; b.collision_mask = 0; var c := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = 1.0 if tail else .95 * f; c.shape = s; b.add_child(c); b.set_meta("hurt", self); b.set_meta("weak", 2.2 if tail else .6); b.top_level = true; add_child(b); _hits.append(b); b.set_meta("i", i)
	_tell = beam(color, .6)
	_path.resize(N * 4 + 4)
	for i in _path.size(): _path[i] = global_position - _vel.normalized() * i * GAP * .25
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length(); var want := Vector3.ZERO; var turn := 2.4; var sp := speed
	match state:
		"move":
			_swim += delta; var t := orbit(21.0, 9.0 + sin(_swim * .9 + _slot) * 6.0, .8); want = (t - center()).normalized(); want += Game.up.cross(want).normalized() * sin(_swim * 3.0) * .45
			if _cool <= 0.0 and l < 55.0 and can_attack(2.0):
				_spit += 1
				if _spit % 2: wind("breath", SHOT, .8, .7); _n = 0
				else: wind("coil", PARRY, .85, .6)
		"breath":                        # comes closer with its mouth open, six balls of fire one after the other
			want = d.normalized(); sp = 5.0; turn = 5.0
			if st > due and due > 0.0 and st > due + _n * .2:
				_n += 1; var p := center() + model.global_basis.z.normalized() * -2.2; var s := shoot_at(pc + pv * .3, 23.0, 9.0, p); s.look = "orb"; s.size = 2.2; s.radius = .5; s.color = Color(1, .5, .1); Audio.play("enemy_shoot", p, .7); FX.muzzle(p, s.color, s.vel.normalized())
				if _n >= 6: _cool = randf_range(1.8, 2.8); go("move")
		"coil":                          # stops, rears up, opens its jaws
			want = d.normalized(); sp = 3.0; turn = 7.0; aim_beam(_tell, center(), center() + _vel.normalized() * minf(l + 12.0, 60.0), .05 + st * .1, .8)
			if st > due: _tell.visible = false; go("dive"); parry_open = true; heat(1.0); _vel = (pc + pv * clampf(l / 50.0, .1, .5) - center()).normalized() * 42.0; Audio.play("enemy_leap", center(), .6)
		"dive":
			want = d.normalized() if l > 9.0 and st < .5 else _vel.normalized(); turn = .7; sp = 44.0 * Game.pace.enemy
			if strike(18.0, 2.6): parry_open = false; pass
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
	look(_vel, delta, 18.0); jaw.rotation.x = lerpf(jaw.rotation.x, -(.12 + lights * .65), .2)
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
	for b in _hits: b.global_position = _seg[b.get_meta("i")].global_position
func lost() -> void: super(); for i in _path.size(): _path[i] = global_position
func _meshes() -> Array:
	if _mesh_cache.is_empty(): _mesh_cache = find_children("*", "MeshInstance3D", true, false).filter(func(m): return m != _tell)
	return _mesh_cache
