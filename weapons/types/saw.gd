extends Weapon
## HALO SAWS: hold to throw disc after disc; each one jumps from body to body. Alt: a ring of saws around you, which then flies at them.
enum {OUT, ORBIT, MINI}
var discs: Array = []          ## WpnProp with data
var chassis_disc: Node3D
var disc_n: Node3D
var spares: Array[Node3D] = []
var arms: Array[Node3D] = []
var spin := 0.0
var load_t := 1.0
var orb_t := 0.0               ## how long the halo still turns
var orbiting := false
var orbit_a := 0.0
func _init() -> void: damage = 15.0; rate = 5.0; heat_per_shot = .03; alt_time = 9.0; color2 = Color(1, .95, .2)
static var _dm := {}
## the saw: toothed rim, spokes, glowing ring. 1 m radius, flat in the XZ plane
static func disc_meshes() -> Array:
	if _dm.is_empty():
		var k := WpnKit.new(); const T := 14
		for i in T:
			var a := TAU * i / T; var b := TAU * (i + 1) / T; var A := Vector3(cos(a), 0, sin(a)) * .78; var B := Vector3(cos(b), 0, sin(b)) * .78; var tipp := Vector3(cos(b + .12), 0, sin(b + .12)) * 1.06; var h := Vector3(0, .035, 0)
			k._facing(A + h, B + h, tipp, Vector3.UP, 0.0); k._facing(A - h, B - h, tipp, Vector3.DOWN, 0.0); k._facing(A + h, A - h, tipp, A, 1.0); k._facing(A + h, tipp, B + h, Vector3.UP, 1.0)
		_dm.teeth = k.mesh(); _dm.rim = WpnKit.arc(.66, .82, .09, 0, 1, 42, .02); _dm.glow = WpnKit.arc(.58, .66, .05, 0, 1, 42, .01); _dm.hub = WpnKit.arc(.1, .24, .12, 0, 1, 24, .02)
		_dm.spoke = WpnKit.plate([-.03, .2, .06, .2, .2, .42, .12, .62, .02, .62, .1, .42], .04, .01)
	return [_dm.teeth, _dm.rim, _dm.glow, _dm.hub, _dm.spoke]
func _disc(parent: Node3D, hull: Material, gl: Material, gold: Material) -> void:
	var m := disc_meshes(); part(m[0], gold, parent); part(m[1], hull, parent, Vector3.ZERO, Vector3(90, 0, 0)); part(m[2], gl, parent, Vector3.ZERO, Vector3(90, 0, 0)); part(m[3], hull, parent, Vector3.ZERO, Vector3(90, 0, 0))
	for i in 5: part(m[4], hull, parent, Vector3.ZERO, Vector3(90, 72.0 * i, 0)).rotation_degrees = Vector3(0, 72.0 * i, 90)
func build() -> void:
	spares.clear(); arms.clear()
	var hull := mat("hull", {"base": Color(.05, .08, .04), "veins": .3}); var steel := mat("hull", {"base": Color(.3, .36, .3), "gloss": 1.3, "edge": .6}); var gl := mat("glow", {"energy": 1.5}); var gold := mat("hull", {"base": Color(.5, .55, .12), "gloss": 1.5, "edge": 1.4}); var ye := mat("glow", {"glow": color2, "energy": 1.4})
	part(WpnKit.plate([-.2, -.02, -.17, .03, -.05, .045, .1, .03, .24, .012, .24, -.02, .1, -.035, .02, -.045, -.0, -.15, -.055, -.155, -.05, -.05, -.17, -.05], .075, .014), hull)
	part(WpnKit.plate([-.14, .035, -.03, .06, .08, .046, .05, .03], .045, .006), steel)
	for s in [1.0, -1.0]:
		var a := pivot(Vector3(.045 * s, .0, -.1)); arms.append(a)
		a.scale = Vector3(s, 1, 1)
		part(WpnKit.loft([[Vector3(0, .014, .06), Vector3(.02, .01, .06), Vector3(.02, -.012, .06), Vector3(0, -.016, .06)], [Vector3(.05, .016, -.04), Vector3(.082, .01, -.04), Vector3(.082, -.01, -.04), Vector3(.05, -.014, -.04)], [Vector3(.105, .014, -.17), Vector3(.13, .008, -.17), Vector3(.13, -.008, -.17), Vector3(.105, -.012, -.17)], [Vector3(.1, .01, -.28), Vector3(.114, .004, -.28), Vector3(.114, -.004, -.28), Vector3(.1, -.008, -.28)], [Vector3(.06, .003, -.36), Vector3(.066, .002, -.36), Vector3(.066, -.002, -.36), Vector3(.06, -.003, -.36)]]), steel, a)
		part(WpnKit.tube([Vector3(.06, .016, -.04), Vector3(.117, .013, -.17), Vector3(.107, .009, -.28), Vector3(.064, .005, -.35)], .0035, 6), gl, a)
	chassis_disc = pivot(Vector3(0, .012, -.27), Vector3(0, 0, -6)); disc_n = pivot(Vector3.ZERO, Vector3.ZERO, chassis_disc); disc_n.scale = Vector3.ONE * (.125 if evolved else .1); _disc(disc_n, steel, gl, gold)
	if evolved: for k in 2: part(WpnKit.lathe([0, .135 + .03 * k, 0, .155 + .03 * k], 48), mat("disk", {"glow2": color2, "energy": 1.4, "spin": 3.0}), chassis_disc, Vector3.ZERO, Vector3(90, 0, 0))
	part(WpnKit.lathe([-.02, .0, -.02, .022, .02, .026, .03, .018, .03, 0], 8, false), ye, chassis_disc, Vector3.ZERO, Vector3(90, 0, 0))
	for k in 2: var q := pivot(Vector3(.0, .066 + .02 * k, .03 + .012 * k), Vector3(-8, 0, 0)); q.scale = Vector3.ONE * .062; _disc(q, hull, gl, gold); spares.append(q)
	part(WpnKit.lathe([-.0, .012, .07, .009, .075, .0], 8), ye, null, Vector3(0, .05, .03), Vector3(90, 0, 0))
	tip = pivot(Vector3(0, .012, -.4))
