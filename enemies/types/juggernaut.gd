extends Foe
## Gorilla of iron. Jumps on your head and sends a shock ring over the floor: jump over it. The reactor on its back is soft.
var torso: Node3D
var head: Node3D
var _cool := 1.5
var _spot := Vector3.ZERO
var _pump := 0.0
func _init() -> void: title = "JUGGERNAUT"; max_hp = 270.0; radius = 1.9; height = 2.3; speed = 9.5; touch_damage = 0.0; credits = 14; color = Color(1.0, 0.2, 0.08); second = Color(1, .8, .2); knock_resist = .88; poise = .5; climbs = 12.0; heavy = true; spawn_time = 1.0
func build() -> void:
	torso = pivot(model, Vector3(0, 2.5, .2)); torso.rotation.x = -.15
	part(torso, Kit.made("jug_body", func(k: Kit):
		k.rails = 0b00100100; k.loft([[Vector3(0, -.75, 1.25), .45, .4], [Vector3(0, -.3, .75), .85, .8], [Vector3(0, .35, -.1), 1.55, 1.15], [Vector3(0, .5, -.8), 1.3, .9], [Vector3(0, .3, -1.25), .6, .5]], 8, .5)
		k.mirror = true; k.loft([[Vector3(1.0, .7, -.45), .5, .7], [Vector3(1.75, .95, -.5), .75, .85], [Vector3(2.35, .7, -.5), .5, .55], [Vector3(2.6, .5, -.5), .2, .2]], 7, .5)
		k.blade([Vector3(1.4, 1.5, -.5), Vector3(1.7, 2.2, -.2), Vector3(1.5, 2.7, .4)], .35, .35, Vector3.RIGHT); k.blade([Vector3(1.95, 1.5, -.4), Vector3(2.4, 2.0, -.1), Vector3(2.4, 2.4, .4)], .28, .35, Vector3.RIGHT)
		k.blade([Vector3(.5, 1.35, -.2), Vector3(.7, 1.9, .3), Vector3(.5, 2.1, .9)], .28, .35, Vector3.RIGHT); k.mirror = false
		k.paint(1, 0); k.loft([[Vector3(0, .1, -1.22), .2, .05], [Vector3(0, -.35, -.95), .5, .05], [Vector3(0, -.75, -.2), .2, .05]], 4)                       # furnace in the chest
		k.paint(1, 0, 1, 1); k.ball(Vector3(0, .8, .85), .55, 5, 9); k.paint(0, 1.4, 1, 1); k.arc(.72, .1, .12, 0, TAU, 14, Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3(0, .82, .88)))))
	halo(torso, Vector3(0, .95, 1.2), 3.4, second); head = pivot(torso, Vector3(0, .35, -1.3))
	part(head, Kit.made("jug_head", func(k: Kit):
		k.loft([[Vector3(0, .1, .25), .4, .4], [Vector3(0, .1, -.2), .5, .42], [Vector3(0, -.05, -.65), .38, .28], [Vector3(0, -.15, -.85), .2, .15]], 6, .5)
		k.mirror = true; k.blade([Vector3(.4, .2, -.1), Vector3(.95, .4, -.4), Vector3(.9, .75, -1.1)], .17, .5); k.blade([Vector3(.25, -.25, -.5), Vector3(.35, -.3, -.95), Vector3(.25, .15, -1.15)], .1, .6)
		k.paint(1, 0); k.quad(Vector3(.06, .0, -.78), Vector3(.36, .14, -.56), Vector3(.37, .03, -.6), Vector3(.1, -.05, -.8), Vector3.ZERO, false, false, false, false)))
	halo(head, Vector3(0, .02, -.8), 2.6)
	for s in [-1.0, 1.0]:
		var a := Leg.make(self, Vector3(2.05 * s, 2.9, -.35), Vector3(1.95 * s, 0, -1.35), 1.65, 1.95, .6, 2, Vector3(s * .9, .1, .6)); a.group = 0 if s < 0 else 1; a.stride = 1.5; a.lift = .9; a.time = .22
		var b := Leg.make(self, Vector3(.6 * s, 1.75, 1.1), Vector3(.95 * s, 0, 1.35), .95, 1.15, .4, 2, Vector3(s * .4, 0, -1)); b.group = 1 if s < 0 else 0; b.stride = 1.3; b.lift = .5; b.time = .2
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length(); var f := flat(d).normalized()
	match state:
		"move":
			walk(f * speed * (1.0 if l > 5.0 else .2), delta, 30.0); look(d, delta, 3.5)
			if _cool <= 0.0 and can_attack(2.5):
				if l < 34.0 and is_on_floor(): go("crouch"); Audio.play("enemy_charge", center(), .5)
				elif l < 80.0: go("spit"); Audio.play("enemy_charge", center(), .6)
		"crouch":
			walk(Vector3.ZERO, delta, 60.0); look(d, delta, 8.0); heat(minf(1.0, st / .6))
			if st > .65:
				var g := player_ground(); _spot = (g if g != Vector3.INF and sees() else global_position + f * 12.0) + flat(pv) * .35
				var r := cast(_spot + Game.up * 2.0, _spot - Game.up * 8.0); if r: _spot = r.position
				_hop = 0.0
				if leap(_spot, 7.0, 42.0): go("fly"); heat(1.0); FX.telegraph_circle(_spot, 5.0, clampf(2.0 * velocity.dot(Game.up) / Game.GRAVITY, .5, 2.0), color); FX.ring(global_position, color, 5.0, .3, Game.up)
				else: go("spit")
		"fly":
			moving = Vector3.ZERO; look(d, delta, 4.0)
			if st > 4.0: go("move")
		"down":                                    # fists stuck in the floor: your moment
			walk(Vector3.ZERO, delta, 90.0)
			if st > 1.25: _cool = randf_range(1.4, 2.4); go("move")
		"spit":
			walk(Vector3.ZERO, delta, 60.0); look(d, delta, 8.0); heat(minf(1.0, st / .6))
			if st > .65:
				var from := head.to_global(Vector3(0, 0, -1)); Audio.play("enemy_shoot", from, .5)
				for i in 3:
					for s in fan((lead(24.0, .6) - from).normalized().rotated(Game.up, 0).rotated(model.global_basis.x.normalized(), (i - 1) * .1), 5 - i % 2, .11, 24.0, 10.0, from): s.size = 1.8
				_cool = randf_range(1.6, 2.6); go("move")
