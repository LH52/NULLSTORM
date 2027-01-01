extends Weapon
## LOCUST ROCKETS: hold and look, each lock is a rocket; release. Alt: hold on to a big one and ride it, steer with your eyes.
const MOST := 24
var locks: Array = []          ## enemies, the same one several times is fine
var queue: Array = []
var _lk := 0.0
var _rl := 0.0
var _side := 0
var marks: WpnMarks
var warheads: Array = []
var wings: Array[Node3D] = []
var eyes: Array = []
var ride: WpnProp
var _snd := 0.0
var hive: Node3D
func _init() -> void: damage = 24.0; rate = 2.2; heat_per_shot = .02; alt_time = 5.0; color2 = Color(1, .75, .1); cool_rate = .32
func build() -> void:
	warheads.clear(); wings.clear()
	var hull := mat("hull", {"base": Color(.09, .03, .035), "veins": .25, "heat_from": .2, "heat_to": .5}); var shell := mat("hull", {"base": Color(.55, .02, .03), "gloss": .55, "edge": .6, "glow": color2}); var gl := mat("glow", {"energy": 1.6}); var ye := mat("glow", {"glow": color2, "energy": 1.5}); var head := mat("glow", {"glow": color, "glow2": color2, "energy": 1.2, "hot": .2}); var film := mat("field", {"glow2": color2, "flow": 30.0, "rim": .6, "energy": .55, "fill": .2})
	part(WpnKit.plate([-.19, -.01, -.15, .015, -.03, .02, .1, .0, .1, -.04, .0, -.055, -.035, -.055, -.055, -.155, -.11, -.155, -.1, -.05, -.17, -.035], .08, .018), hull)
	hive = pivot(Vector3(0, .085, -.09)); var cells := [Vector2.ZERO]; var rr := 3 if evolved else 2
	for r in range(1, rr + 1):
		for k in 6:
			var a := Vector2.from_angle(TAU * k / 6.0) * r; var b := Vector2.from_angle(TAU * (k + 1) / 6.0) * r
			for j in r: cells.append(a.lerp(b, float(j) / r))
	var tube := WpnKit.lathe([0, .0, 0, .0185, .19, .0185, .215, .0205, .222, .0195, .222, .0155, .13, .0145, .13, .0], 6, false); var rocket := WpnKit.lathe([0, 0, 0, .009, .05, .01, .075, .007, .09, 0], 8)
	var cap := WpnKit.lathe([-.006, 0, -.006, .007, -.002, .0125, .0, .0125], 6, false); var fin := WpnKit.lathe([-.002, .0135, -.008, .015, -.008, .0172, .01, .0185], 6, false); var lamp := mat("glow", {"glow": color2, "energy": 1.2, "hot": .2})
	for c: Vector2 in cells:
		var z := -.012 * c.length() * c.length() - .0; var p := Vector3(c.x * .0345, c.y * .0345, -z * 1.0 - .0); part(tube, hull if int(c.length() * 3) % 2 else shell, hive, p, Vector3(0, 0, 30)); warheads.append({"n": part(rocket, head, hive, p + Vector3(0, 0, -.125)), "on": 1.0, "p": p, "b": part(cap, head if int(c.length() * 3) % 2 else lamp, hive, p + Vector3(0, 0, .002), Vector3(0, 0, 30)), "s": part(fin, shell, hive, p, Vector3(0, 0, 30))})
	part(WpnKit.arc(.1 if not evolved else .135, .112 if not evolved else .147, .03, 0, 1, 6, .005), shell, hive, Vector3(0, 0, -.07)); part(WpnKit.arc(.098 if not evolved else .133, .1 if not evolved else .135, .012, 0, 1, 6, .001), gl, hive, Vector3(0, 0, -.1))
	for s in [1.0, -1.0]:          # mandibles, eyes and wing cases of the insect
		var w := pivot(Vector3(.085 * s, .07, -.1)); wings.append(w); w.scale = Vector3(s, 1, 1)
		part(WpnKit.loft([[Vector3(0, .0, -.1), Vector3(.03, .01, -.1), Vector3(.045, -.02, -.1), Vector3(.02, -.025, -.1)], [Vector3(.0, .035, 0), Vector3(.05, .035, .0), Vector3(.08, -.02, .0), Vector3(.05, -.03, .0)], [Vector3(.01, .05, .12), Vector3(.06, .05, .12), Vector3(.085, .0, .12), Vector3(.05, -.015, .12)], [Vector3(.03, .055, .25), Vector3(.045, .055, .25), Vector3(.05, .04, .25), Vector3(.035, .04, .25)]]), shell, w)
		part(WpnKit.plate([-.24, .0, -.1, .05, .1, .05, .14, .015, .0, -.01], .002, .0005), film, w, Vector3(.06, .03, .05), Vector3(0, 0, -62), Vector3(1, 1, .8))
		var m := pivot(Vector3(.1 * s, .02, -.28)); m.scale = Vector3(s, 1, 1); wings.append(m); part(WpnKit.tube([Vector3(-.01, 0, .05), Vector3(.035, .0, -.02), Vector3(.03, .0, -.1), Vector3(-.03, .0, -.16)], .014, 7, .002), shell, m); part(WpnKit.tube([Vector3(-.005, .011, .03), Vector3(.033, .013, -.02), Vector3(.029, .01, -.1), Vector3(-.02, .003, -.15)], .003, 5, .001), ye, m)
		part(WpnKit.ball(.021, 12), ye, null, Vector3(.05 * s, .005, -.02), Vector3.ZERO, Vector3(1, .7, 1.5))
	tip = pivot(Vector3(0, .085, -.38))
	if marks == null: marks = WpnMarks.new(); add_child(marks)
