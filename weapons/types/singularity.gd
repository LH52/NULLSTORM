extends Weapon
## BLACK HOLE ENGINE: one hungry hole at a time. Everything it eats is mass; alt spits the mass out as angry shards.
var holes: Array = []
var mass := 0.0
var jaws: Array[Node3D] = []
var core: Node3D
var disk: Node3D
var disk2: Node3D
var moons: Array[Node3D] = []
var turbine: Node3D
var spin := 0.0
var regrow := 1.0
func _init() -> void: damage = 60.0; rate = .62; heat_per_shot = .3; alt_time = 1.2; color2 = Color(1, .5, .12); cool_rate = .3
func build() -> void:
	jaws.clear(); moons.clear()
	var hull := mat("hull", {"base": Color(.06, .035, .1), "veins": .6, "irid": .25}); var steel := mat("hull", {"base": Color(.26, .22, .36), "gloss": 1.2, "edge": .5}); var gl := mat("glow", {"energy": 1.6}); var org := mat("glow", {"glow": color2, "energy": 1.5})
	part(WpnKit.plate([-.2, .0, -.17, .05, -.08, .075, .04, .07, .1, .04, .1, -.03, .03, -.06, -.03, -.055, -.05, -.15, -.11, -.155, -.1, -.06, -.18, -.05], .07, .014), hull)
	turbine = pivot(Vector3(0, .01, -.04)); part(WpnKit.lathe([-.09, 0, -.09, .05, -.075, .062, .05, .07, .065, .062, .11, .04, .11, .0], 12, false), steel)
	for k in 10: part(WpnKit.plate([-.05, .05, -.02, .088, .05, .092, .07, .06], .007, .002), hull if k % 2 else steel, turbine, Vector3.ZERO, Vector3(0, 0, 36.0 * k))
	for k in 3: part(WpnKit.arc(.071, .076, .007, 0, 1, 30, .002), org, null, Vector3(0, .01, .02 - .03 * k))
	core = pivot(Vector3(0, .02, -.33)); part(WpnKit.ball(.056, 28), mat("hole"), core)
	disk = pivot(Vector3.ZERO, Vector3(38, 10, -14), core); part(WpnKit.lathe([0, .062, 0, .15], 48), mat("disk", {"glow2": color2, "energy": 2.2, "spin": 5.0}), disk)
	disk2 = pivot(Vector3.ZERO, Vector3(20, 60, 0), core)
	if evolved: part(WpnKit.lathe([0, .062, 0, .12], 48), mat("disk", {"glow": Color(.3, .7, 1), "energy": 2.0, "spin": -6.0}), disk2); part(WpnKit.lathe([-.2, .0, -.05, .006, .0, .012, .05, .006, .2, .0], 10), gl, core)
	var nj := 4 if evolved else 3
	for k in nj:
		var h := pivot(Vector3(0, .02, -.08), Vector3(0, 0, 360.0 * k / nj + (0 if evolved else 90) + 45 * int(evolved))); var j := pivot(Vector3.ZERO, Vector3.ZERO, h); jaws.append(j)
		part(WpnKit.plate([-.02, .04, .0, .085, .08, .145, .2, .172, .32, .155, .41, .1, .385, .108, .31, .128, .21, .14, .12, .12, .05, .07], .034, .009), steel if k % 2 == 0 else hull, j)
		part(WpnKit.plate([.07, .088, .13, .12, .21, .137, .3, .126, .36, .108, .3, .121, .21, .13, .13, .112], .038, .001), gl, j)
		part(WpnKit.plate([.06, .135, .1, .19, .16, .205, .13, .165], .008, .002), hull, j); part(WpnKit.gem(.012, .03, .03, 4), org, j, Vector3(0, .1, -.41))
	for k in 12: moons.append(part(WpnKit.gem(.007 + .004 * (k % 3), .012, .01, 5), steel if k % 2 else org, core))
	part(WpnKit.tube([Vector3(.04, -.02, .08), Vector3(.085, -.03, .0), Vector3(.075, .0, -.12), Vector3(.03, .05, -.16)], .007, 8), gl); part(WpnKit.tube([Vector3(-.04, -.02, .08), Vector3(-.08, -.04, .0), Vector3(-.07, -.03, -.12), Vector3(-.02, -.02, -.16)], .006, 8), org)
	tip = pivot(Vector3(0, .02, -.45))
