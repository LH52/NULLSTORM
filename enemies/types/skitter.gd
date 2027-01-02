extends Foe
## SPIDER: black and violet, big as a car. Walks on walls and ceilings, lifts its belly and spits three balls of venom; green circles show where. Hit it hard and it falls on its back.
const FUR := Color("2f2740"); const STRIPE := Color("b45cff")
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
func _init() -> void: title = "SPIDER"; max_hp = 66.0; radius = 1.25; height = 0.95; speed = 9.5; touch_damage = 0.0; credits = 4; color = Color(.8, .45, 1); second = Color(1, 1, .7); poise = .28
func center() -> Vector3: return global_position + normal * .95
func build() -> void:
	normal = Game.up; custom = false; hull = pivot(model, Vector3(0, 1.0, 0))
	part(hull, Kit.painted("spider_body", func(k: Kit):
		k.ink(FUR, true); k.orb(Vector3(0, 0, -.35), Vector3(.52, .4, .6), 9, 13); k.ink(STRIPE); for i in 8: var a := -.9 + i * .26; k.spike(Vector3(sin(a) * .35, .3, -.3), Vector3(sin(a) * .6, .62, -.05), .05, 4); k.mirror = true
		k.ink(Color("f4ead0")); k.spike(Vector3(.14, -.12, -.88), Vector3(.1, -.55, -1.05), .09, 6, Vector3(0, 0, .12)); k.ink(FUR.lightened(.15), true); k.orb(Vector3(.16, -.05, -.87), Vector3(.13, .16, .13), 6, 8)
		k.ink(STRIPE.darkened(.3), false, true); k.loft([[Vector3(0, .34, .1), .2, .05], [Vector3(0, .36, -.35), .42, .12], [Vector3(0, .24, -.8), .3, .1], [Vector3(0, .08, -1.02), .06, .04]], 6, .5); k.ink(Color(1, .15, .1), false, false, 1.0); for q in [[.13, .1, -.96, .5], [.27, .17, -.86, .55], [.38, .25, -.7, .6], [.1, .0, -.99, .3]]: k.box(Vector3(q[0], q[1], q[2]), Vector3(.12, .045, .05), .3, Basis(Vector3.UP, -.5) * Basis(Vector3.BACK, q[3]))))
	turret = pivot(hull, Vector3(0, .1, .2)); barrel = pivot(turret); part(barrel, Kit.painted("spider_abdomen", func(k: Kit):
		k.ink(FUR, true); k.orb(Vector3(0, .2, .85), Vector3(.82, .72, .98), 11, 16); k.ink(STRIPE, true); for i in 3: k.arc(.0 + [.66, .8, .66][i], .05, .09, PI * .08, PI * .92, 14, Transform3D(Basis(Vector3.RIGHT, -PI / 2).scaled(Vector3(1.02, .9, 1)), Vector3(0, .2, .4 + i * .42)), true)
		k.ink(STRIPE.darkened(.3), false, true); k.fins(Vector3(0, .8, .25), Vector3(0, .7, 1.45), Vector3(0, .5, .2), 5, .16); k.ink(Color(.55, 1, .15), false, false, 1.0); k.gem(Vector3(0, .32, 1.8), Vector3(.2, .28, .2)); k.gem(Vector3(0, .95, .8), Vector3(.14, .1, .4)); k.mirror = true; k.gem(Vector3(.68, .45, .9), Vector3(.1, .26, .22))))
	for i in 8:
		var s := -1.0 if i < 4 else 1.0; var j := i % 4; var a: float = [-1.0, -.35, .35, 1.0][j]
		var l := Leg.own(self, Vector3(.4 * s, 1.0, -.35 + j * .16), Vector3((2.0 - absf(a) * .45) * s, 0, a * 1.75 - .2), 1.15, 1.6, Kit.painted("spider_up", func(k: Kit): k.ink(FUR, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -1.15), .13, .09, .1); k.ink(STRIPE, true); k.orb(Vector3(0, 0, -1.12), Vector3(.12, .12, .12), 5, 7)), Kit.painted("spider_low", func(k: Kit): k.ink(FUR, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -.8), .09, .07); k.ink(STRIPE); k.spike(Vector3(0, 0, -.75), Vector3(0, 0, -1.6), .08, 6)), Vector3(s * .5, 1, 0)); l.group = (i + (1 if i < 4 else 0)) % 2; l.stride = .8; l.lift = .5; l.time = .09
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
		if _cool <= 0.0 and l < 60.0 and can_attack(): wind("aim", SHOT, .65, .7); _n = 0
	elif state == "aim":
		moving = Vector3.ZERO
		if st > due and due > 0.0 and _n < 3 and st > due + _n * .24: _lob()
		if st > due + .95: _cool = randf_range(2.2, 3.6); go("move")
func _lob() -> void:
	_n += 1; _kick = 1.0; var t: float = 1.35 * Game.pace.tell; var to := pc + pv * (.25 + .3 * _n) * .9; var r := cast(to + Game.up, to - Game.up * 25.0)
	if r: to = r.position
	var from := barrel.to_global(Vector3(0, .32, 1.9)); var s: Shot = load("res://enemies/types/grenadier.gd").lob(self, from, to, t, 14.0, 3.8, Color(.55, 1, .15)); FX.muzzle(from, color, s.vel.normalized()); Audio.play("enemy_shoot", from, .6)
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
	var up := clampf(st / .5, 0.0, 1.0) if state == "aim" else 0.0
	hull.position.y = (1.0 if state != "flipped" else .35) + sin(age * 3.0) * .05 - _kick * .2; hull.rotation.x = lerp_angle(hull.rotation.x, -.35 * up, 1.0 - exp(-delta * 9.0))
	barrel.rotation.x = lerp_angle(barrel.rotation.x, -1.5 * up + .1, 1.0 - exp(-delta * 8.0)); barrel.scale = Vector3.ONE * (1.0 + up * .12 + _kick * .2)
