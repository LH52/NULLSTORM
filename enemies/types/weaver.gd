extends Foe
## MEDUSA: a pink jellyfish with one big eye. Binds up to four friends with light: they take almost no damage while it lives. Hides behind them. Kill it first.
const BELL := Color("8a3470"); const SPOT := Color("ffd0ea"); const DEEP := Color("4a2460")
var dome: Node3D
var eye: Node3D
var _links: Array = []         ## [foe, beam, bubble]
var _find := 1.0
var _cool := 3.0
func _init() -> void: title = "MEDUSA"; max_hp = 62.0; radius = 1.35; flying = true; speed = 11.0; touch_damage = 0.0; credits = 6; color = Color(1, .45, .8); second = Color(.9, 1, .9); poise = .4
func build() -> void:
	dome = pivot(model, Vector3(0, .3, 0))
	part(dome, Kit.painted("medusa_bell", func(k: Kit):
		k.ink(BELL, true); k.loft([[Vector3(0, 1.35, 0), 0, 0], [Vector3(0, 1.28, 0), .45, .45], [Vector3(0, 1.0, 0), .95, .95], [Vector3(0, .5, 0), 1.32, 1.32], [Vector3(0, .0, 0), 1.45, 1.45], [Vector3(0, -.2, 0), 1.32, 1.32], [Vector3(0, -.1, 0), 1.0, 1.0], [Vector3(0, .1, 0), 0, 0]], 20, 0, Vector3.BACK)
		k.ink(DEEP, false, true); for i in 7: var a := i * TAU / 7 + .2; var d := Vector3(cos(a), 0, sin(a)); k.blade([d * .35 + Vector3.UP * 1.3, d * 1.15 + Vector3.UP * .85, d * 1.56 + Vector3.UP * .1, d * 1.9 - Vector3.UP * .35], .3, .3, d.cross(Vector3.UP).cross(d), 1.0)
		k.neon(); k.gem(Vector3(0, 1.45, 0), Vector3(.22, .5, .22)); for q in [[.5, 1.0, .2], [1.9, .8, .26], [3.1, 1.0, .18], [4.2, .7, .24], [5.5, .9, .2], [.1, .4, .16], [2.6, .35, .18]]: var r := 1.32 * sqrt(1.0 - pow(q[1] / 1.42, 2.0)) + .08; k.gem(Vector3(cos(q[0]) * r, q[1], sin(q[0]) * r), Vector3(q[2], q[2], q[2]) * .8)
		k.ink(DEEP, true); for i in 14: var a := i * TAU / 14; k.spike(Vector3(cos(a) * 1.34, -.05, sin(a) * 1.34), Vector3(cos(a) * 1.42, -.6, sin(a) * 1.42), .17, 4)))
	eye = pivot(dome, Vector3(0, .45, -1.12)); part(eye, Kit.painted("medusa_eye", func(k: Kit):
		k.ink(DEEP, false, true); k.drum(Vector3(0, 0, .05), .56, .4, 10); k.ink(Color("0d0a18"), true); k.orb(Vector3(0, 0, -.1), Vector3(.45, .42, .26), 7, 10); k.neon(); k.arc(.33, .03, .03, 0, TAU, 14, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -.28))); k.ink(Color(.6, 1, .9), false, false, 1.0); k.gem(Vector3(0, 0, -.36), Vector3(.09, .28, .06), 4)
		k.ink(DEEP.lightened(.15), false, true); k.mirror = true; k.blade([Vector3(0, .32, -.3), Vector3(.32, .46, -.24), Vector3(.72, .82, .0)], .17, .4, Vector3.UP, 1.0)))
	for i in 8: var a := i * TAU / 8 + .3; var q := .95 if i % 2 else .5; var c := Cord.make(self, Vector3(cos(a) * q, .1, sin(a) * q), Vector3(cos(a) * .2, -1, sin(a) * .2), 3.6 if i % 2 else 2.6, .11 if i % 2 else .17, float(i % 2), 0.1); c.wave = .3; c.stiff = 7.0
	for i in 4:
		var b := beam(color, 1.0); var s := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 1; sp.height = 2; sp.radial_segments = 20; sp.rings = 10; s.mesh = sp; s.material_override = Kit.material("bubble"); s.top_level = true; s.visible = false; s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(s)
		s.set_instance_shader_parameter("tint", color); _links.append([null, b, s])
