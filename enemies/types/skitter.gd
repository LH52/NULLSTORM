extends Foe
## Turret crab: walks on walls and ceilings, lobs mortar shells. Hit it hard and it falls on its back.
var normal := Vector3.UP
var turret: Node3D
var barrel: Node3D
var hull: Node3D
var _cool := 1.5
var _dir := Vector3.FORWARD
var _n := 0
var _kick := 0.0
var _off := 0.0
var _goal := Vector3.ZERO
var _goal_t := 0.0
func _init() -> void: title = "SKITTER"; max_hp = 48.0; radius = 1.0; height = 0.8; speed = 10.0; touch_damage = 0.0; credits = 4; color = Color(0.65, 1.0, 0.08); second = Color(1, 1, .7); poise = .28
func center() -> Vector3: return global_position + normal * .8
func build() -> void:
	normal = Game.up; custom = false; hull = pivot(model, Vector3(0, .8, 0))
	part(hull, Kit.made("skitter_hull", func(k: Kit):
		k.loft([[Vector3(0, -.05, -.95), .2, .08], [Vector3(0, .02, -.6), .6, .2], [Vector3(0, .1, 0), .88, .32], [Vector3(0, .05, .55), .62, .24], [Vector3(0, 0, .85), .2, .1]], 8, .5)
		k.paint(1, 0); k.loft([[Vector3(0, -.2, -.5), 0, 0], [Vector3(0, -.22, 0), .4, .14], [Vector3(0, -.15, .5), 0, 0]], 6)
		k.paint(0, 1); k.mirror = true; k.blade([Vector3(.45, 0, -.6), Vector3(.75, .02, -1.0), Vector3(.5, -.1, -1.45)], .16, .5); k.blade([Vector3(.5, .3, .2), Vector3(.95, .75, .5), Vector3(.9, 1.0, 1.0)], .16, .25)
		k.paint(1, 0); k.gem(Vector3(.28, .06, -.86), Vector3(.07, .07, .1), 5); k.gem(Vector3(.12, .1, -.93), Vector3(.05, .05, .08), 5)))
	halo(hull, Vector3(0, .1, -.9), 1.5)
	turret = pivot(hull, Vector3(0, .3, .05)); part(turret, Kit.made("skitter_turret", func(k: Kit): k.arc(.42, .08, .1, 0, TAU, 10); k.paint(0, 1); k.loft([[Vector3(0, 0, 0), .36, .36], [Vector3(0, .25, 0), .26, .26]], 8, 0, Vector3.BACK)))
	barrel = pivot(turret, Vector3(0, .25, 0)); part(barrel, Kit.made("skitter_barrel", func(k: Kit):
		k.rails = 0b010101; k.loft([[Vector3(0, 0, .35), .14, .14], [Vector3(0, 0, 0), .25, .25], [Vector3(0, 0, -.6), .2, .2], [Vector3(0, 0, -.72), .3, .3], [Vector3(0, 0, -1.0), .26, .26]], 6)
		k.paint(1, 0); k.loft([[Vector3(0, 0, -.9), .2, .2], [Vector3(0, 0, -1.02), .17, .17]], 6)))
	for i in 6:
		var s := -1.0 if i < 3 else 1.0; var j := i % 3; var z := -.55 + j * .55
		var l := Leg.make(self, Vector3(.55 * s, .8, z * .8), Vector3(1.75 * s, 0, z * 1.9), .95, 1.35, .15, 1, Vector3(s * .6, 1, 0)); l.group = (i + (1 if i < 3 else 0)) % 2; l.stride = .7; l.lift = .45; l.time = .09
func _shell() -> void: _shape.position = normal * .8
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length(); _goal_t -= delta
	if not custom:                                    # falling or on its back
		ground_up = Game.up; moving = Vector3.ZERO; steer(Vector3.ZERO, delta, 8.0)
		if is_on_floor() and state != "flipped": normal = Game.up; custom = true; _dir = flat(d).normalized(); _shell()
		if state == "flipped" and st > 2.2 and is_on_floor(): go("move"); normal = Game.up; custom = true; _shell()
		return
	if state == "move":
		if _goal_t <= 0.0: _goal_t = randf_range(1.5, 3.0); _goal = pc + (center() - pc).normalized().rotated(Game.up, randf_range(-1.2, 1.2)) * 22.0 + Game.up * randf_range(0, 14)
		crawl(_goal - global_position, speed, delta)
		if _cool <= 0.0 and l < 60.0 and can_attack(): go("aim"); _n = 0; Audio.play("enemy_charge", center(), .7)
	elif state == "aim":
		moving = Vector3.ZERO; heat(minf(1.0, st / .5))
		if st > .55 and _n < 3 and st > .55 + _n * .24: _lob()
		if st > 1.5: _cool = randf_range(2.2, 3.6); go("move")