func animate(delta: float) -> void:
	spin += delta * (1.5 + charge * 8.0 + flash * 12.0); regrow = minf(1.0, regrow + delta * 1.3 * haste()); var g := 1.0 - pow(1.0 - regrow, 3.0)
	core.scale = Vector3.ONE * maxf(.02, g * (1.0 + .25 * charge + .04 * sin(t * 7))); core.position = Vector3(sin(t * 1.3) * .004, .02 + cos(t * 1.7) * .004, -.33 - flash * .1)
	disk.rotation.y = .1 + sin(t * .6) * .25; disk2.rotation.y = spin * .4; turbine.rotation.z = -spin * 1.5
	for j in jaws: j.rotation_degrees.x = 3.0 * sin(t * 1.4) * .5 + 15.0 * flash + 7.0 * charge - 9.0 * (1.0 - g)
	for k in moons.size():
		moons[k].visible = k < int(mass / 2.5) + 2; var a := spin * (1.2 + .1 * (k % 4)) + k * 2.4; var r := .085 + .011 * (k % 5); moons[k].position = Vector3(cos(a) * r, sin(a * .7 + k) * .035, sin(a) * r); moons[k].rotation = Vector3(a, a * .5, 0)
func equipped() -> void: _listen(true)
func _enter_tree() -> void: _listen(true)
func _listen(_on: bool) -> void:
	if not Events.enemy_killed.is_connected(_ate): Events.enemy_killed.connect(_ate); Events.mite_killed.connect(_ate_mite)
func _ate(_e, h: Hit) -> void:
	if h and h.source == id: _eat(4.0)
func _ate_mite(_p, h: Hit) -> void:
	if h and h.source == id: _eat(1.0)
func _eat(m: float) -> void:
	mass = minf(40.0, mass + m)
	for o in holes: if is_instance_valid(o): o.data.grow = minf(1.0, o.data.grow + m * .03)
func tick(_delta: float, fire: bool, _fn: bool, _a: bool, alt_now: bool) -> void:
	holes = holes.filter(func(o): return is_instance_valid(o) and not o.is_queued_for_deletion()); charge = mass / 40.0
	if fire and ready_to_fire() and holes.size() < (2 if evolved else 1) + shots() - 1:
		regrow = 0.0; fired(false, 1.4); jolt(.09, 7.0); FX.shake(.3); _hole()
	if alt_now and alt_cool <= 0.0 and (holes or mass >= 3.0): _spit()
func background(_delta: float) -> void: charge = mass / 40.0

func _hole() -> void:
	var d := player.aim_dir(); var o := prop(player.aim_from() + d * 1.5, 3.0 * player.stats.v("duration"), _hole_tick); o.vel = d * 26.0 * player.stats.v("shot_speed"); o.data = {"grow": 0.0, "tick": 0.0, "eaten": 0, "jets": [], "blast": true, "ang": randf() * TAU}
	o.mesh(WpnKit.ball(1.0, 32), WpnMat.make("hole", {"glow": color}, false)); var q := o.mesh(WpnKit.lathe([0, 1.08, 0, 3.0], 56), WpnMat.make("disk", {"glow": color, "glow2": color2, "energy": 2.4, "spin": 4.0}, false)); q.rotation_degrees = Vector3(72, 0, 0); q.name = "disk"
	o.mesh(WpnKit.lathe([0, 1.05, 0, 1.5], 48), WpnMat.make("disk", {"glow": color, "glow2": Color(1, .8, .6), "energy": 2.0, "spin": -5.0}, false)).name = "halo"
	o.scale = Vector3.ONE * .2; o.ended = _collapse
	if evolved: for i in 2: var b := WpnBeam.new(); o.add_child(b); o.data.jets.append(b)
	holes.append(o); var l := OmniLight3D.new(); l.light_color = color; l.light_energy = 5.0; l.omni_range = 14.0; o.add_child(l)
