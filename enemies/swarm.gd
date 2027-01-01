extends Node
## Mites: hundreds of tiny enemies without nodes. Schools follow a moving point like a murmuration; each mite also follows the mean of its grid cell
## (that is what makes them flow like one body). Places and speeds live in packed arrays, the shader does the rest.
const MAX := 600
const CELL := 7.0
const HP := 9.0
var _n := 0                                    ## living mites are 0.._n-1, a dead one is replaced by the last
var _p := PackedVector3Array()
var _v := PackedVector3Array()
var _hp := PackedFloat32Array()
var _school := PackedInt32Array()
var _bite := PackedFloat32Array()              ## time until it may bite again
var _push := PackedVector3Array()              ## wall or blast: overrides the will for a moment
var _cells := {}                               ## Vector3i -> PackedInt32Array
var _sumv := {}                                ## Vector3i -> [mean place, mean speed]
var _schools: Array = []                       ## {at, t, seed, mode, mt, n}
var _mm: MultiMesh
var _pop: MultiMesh
var _popi := 0
var _mat: ShaderMaterial
var _popmat: ShaderMaterial
var _buf := PackedFloat32Array()
var _tick := 0
var _root: Node3D
var _budget := 0.0                             ## bite damage that is allowed right now
var _pain := 0.0
var _stamp := 0
var _steps := 0.0                              ## time since the last physics step
var _dirty := true

func _ready() -> void:
	_p.resize(MAX); _v.resize(MAX); _hp.resize(MAX); _school.resize(MAX); _bite.resize(MAX); _push.resize(MAX)
	_root = Node3D.new(); _root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(_root)
	_mm = _multi(_mite_mesh(), "mite", MAX); _pop = _multi(Kit.quad_mesh(), "pop", 160); _pop.visible_instance_count = 160; _buf.resize(MAX * 16); _mm.visible_instance_count = 0
	_mat = _root.get_child(0).material_override; _popmat = _root.get_child(1).material_override
	for i in 160: _pop.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -999, 0))); _pop.set_instance_custom_data(i, Color(-9, 0, 0, 0))
func _multi(mesh: Mesh, shader: String, n: int) -> MultiMesh:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.mesh = mesh; m.instance_count = n
	var i := MultiMeshInstance3D.new(); i.multimesh = m; i.custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.material_override = Kit.material(shader); _root.add_child(i); return m
func _mite_mesh() -> Mesh:                     ## UV.x: wing, UV.y: light
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, w: float, la: float, lb: float, lc: float) -> void:
		for q in [[a, la], [b, lb], [c, lc]]: s.set_uv(Vector2(w, q[1])); s.add_vertex(q[0])
	var nose := Vector3(0, 0, -.42); var tail := Vector3(0, 0, .55); var ring := [Vector3(.13, 0, -.05), Vector3(0, .12, -.05), Vector3(-.13, 0, -.05), Vector3(0, -.09, -.05)]
	for i in 4: var a: Vector3 = ring[i]; var b: Vector3 = ring[(i + 1) % 4]; tri.call(nose, a, b, 0.0, 1.0, .1, .1); tri.call(a, tail, b, 0.0, 0.1, 1.0, .1)
	for x in [-1.0, 1.0]:
		tri.call(Vector3(.06 * x, .05, -.15), Vector3(.62 * x, .05, .02), Vector3(.1 * x, .05, .12), 1.0, .15, 1.0, .25); tri.call(Vector3(.06 * x, .04, .05), Vector3(.4 * x, .04, .38), Vector3(.05 * x, .04, .22), 1.0, .15, .9, .2)
		tri.call(Vector3(.04 * x, 0, -.35), Vector3(.12 * x, -.02, -.66), Vector3(.01 * x, 0, -.4), 0.0, .3, 1.0, .3)
	return s.commit()