func animate(delta: float) -> void:
	spin += delta * (9.0 + 30.0 * float(orbiting) + 25.0 * flash); load_t = minf(1.0, load_t + delta * 9.0)
	disc_n.rotation.y = -spin; chassis_disc.position.z = lerpf(-.12, -.27, load_t); chassis_disc.scale = Vector3.ONE * lerpf(.5, 1.0, load_t)
	for k in 2: spares[k].rotation.y = spin * .3
	var o := 10.0 * flash + (8.0 if orbiting else 0.0) + 2.0 * sin(t * 2.0)
	for k in 2: arms[k].rotation_degrees.y = lerpf(arms[k].rotation_degrees.y, -o * (1 if k == 0 else -1), minf(1, delta * 18))
	if orbiting: rest_rot = rest_rot.lerp(Vector3(6, -4, 0), minf(1, delta * 10))
	else: rest_rot = rest_rot.lerp(Vector3.ZERO, minf(1, delta * 10))
func tick(delta: float, fire: bool, _fn: bool, _alt: bool, alt_now: bool) -> void:
	_orbit(delta)
	if alt_now and alt_cool <= 0.0 and not orbiting:
		orbiting = true; orb_t = 4.5 * player.stats.v("duration"); charge = 1.0; fired(true, .5, "saw_alt"); jolt(.03, -4.0); FX.ring(player.center(), color, 4.0, .3, Game.up)
		for i in 5 + shots(): discs.append(_spawn(player.center(), Vector3.ZERO, ORBIT, 1.0))
	if fire and ready_to_fire() and discs.size() < 26:
		var n := shots(); load_t = 0.0
		for i in n: var d := spread_dir(.3, i, n); discs.append(_spawn(player.aim_from() + d * 1.6 - player.camera.global_basis.y * .35, d * 70.0 * player.stats.v("shot_speed"), OUT, 1.0))
		fired(false, .6); jolt(.03, 3.0, -6.0)
func background(delta: float) -> void: _orbit(delta)
func _spawn(pos: Vector3, v: Vector3, state: int, mult: float) -> WpnProp:
	var o := prop(pos, 1.9 * player.stats.v("duration") if state != MINI else 1.1, _fly); o.vel = v; var small := state == MINI
	var hull := _wm("hull", {"base": Color(.3, .36, .3), "glow": color, "edge": .8}); var s := Node3D.new(); o.add_child(s); _disc(s, hull, _wm("glow", {"glow": color, "energy": 1.8}), _wm("hull", {"base": Color(.5, .55, .12), "glow": color2, "edge": 2.0})); s.name = "spin"
	var r := (.34 if small else .62 * (1.5 if evolved else 1.0)) * sqrt(area()); s.scale = Vector3.ONE * r
	o.data = {"state": state, "r": r, "bounce": 4 + int(player.stats.v("bounce")), "seen": {}, "grind": 0.0, "on": null, "tick": 0.0, "mult": mult * (.5 if small else 1.0), "i": discs.size(), "trail": 0.0, "fling": false, "hops": 3 + int(player.stats.v("pierce"))}; return o
static var _wmc := {}
func _wm(k: String, p: Dictionary) -> ShaderMaterial:      # shared by all discs
	var key := k + str(p)
	if not _wmc.has(key): _wmc[key] = WpnMat.make(k, p, false)
	return _wmc[key]