func animate(delta: float) -> void:
	var left := 1.0 - clampf(cool * rate, 0, 1); var n := warheads.size()
	for i in n:
		var w: Dictionary = warheads[i]; var want := 1.0 if (queue.is_empty() and left * n > i) else 0.0; if charge > 0.0: want = 1.0 + (1.0 if i < charge * n else 0.0)
		w.on = lerpf(w.on, want, minf(1, delta * 18)); w.n.position.z = w.p.z - .09 - .05 * w.on + .012 * sin(t * 40 + i) * maxf(0, w.on - 1.0); w.n.visible = w.on > .1; w.n.scale = Vector3.ONE * (.6 + .4 * w.on); w.b.scale = Vector3.ONE * clampf(.35 + .4 * w.on, .3, 1.15)
	var o := charge * 20.0 + 14.0 * flash + 2.0 * sin(t * 1.8) + (26.0 + 6.0 * sin(t * 50) if is_instance_valid(ride) else 0.0)
	for i in wings.size():
		var s := 1.0 if i < 2 else -1.0
		if i % 2 == 0: wings[i].rotation_degrees = Vector3(-o * .4, 0, -s * o * .9)
		else: wings[i].rotation_degrees.y = -s * (o * .8 - 4.0)
	hive.position.z = -.09 + .03 * flash; hive.rotation.z = lerpf(hive.rotation.z, charge * .52, minf(1, delta * 8)); var l := []
	var seen := {}
	for e in locks: if alive(e): seen[e] = seen.get(e, 0) + 1
	for e in seen: l.append([e.center(), 1.0, color if seen[e] < 3 else color2, 0.0])
	marks.show_marks(l)
func tick(delta: float, fire: bool, _fn: bool, alt: bool, alt_now: bool) -> void:
	_launch(delta)
	if is_instance_valid(ride): _ride(delta, alt)
	elif alt_now and alt_cool <= 0.0: _mount()
	if not ready_to_fire() or queue:
		if overheated: locks.clear(); charge = 0.0
		return
	if fire:
		_lk -= delta; locks = locks.filter(alive); var most := MOST + 4 * (shots() - 1) + (8 if evolved else 0)
		if _lk <= 0.0 and locks.size() < most:
			_lk = .05 / haste(); var c := in_cone(17.0, 90.0)
			if c:
				var best = c[0]; var bn := 999                 # spread the locks over everybody in view
				for e in c.slice(0, 12): var k := locks.count(e); if k < bn: bn = k; best = e
				locks.append(best); sfx("swarm_lock", null, .8 + .6 * locks.size() / MOST)
		charge = clampf(float(locks.size()) / most, 0.0, 1.0)
	elif locks or charge > 0.0 or Input.is_action_just_released("fire"):
		if locks.is_empty(): locks = [null, null, null, null]
		queue = locks.duplicate(); locks.clear(); charge = 0.0; player.recoil(1.0); jolt(.05, 8.0); FX.shake(.25)