func spawn(pos: Vector3, count_: int, spread := 4.0) -> void:
	if count_ <= 0: return
	var k := -1                                # small groups join a school nearby, big ones start their own
	for i in _schools.size(): if _schools[i].n > 0 and _schools[i].at.distance_to(pos) < 25.0 and count_ < 15: k = i
	if k < 0:
		for i in _schools.size(): if _schools[i].n <= 0: k = i; break
		var s := {"at": pos, "t": randf() * 50.0, "seed": randf() * 10.0, "mode": "gather", "mt": 1.2, "n": 0, "side": 1.0 if randf() < .5 else -1.0}
		if k < 0: k = _schools.size(); _schools.append(s)
		else: _schools[k] = s
	var hp := HP * Game.enemy_hp_mult(); FX.spawn_in(pos, Game.accent_b, minf(spread, 4.0)); Audio.play("enemy_spawn", pos, 1.5, -4.0)
	for i in mini(count_, MAX - _n):
		var d := Vector3(randf() - .5, randf() - .3, randf() - .5) * 2.0; _p[_n] = pos + d * spread; _v[_n] = d.normalized() * randf_range(6, 16) + Game.up * 4.0; _hp[_n] = hp; _school[_n] = k; _bite[_n] = randf_range(.5, 1.5); _push[_n] = Vector3.ZERO
		_custom(_n, randf(), randf_range(.8, 1.35), float(k)); _schools[k].n += 1; _n += 1
	_grid()
func _custom(i: int, ph: float, s: float, k: float) -> void: var o := i * 16; _buf[o + 12] = ph; _buf[o + 13] = s; _buf[o + 14] = 0.0; _buf[o + 15] = k
func count() -> int: return _n
func clear() -> void: _n = 0; _cells.clear(); _sumv.clear(); _schools.clear(); _mm.visible_instance_count = 0
func position_of(i: int) -> Vector3: return _p[i] if i >= 0 and i < _n else Vector3.ZERO

func _key(p: Vector3) -> Vector3i: return Vector3i((p / CELL).floor())
func _grid() -> void:
	_cells.clear(); var sp := {}; var sv := {}
	for i in _n:
		var p := _p[i]; var k := Vector3i((p / CELL).floor())
		if _cells.has(k): _cells[k].append(i); sp[k] += p; sv[k] += _v[i]
		else: _cells[k] = PackedInt32Array([i]); sp[k] = p; sv[k] = _v[i]
	_sumv.clear()
	for k in _cells: var c := float(_cells[k].size()); _sumv[k] = [sp[k] / c, sv[k] / c, c]
## The first mite on the line, or -1
func ray(from: Vector3, to: Vector3, width := 0.0) -> int:
	if _n == 0: return -1
	var d := to - from; var l := d.length()
	if l < .0001: return -1
	d /= l; var best := -1; var bd := l; var r := width + .5; var r2 := r * r; var far := CELL * .87 + r + 1.2
	for k in _cells:
		var c := (Vector3(k) + Vector3.ONE * .5) * CELL - from; var t := clampf(c.dot(d), 0.0, l)
		if t - far > bd or (c - d * t).length_squared() > far * far: continue
		for i: int in _cells[k]:
			if i >= _n: continue
			var q := _p[i] - from; var s := q.dot(d)
			if s > -.3 and s < bd and (q - d * clampf(s, 0.0, l)).length_squared() < r2: bd = s; best = i
	return best
func hurt(i: int, hit: Hit) -> void:
	if i < 0 or i >= _n: return
	_hp[i] -= hit.damage * (Game.player.stats.v("damage") if is_instance_valid(Game.player) and hit.depth == 0 else 1.0)
	if _hp[i] > 0.0: _buf[i * 16 + 14] = 1.0; _push[i] = hit.dir * 18.0; return
	_kill(i, hit)
func _kill(i: int, hit: Hit) -> void:
	var p := _p[i]; _pop.set_instance_transform(_popi, Transform3D(Basis(), p)); _pop.set_instance_custom_data(_popi, Color(Time.get_ticks_msec() * .001 - _t0, randf(), randf_range(.9, 1.6), 0)); _popi = (_popi + 1) % 160
	_schools[_school[i]].n -= 1; _n -= 1
	if i != _n:                                # the last one moves into the gap; the grid may point to it for one tick, that is harmless
		_p[i] = _p[_n]; _v[i] = _v[_n]; _hp[i] = _hp[_n]; _school[i] = _school[_n]; _bite[i] = _bite[_n]; _push[i] = _push[_n]
		for k in 16: _buf[i * 16 + k] = _buf[_n * 16 + k]
	if Game.run: Game.run.kills += 1
	hit.killed = true; Events.mite_killed.emit(p, hit)
	var now := Engine.get_physics_frames()
	if now != _stamp: _stamp = now; Audio.play("mite_die", p, randf_range(.8, 1.4), -4.0)