func landed(fall: float) -> void:
	if state != "fly" or fall < 6.0: return
	go("down"); heat(.25); _pump = 1.0; var p := global_position; FX.shake(.9, p); FX.explosion(p + Game.up * .5, color, 4.0); FX.ring(p, color, 9.0, .4, Game.up); FX.distort(p, 7.0, .4); Audio.play("slam", p)
	if P and pc.distance_to(p + Game.up) < 5.0 and harm(22.0): P.impulse(flat(pc - p).normalized() * 18.0 + Game.up * 14.0)
	Hazard.shock(p, self, 24.0, 19.0, 15.0)
	if Game.depth() > 9.0 or elite != "": _second.call_deferred(p)
func _second(p: Vector3) -> void:
	await get_tree().create_timer(.55, false).timeout
	if is_instance_valid(self) and not dead: Hazard.shock(p, self, 24.0, 19.0, 15.0)
func take_hit(hit: Hit) -> float:
	if hit.dir.dot(-model.global_basis.z.normalized()) > .35: hit.damage *= 2.0; hit.weak = true
	return super(hit)
func pose(delta: float) -> void:
	_pump = maxf(0.0, _pump - delta * 1.2); var k := 1.0 - exp(-delta * 10.0); var w := clampf(flat(velocity).length() / 9.0, 0, 1); var low := -.8 if state == "crouch" else -.7 if state == "down" else 0.0
	torso.position.y = lerpf(torso.position.y, 2.5 + low + sin(age * 9.0) * .12 * w + sin(age * 2.5) * .05, k); torso.rotation.x = lerpf(torso.rotation.x, -.15 + (-.25 if state == "down" else .3 if state == "fly" and velocity.dot(Game.up) > 0 else -.2 if state == "fly" else 0.0), k); torso.rotation.z = sin(age * 4.5) * .06 * w
	head.rotation = head.rotation.lerp(Vector3(-torso.rotation.x, sin(age * 1.1) * .2, 0), k)