func _lob() -> void:
	_n += 1; _kick = 1.0; var t := 1.35; var to := pc + pv * (.25 + .3 * _n) * .9; var r := cast(to + Game.up, to - Game.up * 25.0)
	if r: to = r.position
	var from := barrel.to_global(Vector3(0, 0, -1.0)); var g := 22.0; var s := Shot.new(); s.pos = from; s.vel = (to - from) / t + Game.up * .5 * g * t; s.drop = g; s.damage = 14.0; s.color = color; s.look = "star"; s.size = 1.9; s.radius = .4; s.blast = 3.6; s.life = t + .4; s.owner_node = self
	Shots.fire(s); FX.telegraph_circle(to, 3.6, t, color); FX.muzzle(from, color, s.vel.normalized()); Audio.play("enemy_shoot", from, .6)
## Moves along any surface, around corners too
func crawl(want: Vector3, sp: float, delta: float) -> void:
	var t := want - normal * want.dot(normal)
	if t.length() < 1.5: moving = Vector3.ZERO; t = _dir
	else: _dir = _dir.slerp(t.normalized(), minf(1.0, delta * 5.0)) if _dir.dot(t.normalized()) > -.98 else t.normalized(); _dir = (_dir - normal * _dir.dot(normal)).normalized(); moving = _dir * sp
	if (tick + _slot) % 6 == 0:
		_sep = separation(3.6); _sep -= normal * _sep.dot(normal)
	global_position += (moving + _sep * 6.0 + push * .3) * delta; push = push.lerp(Vector3.ZERO, 1.0 - exp(-delta * 5.0))
	if tick % 2: return
	var up := global_position + normal * .7; var f := cast(up, up + _dir * (1.2 + sp * delta * 2.0))
	if f and moving != Vector3.ZERO: _stick(f.position, f.normal); return
	var g := cast(up, up - normal * 2.0)
	if g: _off = 0.0; _stick(g.position, g.normal); return
	var e := global_position + _dir * .25 - normal * .9; var w := cast(e, e - _dir * 2.5)      # over the edge: try its other side
	if w: _stick(w.position, w.normal)
	else:
		_off += 1.0
		if _off > 3.0: _off = 0.0; drop()
func _stick(p: Vector3, n: Vector3) -> void:
	if n.dot(normal) < .9:
		var old := normal; var ax := old.cross(n)
		if ax.length() > .01: _dir = _dir.rotated(ax.normalized(), old.angle_to(n))
	normal = n; global_position = p; ground_up = n; _shell()
func drop() -> void: custom = false; normal = Game.up; _shell(); velocity = Game.up * 2.0; _hop = 1.0
func flipped() -> void: drop()
func landed(_f: float) -> void: pass
func on_stagger() -> void:
	if custom or state != "flipped": drop(); stun = 0.0; go("flipped"); velocity = Game.up * 9.0; FX.ring(center(), second, 2.5, .3)
func take_hit(hit: Hit) -> float:
	if state == "flipped": hit.damage *= 2.0; hit.weak = true
	return super(hit)
func lost() -> void: drop(); super()
func pose(delta: float) -> void:
	_kick = maxf(0.0, _kick - delta * 5.0); var n := normal; var f := _dir
	if state == "flipped": n = -Game.up if st < 1.9 else Game.up; f = model.global_basis.z
	elif P and active: var d := pc - center(); d -= n * d.dot(n); f = d.normalized() if d.length() > .5 else _dir
	f -= n * f.dot(n)
	if f.length() > .05 and is_inside_tree():
		model.global_basis = Basis(model.global_basis.get_rotation_quaternion().slerp(Basis.looking_at(f, n).get_rotation_quaternion(), 1.0 - exp(-delta * 9.0))).scaled(model.scale)
	hull.position.y = (.8 if state != "flipped" else .1) + sin(age * 3.0) * .05 - _kick * .25 - lights * .15
	var aim := -1.15
	barrel.rotation.x = lerp_angle(barrel.rotation.x, -aim if lights > 0.0 else .35, 1.0 - exp(-delta * 8.0)); barrel.position.z = _kick * .3; turret.rotation.y = sin(age * .9 + _slot) * .5 * (1.0 - lights)