func _hole_tick(o: WpnProp, d: float) -> void:
	if not is_instance_valid(player): o.ended = Callable(); o.end(); return
	var ar := area(); var s: float = (.75 + .6 * o.data.grow) * ar * smoothstep(0.0, .4, o.age) * (1.0 - smoothstep(o.life - .12, o.life, o.age) * .9); o.scale = Vector3.ONE * maxf(s, .05)
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o.global_position, o.global_position + o.vel * d + o.vel.normalized() * .9, 1)) if o.vel.length() > .5 else {}
	if hit: o.vel = Vector3.ZERO
	o.vel = o.vel.lerp(Vector3.ZERO, minf(1, d * (1.1 if o.age < .7 else 3.5))); o.global_position += o.vel * d; var p := o.global_position
	var cam := get_viewport().get_camera_3d(); var halo: Node3D = o.get_node("halo")
	if cam: halo.look_at(cam.global_position, cam.global_basis.y)
	o.get_node("disk").rotation.y = o.age * .8
	var pull: float = (10.0 + 4.0 * o.data.grow) * ar
	for e in near(p, pull):
		if e.is_boss: continue
		var v: Vector3 = p - e.center(); var l := maxf(v.length(), .5); var f: float = (1.0 - .5 * l / (pull + e.radius)) * (1.0 - e.knock_resist * .7)
		e.push = e.push.move_toward((v / l * minf(26.0, l * 7.0) + v.cross(Game.up).normalized() * 6.0) * f, 130.0 * d)
	Swarm.pull(p, pull, 30.0)
	for other in holes:             # two holes fall into each other
		if is_instance_valid(other) and other != o: o.vel += (other.global_position - p).limit_length(6.0) * d * 3.0
	if not player.is_on_floor():    # slingshot: flying past a hole bends your path and speeds you up
		var v := p - player.center()
		if v.length() < pull * .8: player.impulse(v.normalized() * 20.0 * d)
	for q: Shot in Shots.list:
		if not q.friendly and not q.dead:
			var v := p - q.pos; var l := v.length()
			if l < 1.8 * ar: q.dead = true; _eat(1.0); o.data.eaten += 1
			elif l < pull: q.vel = (q.vel + v / l * 90.0 * d).limit_length(q.vel.length() + 10.0 * d)
	o.data.tick -= d
	if o.data.tick <= 0.0:
		o.data.tick = .15; Combat.blast(p, (2.6 + 1.2 * o.data.grow) * ar, make_hit(power() * .12, p, Vector3.UP, 0.0, .15, "void"), .3)
		if evolved: _jet_hit(o)
		if int(o.age / .15) % 4 == 0: FX.ring(p, color, pull * .6, .4, Game.up); sfx("singularity_pull", p, .8 + o.age * .15)
	if evolved:
		var x := _jet_dir(o)
		for i in 2: o.data.jets[i].line(p + x * (1 if i else -1) * s, p + x * (1 if i else -1) * 22.0, Color(.45, .75, 1), 1.0, null, .2)
func _jet_dir(o: WpnProp) -> Vector3: var a: float = o.data.ang + o.age * 3.2; return (Vector3(cos(a), 0, sin(a)) + Game.up * .12 * sin(a * 2.0)).normalized()
func _jet_hit(o: WpnProp) -> void:
	var x := _jet_dir(o); var a := o.global_position - x * 22.0; var b := o.global_position + x * 22.0
	for e in on_line(a, b, 1.1): Combat.damage(e, make_hit(power() * .2, e.center(), x, 2.0, .2, "void"))
	mites_on_line(a, b, 1.2, make_hit(power() * .3, a, x))
func _collapse(o: WpnProp) -> void:
	if not is_inside_tree() or not is_instance_valid(player) or not o.data.blast: return
	var p := o.global_position; var r := (6.5 + 3.0 * float(o.data.grow)) * area()
	Combat.blast(p, r, make_hit(power() * (2.6 + 1.6 * o.data.grow), p, Vector3.UP, 30.0, .8, "void"), .4); FX.explosion(p, color, r); FX.sphere(p, color2, r, .35); FX.ring(p, color, r * 1.7, .6, Game.up); FX.distort(p, r * 1.3, .6); FX.shake(.7, p); sfx("singularity_boom", p); Game.hitstop(.05); rocket_jump(p, r, 20.0)
## alt: every hole turns inside out; without a hole the gun spits the stored mass
func _spit() -> void:
	fired(true, 1.0, "singularity_alt"); jolt(.06, 5.0); FX.shake(.4); var n := int(6 + mass * .75) + 2 * (shots() - 1); mass = 0.0; regrow = .3
	if holes:
		for o in holes:
			o.data.blast = false; var p: Vector3 = o.global_position; var g: float = o.data.grow; o.end(); FX.explosion(p, color2, 5.0); FX.ring(p, color2, 9.0, .5, Game.up); Combat.blast(p, 6.0 * area(), make_hit(power() * (1.3 + g), p, Vector3.UP, 34.0, .6, "void"), .4)
			for i in mini(n, 36): _shard(p, Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized(), 30.0)
		holes.clear()
	else:
		for i in mini(n, 36): _shard(player.aim_from() + player.aim_dir(), spread_dir(9.0), 55.0)
func _shard(p: Vector3, d: Vector3, sp: float) -> void:
	var s := projectile(d, sp * randf_range(.7, 1.3), power() * .3); s.pos = p; s.off = Vector3.ZERO; s.look = ["shard", "star", "orb"].pick_random(); s.size = randf_range(.6, 1.1); s.color = color2.lerp(color, randf()); s.homing = maxf(s.homing, 6.0); s.life = 2.5; s.proc = .25; s.accel = 30.0; s.element = "void"; Shots.fire(s)