var _t0 := Time.get_ticks_msec() * .001
func blast(pos: Vector3, radius: float, hit: Hit) -> int:
	if _n == 0: return 0
	var got := 0; var r2 := (radius + .4) * (radius + .4); var dead: Array[int] = []; var mult: float = Game.player.stats.v("damage") if is_instance_valid(Game.player) and hit.depth == 0 else 1.0
	for i in _n:
		var d := _p[i] - pos; var l := d.length_squared()
		if l > r2 * 3.0: continue
		var dir := d / maxf(sqrt(l), .1)
		if l > r2: _push[i] = dir * 16.0; continue       # the wave scatters the others
		got += 1; _hp[i] -= hit.damage * mult; _push[i] = dir * 26.0; _buf[i * 16 + 14] = 1.0
		if _hp[i] <= 0.0: dead.append(i)
	for j in range(dead.size() - 1, -1, -1):
		var h := Hit.make(hit.damage, hit.source, _p[dead[j]], (_p[dead[j]] - pos).normalized()); h.depth = hit.depth; h.proc = hit.proc * .3; h.element = hit.element; _kill(dead[j], h)
	return got
func pull(pos: Vector3, radius: float, force: float) -> void:
	if _n == 0: return
	var r2 := radius * radius; var dt := get_physics_process_delta_time()
	for i in _n:
		var d := pos - _p[i]; var l := d.length_squared()
		if l < r2: var s := sqrt(l); _v[i] += (d / maxf(s, .5) * force + d.cross(Game.up) * force * .05) * dt * 3.0; if s < 1.2: _v[i] *= .9