func background(delta: float) -> void: _launch(delta); if is_instance_valid(ride): _let_go()
func unequipped() -> void:
	locks.clear(); charge = 0.0
	if is_instance_valid(ride): _let_go()
func _launch(delta: float) -> void:
	_rl -= delta
	while queue and _rl <= 0.0:
		_rl += .02; var e = queue.pop_front(); _side += 1; var b := player.camera.global_basis; var a := _side * 2.4; var d := (player.aim_dir() + (b.x * cos(a) + Game.up * (.35 + absf(sin(a)))) * .6).normalized()
		_rocket(muzzle.global_position, d, e if alive(e) else null, 1.0, 0)
		heat = minf(1.0, heat + (0.0 if Style.active else heat_per_shot * player.stats.v("heat"))); flash = 1.0; jolt(.008, .5, randf_range(-1, 1)); sfx("swarm", null, randf_range(.85, 1.25), -4.0)
		if queue.is_empty(): cool = 1.0 / (rate * haste()); if heat >= 1.0: overheated = true; sfx("overheat")
			
		if _side % 6 == 0: Events.weapon_fired.emit(self, false); FX.muzzle(muzzle.global_position, color, player.aim_dir())
	if queue.is_empty(): _rl = 0.0
func _rocket(p: Vector3, d: Vector3, e, mult: float, gen: int) -> void:
	var s := projectile(d, randf_range(26, 38), power() * mult); s.pos = p; s.off = Vector3.ZERO; s.look = "rocket"; s.size = .75; s.radius = .3; s.blast = 1.9 * area(); s.life = 4.0; s.proc = .25; s.knock = 2.0; s.target = e; s.homing = .01; s.accel = 45.0; s.color = color.lerp(color2, randf() * .8); s.pierce = 0
	s.data = {"w": randf_range(7, 15) * [-1, 1].pick_random(), "r": randf_range(.5, 1.3), "gen": gen, "aim": player.aim_from() + player.aim_dir() * 60.0}; s.on_tick = _fly; if evolved and gen < 2: s.on_hit = _hatch
	Shots.fire(s)
func _fly(s: Shot, delta: float) -> void:      # corkscrew that gets tighter near the prey
	var goal: Vector3 = s.target.center() if alive(s.target) else s.data.aim; var to := goal - s.pos; var l := to.length(); var sp := minf(s.vel.length(), 75.0)
	s.homing = clampf((s.age - .1) * 24.0, .01, 16.0) if alive(s.target) else .01
	var d := s.vel.normalized(); var side := d.cross(Game.up).normalized(); var k: float = s.data.r * clampf(l / 14.0, 0.0, 1.0) * clampf(3.0 - s.age, 0.0, 1.0)
	var w := side.rotated(d, s.age * s.data.w); var low := w.dot(Game.up)
	if low < 0.0: w -= Game.up * low * 1.3        # never dives into the floor
	if not alive(s.target) and s.age > .15: d = d.slerp(to.normalized(), minf(1.0, delta * 7.0))
	s.vel = (d + w * k * 9.0 * delta).normalized() * sp
	if fmod(s.age, .05) < delta: FX.trail_puff(s.pos, s.color, .3)
func _hatch(s: Shot, e, p: Vector3, _n: Vector3) -> void:
	if e == null or e.dead: return
	(func(): if is_instance_valid(player) and not alive(e): for i in 2: _rocket(p + Game.up * .5, (Game.up + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))).normalized(), Combat.nearest_enemy(p, 40.0), .8, s.data.gen + 1)).call_deferred()