func _fly(o: WpnProp, d: float) -> void:
	if not is_instance_valid(player): o.end(); return
	var k := o.data; var s: Node3D = o.get_node("spin"); s.rotation.y -= d * 30.0; s.scale = Vector3.ONE * k.r * clampf(o.global_position.distance_to(player.aim_from()) / 7.0, .25, 1.0)      # never a wall in front of the eyes
	for e in k.seen.keys():
		k.seen[e] -= d
		if k.seen[e] <= 0.0: k.seen.erase(e)
	var a := o.global_position; var v := o.vel
	if k.state == ORBIT:
		var ring := discs.filter(func(q): return is_instance_valid(q) and q.data.state == ORBIT); var me := ring.find(o)
		var an := orbit_a + TAU * me / maxi(1, ring.size()); var r := 2.8 * sqrt(area())
		o.global_position = a.lerp(player.center() + Vector3(cos(an) * r, sin(an * 2.0 + me) * .35, sin(an) * r), minf(1, d * 16)); o.age = 0.0; _touch(o, a, o.global_position, .3); return
	var e = Combat.nearest_enemy(a + v.normalized() * 7.0, 9.0, k.seen.keys())          # bends toward the next body, a little
	if e and is_instance_valid(e): v = v.slerp((e.center() - a).normalized() * v.length(), minf(1, d * (3.5 + player.stats.v("homing") + (6.0 if k.fling else 0.0)))); o.vel = v
	var b := a + v * d; var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b + v.normalized() * .35, 1))
	if r:
		FX.impact(r.position, r.normal, color); sfx("saw_bounce", r.position, randf_range(.9, 1.2)); k.bounce -= 1; v = v.bounce(r.normal); b = r.position + r.normal * .4; k.seen.clear()
		var near_e = Combat.nearest_enemy(b, 26.0, [], true)          # a bounce smells blood
		if near_e: v = (near_e.center() - b).normalized() * v.length()
		o.vel = v
		if evolved and k.state == OUT and discs.size() < 20: for q in [-1.0, 1.0]: discs.append(_spawn(b, v.rotated(r.normal, .6 * q), MINI, 1.0))
		if k.bounce < 0: o.end(); return
	o.global_position = b; _touch(o, a, b, 0.0); k.trail -= d
	if k.trail <= 0.0: k.trail = .03; FX.trail_puff(b, color, .4 * k.r)
## each body it cuts sends it on to the next one
func _touch(o: WpnProp, a: Vector3, b: Vector3, cd: float) -> void:
	var k := o.data
	for e in on_line(a, b, k.r):
		if k.seen.has(e): continue
		k.seen[e] = .3 if cd <= 0.0 else cd; var h := make_hit(power() * (2.0 if cd <= 0.0 else .9) * k.mult, b, (b - a).normalized(), 7.0 if cd > 0.0 else 3.0, .5); Combat.damage(e, h); FX.hit_spark(b, (a - b).normalized(), h); sfx("saw_cut", b, randf_range(.9, 1.15))
		if cd > 0.0: continue
		k.hops -= 1; k.mult *= .85
		if k.hops < 0: o.end(); return
		var next = Combat.nearest_enemy(b, 22.0, k.seen.keys(), true)
		if next: o.vel = (next.center() - b).normalized() * o.vel.length(); o.age = minf(o.age, .6)
		elif alive(e): o.vel = (-o.vel + Vector3(randf_range(-1, 1), randf_range(0, 1), randf_range(-1, 1)) * 30.0).normalized() * o.vel.length(); k.seen[e] = .12          # alone: it turns round and cuts again
		return
func _shield() -> void:
	for o in discs:
		if o.data.state == ORBIT:
			for s: Shot in Shots.list: if not s.friendly and not s.dead and s.pos.distance_squared_to(o.global_position) < 2.2: s.dead = true; FX.hit_spark(s.pos, Game.up, null)
func _fling() -> void:
	orbiting = false; charge = 0.0; var d := player.aim_dir(); var c := player.aim_from() + d * 40.0; var l := in_cone(25.0, 60.0); if l: c = l[0].center()
	for o in discs:
		if not is_instance_valid(o) or o.data.state != ORBIT: continue
		o.data.state = OUT; o.age = 0.0; o.data.seen.clear(); o.data.fling = true; o.data.mult = 1.6; o.vel = (c - o.global_position).normalized() * 58.0
	FX.ring(player.center(), color, 5.0, .3, Game.up); FX.shake(.3); sfx("saw_fling"); jolt(.07, 6.0); Events.weapon_fired.emit(self, true)
func _orbit(delta: float) -> void:
	discs = discs.filter(func(o): return is_instance_valid(o) and not o.is_queued_for_deletion()); orbit_a += delta * 6.5
	if not orbiting: return
	orb_t -= delta; charge = clampf(orb_t / 4.5, 0.0, 1.0); _shield()
	if orb_t <= 0.0: _fling()
