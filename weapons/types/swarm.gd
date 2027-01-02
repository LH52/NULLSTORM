extends Weapon
## LOCUST ROCKETS: hold, and rockets stream out and find whoever you look at. Alt: two dozen at once, shared out between all.
const MOST := 22
var locks: Array = []          ## enemies, the same one several times is fine
var queue: Array = []
var _lk := 0.0
var _rl := 0.0
var _side := 0
var marks: WpnMarks
var warheads: Array = []
var wings: Array[Node3D] = []
var eyes: Array = []
var hive: Node3D
func _init() -> void: damage = 15.0; rate = 8.0; heat_per_shot = .018; alt_time = 6.0; color2 = Color(1, .75, .1); cool_rate = .36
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
	var o := charge * 20.0 + 14.0 * flash + 2.0 * sin(t * 1.8)
	for i in wings.size():
		var s := 1.0 if i < 2 else -1.0
		if i % 2 == 0: wings[i].rotation_degrees = Vector3(-o * .4, 0, -s * o * .9)
		else: wings[i].rotation_degrees.y = -s * (o * .8 - 4.0)
	hive.position.z = -.09 + .03 * flash; hive.rotation.z = lerpf(hive.rotation.z, charge * .52, minf(1, delta * 8)); var l := []
	var seen := {}
	for e in locks: if alive(e): seen[e] = seen.get(e, 0) + 1
	for e in seen: l.append([e.center(), 1.0, color if seen[e] < 3 else color2, 0.0])
	marks.show_marks(l)
func tick(delta: float, fire: bool, _fn: bool, _alt: bool, alt_now: bool) -> void:
	_launch(delta); _lk -= delta
	if _lk <= 0.0: _lk = .08; locks = in_cone(13.0, 95.0).slice(0, 5)
	if alt_now and alt_cool <= 0.0: _plague()
	if fire and ready_to_fire():
		var n := shots(); _side += 1; locks = locks.filter(alive)
		for i in n: _rocket(muzzle.global_position, _out(.16), locks[(_side + i) % locks.size()] if locks else null, 1.0, 0)
		fired(false, .3); jolt(.014, 1.2, randf_range(-1.5, 1.5))
func background(delta: float) -> void: _launch(delta)
func unequipped() -> void: locks.clear()
func _launch(delta: float) -> void:
	_rl -= delta; charge = float(queue.size()) / MOST
	while queue and _rl <= 0.0: _rl += .03; var e = queue.pop_front(); _side += 1; _rocket(muzzle.global_position, _out(.75), e if alive(e) else null, 1.25, 0); flash = 1.0; jolt(.008, .5, randf_range(-1, 1)); sfx("swarm", null, randf_range(.85, 1.25), -4.0)
	if queue.is_empty(): _rl = 0.0
func _rocket(p: Vector3, d: Vector3, e, mult: float, gen: int) -> void:
	var s := projectile(d, randf_range(40, 52), power() * mult); s.pos = p; s.off = Vector3.ZERO; s.look = "rocket"; s.size = .75; s.radius = .3; s.blast = 2.4 * area(); s.life = 4.0; s.proc = .25; s.knock = 2.0; s.target = e; s.homing = .01; s.accel = 70.0; s.color = color.lerp(color2, randf() * .8); s.pierce = 0
	s.data = {"w": randf_range(7, 15) * [-1, 1].pick_random(), "r": randf_range(.3, .9), "gen": gen, "aim": player.aim_from() + player.aim_dir() * 60.0}; s.on_tick = _fly; if evolved and gen < 2: s.on_hit = _hatch
	Shots.fire(s)
func _fly(s: Shot, delta: float) -> void:      # corkscrew that gets tighter near the prey
	var goal: Vector3 = s.target.center() if alive(s.target) else s.data.aim; var to := goal - s.pos; var l := to.length(); var sp := minf(s.vel.length(), 105.0)
	s.homing = clampf((s.age - .03) * 120.0, .01, 24.0 if l > 7.0 else 45.0) if alive(s.target) else .01
	var d := s.vel.normalized(); var side := d.cross(Game.up).normalized(); var k: float = s.data.r * clampf(l / 14.0, 0.0, 1.0) * clampf(3.0 - s.age, 0.0, 1.0)
	var w := side.rotated(d, s.age * s.data.w); var low := w.dot(Game.up)
	if low < 0.0: w -= Game.up * low * 1.3        # never dives into the floor
	if not alive(s.target) and s.age > .15: d = d.slerp(to.normalized(), minf(1.0, delta * 7.0))
	s.vel = (d + w * k * 9.0 * delta).normalized() * sp
	if fmod(s.age, .05) < delta: FX.trail_puff(s.pos, s.color, .3)
func _hatch(s: Shot, e, p: Vector3, _n: Vector3) -> void:
	if e == null or e.dead: return
	(func(): if is_instance_valid(player) and not alive(e): for i in 2: _rocket(p + Game.up * .5, (Game.up + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))).normalized(), Combat.nearest_enemy(p, 40.0), .8, s.data.gen + 1)).call_deferred()
func _out(wide: float) -> Vector3: var b := player.camera.global_basis; var a := _side * 2.4; return (player.aim_dir() + (b.x * cos(a) + Game.up * (.35 + absf(sin(a)))) * wide).normalized()
## alt: everybody in sight gets his share of two dozen rockets
func _plague() -> void:
	fired(true, 1.2, "swarm_alt"); jolt(.07, 9.0); FX.shake(.35); var l := in_cone(50.0, 110.0).slice(0, 12); queue.clear()
	for i in MOST + 4 * (shots() - 1) + (8 if evolved else 0): queue.append(l[i % l.size()] if l else null)