func _process(delta: float) -> void:
	if _n == 0 and _popi == 0: return
	_steps += delta; _mat.set_shader_parameter("ahead", (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second if Game.playing() else 0.0); _popmat.set_shader_parameter("now", Time.get_ticks_msec() * .001 - _t0)
func _physics_process(delta: float) -> void:
	if _n == 0:
		if _mm.visible_instance_count != 0: _mm.visible_instance_count = 0
		return
	if not Game.playing() and Game.state != Game.State.DEAD and Game.run: return
	_tick += 1
	if _tick % 3 == 0: _grid()
	var pl: Player = Game.player if is_instance_valid(Game.player) and not Game.player.dead else null; var pc := pl.center() if pl else Vector3.ZERO; var up := Game.up
	_lead(delta, pl, pc, up); _think(delta, pl, pc, up)
	# everybody moves
	var o := 0; var n := _n; var p := _p; var v := _v; var b := _buf; _p = PackedVector3Array(); _v = PackedVector3Array(); _buf = PackedFloat32Array()       # only one owner: no copies
	for i in n:
		var q := p[i]; var w := v[i]; q += w * delta; p[i] = q
		b[o + 2] = w.x; b[o + 3] = q.x; b[o + 6] = w.y; b[o + 7] = q.y; b[o + 10] = w.z; b[o + 11] = q.z; o += 16
	_p = p; _v = v; _buf = b
	_mm.visible_instance_count = n; _mm.buffer = _buf
## Each school has a point that wanders around the player, gathers, and then streams through
func _lead(delta: float, pl: Player, pc: Vector3, up: Vector3) -> void:
	for s in _schools:
		if s.n <= 0: continue
		s.t += delta; s.mt -= delta; var t: float = s.t * 1.15; var k: float = s.seed; var goal: Vector3; var sp := 24.0
		match s.mode:
			"gather": goal = s.at + up * 5.0; if s.mt <= 0.0: s.mode = "swirl"; s.mt = randf_range(2.5, 5.0)
			"swirl":               # figure eights around the player
				var r := 13.0 + 5.0 * sin(t * .37 + k); goal = pc + Vector3(cos(t * s.side + k), 0, sin(t * s.side + k)) * r + up * (6.0 + 4.0 * sin(t * 1.7 + k))
				if s.mt <= 0.0 and pl: s.mode = "dive"; s.mt = 2.3; Audio.play("mite_bite", s.at, .6, 2.0)
			"dive":                # through the player and out on the other side
				var vp: Vector3 = pl.velocity if pl else Vector3.ZERO; goal = pc + vp * .25 - up * .3; sp = 30.0
				if s.mt <= 0.0 or s.at.distance_to(pc) < 1.5: s.mode = "out"; s.mt = .9; s["dir"] = ((pc - s.at).normalized() + up * .5 + Vector3(randf() - .5, 0, randf() - .5)).normalized()
			"out": goal = s.at + s.dir * 14.0; sp = 28.0; if s.mt <= 0.0: s.mode = "swirl"; s.mt = randf_range(1.8, 4.5); s.side = -s.side
		var d: Vector3 = goal - s.at; var l := d.length()
		if l > .01: s.at += d / l * minf(l, sp * delta * (1.0 if l < 60.0 else 3.0))
func _think(delta: float, pl: Player, pc: Vector3, up: Vector3) -> void:
	var space := _root.get_world_3d().direct_space_state; var q := PhysicsRayQueryParameters3D.new(); q.collision_mask = 1; var rays := 20; var step := delta * 4.0
	_budget = minf(9.0, _budget + 11.0 * delta); _pain -= delta; var t := Time.get_ticks_msec() * .001; var near := 0; var i := _tick % 4
	while i < _n:              # a quarter of them thinks each tick
		var p := _p[i]; var v := _v[i]; var s: Dictionary = _schools[_school[i]]; var c: Array = _sumv.get(Vector3i((p / CELL).floor()), []); var ph := _buf[i * 16 + 12] * 6.28
		var d: Vector3 = s.at - p; var l := d.length(); var want := d / maxf(l, .1) * (21.0 + sin(ph * 5.0) * 4.0)
		if l < 7.0: want = want.cross(up + Vector3(sin(ph), 0, cos(ph)) * .8) * 1.1 + want * .25       # swirl around the point
		if c: want = want * .55 + (c[1] as Vector3) * .5 + (p - (c[0] as Vector3)) * (clampf((c[2] as float) * .035, .0, 1.4))         # with the others, not into them
		want += Vector3(sin(p.y * .5 + t * 2.3 + ph), sin(p.x * .4 - t * 1.9 + ph * 2.0), cos(p.z * .5 + t * 2.1 - ph)) * 5.0
		if _bite[i] > 0.0: _bite[i] -= step
		if pl:
			var e := pc - p; var f := e.length_squared()
			if f < 30.0:
				if _bite[i] <= 0.0:
					want = e * 9.0
					if f < 1.9 and near < 12: near += 1; _bite[i] = randf_range(1.0, 2.0); _push[i] = -e * 14.0 + up * 9.0
				elif f < 9.0: want -= e.normalized() * 14.0                    # flows around
		if _push[i] != Vector3.ZERO: v = v.lerp(_push[i], .6); _push[i] *= .55; if _push[i].length_squared() < 4.0: _push[i] = Vector3.ZERO
		else: v = v.lerp(want.limit_length(27.0), minf(1.0, step * 3.4))
		if rays > 0 and (i * 7 + _tick) % 5 < 3:         # feelers
			rays -= 1; q.from = p; q.to = p + v * .22; var r := space.intersect_ray(q)
			if r: v = v.slide(r.normal) * .8 + r.normal * 7.0; _push[i] = v
		if _buf[i * 16 + 14] > 0.0: _buf[i * 16 + 14] = maxf(0.0, _buf[i * 16 + 14] - step * 4.0)
		_v[i] = v; i += 4
	if near > 0 and pl and _pain <= 0.0 and _budget >= 3.0 and pl.can_be_hit():
		var dmg := minf(_budget, 2.0 + near * .9); _budget -= dmg; _pain = .5; pl.hurt(dmg * Game.enemy_damage_mult(), pc + up, "THE SWARM"); Audio.play("mite_bite", pc, randf_range(.9, 1.2))