# ---- the ride ----
func _mount() -> void:
	fired(true, 1.2, "swarm_alt"); alt_cool = alt_time; jolt(.08, 10.0); FX.shake(.4); var d := player.aim_dir()
	ride = prop(player.aim_from() + d * 2.5 - Game.up * .9, 6.0, _big); ride.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT; ride.vel = d * 30.0; ride.data = {"on": true}; ride.ended = _bang
	var sh := WpnMat.make("hull", {"base": Color(.42, .04, .07), "glow": color2, "edge": 1.0}, false); var gl := WpnMat.make("glow", {"glow": color2, "glow2": color, "flow": 3.0, "energy": 2.5}, false)
	ride.mesh(WpnKit.lathe([-1.1, .0, -1.1, .22, -.95, .34, -.3, .36, .6, .3, 1.1, .16, 1.35, .0], 10, false), sh); ride.mesh(WpnKit.lathe([-2.4, .0, -1.5, .16, -1.1, .22, -1.05, .0], 14), gl); ride.mesh(WpnKit.torus(.37, .03), gl, Vector3(0, 0, .1))
	for k in 4: ride.mesh(WpnKit.plate([-1.3, .3, -.5, .3, -.9, .75, -1.35, .85], .05, .015), sh, Vector3.ZERO, Vector3(0, 0, 90 * k + 45))
func _ride(delta: float, hold: bool) -> void:
	if not hold or ride.age > 2.6 * player.stats.v("duration"): _let_go(); return
	var d := player.aim_dir(); ride.vel = ride.vel.lerp(d * 44.0, minf(1, delta * 7)); player.launch(ride.vel); _place_ride(); _snd -= delta
	if _snd <= 0.0: _snd = .12; sfx("swarm_ride", null, .8 + ride.age * .2); FX.trail_puff(ride.global_position + ride.global_basis.z * 1.5, color2, 1.2); FX.shake(.08)
	for e in on_line(player.center(), ride.global_position, 1.2): Combat.damage(e, make_hit(power() * 4.0, e.center(), d, 30.0, .5)); ride.data.on = false; ride.end(); return
func _place_ride() -> void:
	var d := ride.vel.normalized(); ride.global_position = player.aim_from() + d * 2.6 - player.camera.global_basis.y * 1.0; ride.global_basis = Basis.looking_at(d, Game.up if absf(d.dot(Game.up)) < .98 else Vector3.RIGHT)
func _let_go() -> void: ride.data.on = false; ride.vel = player.aim_dir() * 70.0; ride.age = 0.0; ride.life = 3.0; ride = null; alt_cool = alt_time
func _big(o: WpnProp, d: float) -> void:
	var v := o.vel.normalized(); var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o.global_position - v * (2.0 if o.data.on else .5), o.global_position + v * 1.6 + o.vel * d, 1))
	if r: o.end(); return
	if o.data.on: return
	var a := o.global_position; o.global_position += o.vel * d; o.look_at(a + o.vel * 2.0, Game.up if absf(v.dot(Game.up)) < .98 else Vector3.RIGHT); FX.trail_puff(a, color2, .9)
	if on_line(a, o.global_position, .6): o.end()
func _bang(o: WpnProp) -> void:
	if not is_inside_tree() or not is_instance_valid(player): return
	var p := o.global_position; var r := 7.5 * area(); if ride == o: ride = null; player.launch(player.velocity * .25 + Game.up * 17.0)
	Combat.blast(p, r, make_hit(power() * 9.0, p, Vector3.UP, 30.0, .8, "fire"), .5); FX.explosion(p, color, r); FX.ring(p, color2, r * 1.5, .5, Game.up); FX.shake(.8, p); sfx("swarm_boom", p); Game.hitstop(.05); rocket_jump(p, r, 16.0)
	if evolved: for i in 10: _rocket(p + Game.up, Vector3(cos(i), 0, sin(i)) + Game.up, Combat.nearest_enemy(p, 50.0), .8, 1)