func ai(delta: float) -> void:
	_cool -= delta; _find -= delta; var d := to_player(); var l := d.length(); var up := Game.up
	# behind its friends, as seen from the player
	var mid := Vector3.ZERO; var n := 0
	for k in _links: if k[0]: mid += k[0].center(); n += 1
	var goal := (mid / n + ((mid / n) - pc).normalized() * 9.0 + up * 5.0) if n else orbit(30.0, 9.0, .5)
	if l < 15.0: goal = center() - d.normalized() * 14.0 + up * 4.0 + flat(d).cross(up).normalized() * _side * 8.0
	fly(goal, speed * (1.7 if l < 15.0 else 1.0), delta, 30.0); look(d, delta, 4.0)
	eye.look_at(pc, Game.up) if active and l > 2.0 else null
	match state:
		"move":
			if _find <= 0.0:
				_find = .5; _drop_far()
				if _free() and _next() != null: wind("bless", HELP, .8); return
			if _cool <= 0.0 and l < 45.0 and can_attack(1.0): wind("cast", SHOT, .7, 1.1)
		"bless":
			if st > due: _relink(); _find = 2.5; go("move")
		"cast":                                                                # a net of slow orbs
			if st > due:
				var f := d.normalized(); var r := f.cross(up).normalized(); var u := r.cross(f)
				for x in 3: for y in 3: if x != 1 or y != 1: var s := shoot_at(center() + f * 20.0 + r * (x - 1) * 3.6 + u * (y - 1) * 3.6, 19.0, 8.0); s.look = "ring"; s.size = 1.7; s.homing = .25
				Audio.play("enemy_shoot", center(), .8); _cool = randf_range(3.0, 4.5); go("move")
func _free() -> bool: return _links.any(func(k): return k[0] == null)
func _drop_far() -> void:
	for k in _links:
		var e = k[0]
		if e != null and (not is_instance_valid(e) or e.dead or e.center().distance_to(center()) > 34.0): _cut(k)
func _next() -> Foe:
	var best: Foe = null; var bd := 26.0
	for e in Game.enemies:
		if e == self or not is_instance_valid(e) or e.dead or not e is Foe or e.guard < 1.0 or e.id == id or not e.active: continue
		var q: float = e.center().distance_to(center())
		if q < bd: bd = q; best = e
	return best
func _relink() -> void:
	_drop_far()
	for k in _links:
		if k[0] != null: continue
		var best := _next()
		if best == null: return
		best.guard = .2; k[0] = best; FX.lightning(center(), best.center(), color, .25); Audio.play("shield_hit", best.center(), 1.6, -6.0)
func _cut(k: Array) -> void:
	if k[0] != null and is_instance_valid(k[0]): k[0].guard = 1.0
	k[0] = null; k[1].visible = false; k[2].visible = false
func _process(delta: float) -> void:
	super(delta); var o := dome.global_position
	for k in _links:
		if k[0] == null: continue
		if not is_instance_valid(k[0]) or k[0].dead: _cut(k); continue
		var e: Foe = k[0]; var c := e.get_global_transform_interpolated().origin + (e.center() - e.global_position); aim_beam(k[1], o, c, .05 + .02 * sin(age * 9.0), 1.0); k[2].visible = true; k[2].global_transform = Transform3D(Basis().scaled(Vector3.ONE * (e.radius * 1.5 + .4)), c); k[2].set_instance_shader_parameter("power", .45)
func on_death(_h: Hit) -> void:
	for k in _links:
		var e = k[0]
		if e != null and is_instance_valid(e) and not e.dead: FX.lightning(center(), e.center(), color, .3); _cut(k); e.stagger(1.4)
func _exit_tree() -> void:
	for k in _links: _cut(k)
	super()
func pose(_delta: float) -> void:
	var b := sin(age * 3.2); dome.scale = Vector3(1.0 + b * .08, 1.0 - b * .12, 1.0 + b * .08) * (1.0 + lights * .12); dome.position.y = .3 + b * .15; dome.rotation.z = sin(age * 1.1) * .1 + (sin(age * 25.0) * .2 if stun > 0.0 else 0.0)
