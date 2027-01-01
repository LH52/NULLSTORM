extends Weapon
## HALO SAWS: a few discs that bounce, grind and come home. Catch and throw again at once: hot catch, more damage. Alt: orbit shield, release to fling.
enum {OUT, BACK, ORBIT, MINI}
var discs: Array = []          ## WpnProp with data
var owned := 3
var chassis_disc: Node3D
var disc_n: Node3D
var spares: Array[Node3D] = []
var arms: Array[Node3D] = []
var spin := 0.0
var load_t := 1.0
var hot := 0.0
var orbiting := false
var orbit_a := 0.0
func _init() -> void: damage = 12.0; rate = 4.5; heat_per_shot = .045; alt_time = .3; color2 = Color(1, .95, .2)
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
	tip = pivot(Vector3(0, .012, -.4)); owned = 4 if evolved else 3
func animate(delta: float) -> void:
	spin += delta * (9.0 + 30.0 * float(orbiting) + 25.0 * flash); load_t = minf(1.0, load_t + delta * 9.0); var free := _free()
	disc_n.rotation.y = -spin; chassis_disc.visible = free > 0 and not orbiting; chassis_disc.position.z = lerpf(-.12, -.27, load_t); chassis_disc.scale = Vector3.ONE * lerpf(.5, 1.0, load_t)
	for k in 2: spares[k].visible = free > k + 1 and not orbiting; spares[k].rotation.y = spin * .3
	var o := 10.0 * flash + (14.0 if orbiting or free == 0 else 0.0) + 2.0 * sin(t * 2.0)
	for k in 2: arms[k].rotation_degrees.y = lerpf(arms[k].rotation_degrees.y, -o * (1 if k == 0 else -1), minf(1, delta * 18))
	if orbiting: rest_rot = rest_rot.lerp(Vector3(28, -14, 0), minf(1, delta * 10))
	else: rest_rot = rest_rot.lerp(Vector3.ZERO, minf(1, delta * 10))
func _max() -> int: return owned + shots() - 1
func _free() -> int:
	var n := 0
	for o in discs: if is_instance_valid(o) and o.data.state != MINI: n += 1
	return _max() - n
func tick(delta: float, fire: bool, _fn: bool, alt: bool, alt_now: bool) -> void:
	discs = discs.filter(func(o): return is_instance_valid(o) and not o.is_queued_for_deletion()); hot = maxf(0.0, hot - delta); orbit_a += delta * 6.5
	if orbiting:
		add_heat(.2 * delta); _shield()
		if not alt or overheated: _fling()
		return
	if alt_now and alt_cool <= 0.0 and not overheated:
		orbiting = true; charge = 1.0; sfx("saw_alt"); jolt(.03, -4.0)
		while _free() > 0: discs.append(_spawn(player.center(), Vector3.ZERO, ORBIT, 1.0))
		for o in discs: if o.data.state != MINI: o.data.state = ORBIT
		return
	if fire and ready_to_fire() and _free() > 0:
		var m := 1.4 if hot > 0.0 else 1.0; var d := spread_dir(.3); discs.append(_spawn(player.aim_from() + d * 1.6 - player.camera.global_basis.y * .45, d * 46.0 * player.stats.v("shot_speed"), OUT, m)); load_t = 0.0
		fired(false, .7 if m == 1.0 else 1.1); jolt(.035, 3.0, -6.0)
		if m > 1.0: sfx("saw_hot"); hot = 0.0
func background(_d: float) -> void: if orbiting: _fling()
func unequipped() -> void: if orbiting: _fling()
func _spawn(pos: Vector3, v: Vector3, state: int, mult: float) -> WpnProp:
	var o := prop(pos, 9.0 if state != MINI else 1.3, _fly); o.vel = v; var small := state == MINI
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
	var k := o.data; var s: Node3D = o.get_node("spin"); s.rotation.y -= d * 30.0; s.scale = Vector3.ONE * k.r * clampf(o.global_position.distance_to(player.aim_from()) / 8.0, .2, 1.0)      # never a wall in front of the eyes
	for e in k.seen.keys():
		k.seen[e] -= d
		if k.seen[e] <= 0.0: k.seen.erase(e)
	var a := o.global_position; var v := o.vel
	match int(k.state):
		ORBIT:
			var ring := discs.filter(func(q): return is_instance_valid(q) and q.data.state == ORBIT); var n := ring.size(); var me := ring.find(o)
			var an := orbit_a + TAU * me / maxi(1, n); var r := 2.5 * sqrt(area()); var f := Basis(Vector3.UP, 0) * Vector3(cos(an) * r, sin(an * 2.0 + me) * .35, sin(an) * r)
			o.global_position = a.lerp(player.center() + f, minf(1, d * 16)); o.age = minf(o.age, 1.0); _touch(o, a, o.global_position, .35); return
		BACK:
			v = v.lerp((player.center() - a).normalized() * 62.0, minf(1, d * 9)); o.vel = v
			if a.distance_to(player.center()) < 2.0: _catch(o); return
			if o.age > 8.0: o.end(); return
		OUT: if o.age > .85 * player.stats.v("duration"): _home(o)
	if k.grind > 0.0:          # stuck in a body, chewing
		k.grind -= d; k.tick -= d
		if k.grind <= 0.0 or not alive(k.on):          # done here: jump to the next body
			k.grind = 0.0; var e = Combat.nearest_enemy(a, 13.0, k.seen.keys(), true)
			if e and k.hops > 0 and k.state == OUT: k.hops -= 1; o.age = minf(o.age, .5); v = (e.center() - a).normalized() * v.length(); o.vel = v
		else:
			o.global_position = a.lerp(k.on.center() - v.normalized() * k.on.radius * .6, minf(1, d * 12))
			if k.tick <= 0.0: k.tick = .055; var h := make_hit(power() * .34 * k.mult, o.global_position, v.normalized(), .5, .15); Combat.damage(k.on, h); FX.hit_spark(o.global_position, -v.normalized(), h)
			return
	if k.fling or player.stats.v("homing") > 0.0 and k.state != BACK:
		var e = Combat.nearest_enemy(a + v.normalized() * 6.0, 16.0, k.seen.keys())
		if e: v = v.slerp((e.center() - a).normalized() * v.length(), minf(1, d * (7.0 if k.fling else player.stats.v("homing")))); o.vel = v
	var b := a + v * d
	if k.state != BACK:
		var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b + v.normalized() * .35, 1))
		if r:
			FX.impact(r.position, r.normal, color); sfx("saw_bounce", r.position, randf_range(.9, 1.2)); k.bounce -= 1; v = v.bounce(r.normal); o.vel = v; b = r.position + r.normal * .4; k.seen.clear()
			var e = Combat.nearest_enemy(b, 24.0, [], true)          # a bounce smells blood
			if e: v = v.lerp((e.center() - b).normalized() * v.length(), .6).normalized() * v.length(); o.vel = v
			if evolved and k.state == OUT and discs.size() < 14: for q in [-1.0, 1.0]: discs.append(_spawn(b, v.rotated(r.normal, .6 * q), MINI, 1.0))
			if k.bounce < 0:
				if k.state == MINI: o.end(); return
				_home(o)
	o.global_position = b; _touch(o, a, b, 0.0)
	k.trail -= d
	if k.trail <= 0.0: k.trail = .03; FX.trail_puff(b, color, .35 * k.r)
func _home(o: WpnProp) -> void: o.data.state = BACK; o.data.seen.clear(); o.data.fling = false
func _touch(o: WpnProp, a: Vector3, b: Vector3, cd: float) -> void:
	var k := o.data
	for e in on_line(a, b, k.r):
		if k.seen.has(e): continue
		k.seen[e] = .45 if cd <= 0.0 else cd; var h := make_hit(power() * (.9 if cd <= 0.0 else .7) * k.mult, b, (b - a).normalized(), 7.0 if cd > 0.0 else 2.0, .4); Combat.damage(e, h); FX.hit_spark(b, (a - b).normalized(), h); sfx("saw_cut", b, randf_range(.9, 1.15))
		if cd <= 0.0 and alive(e) and k.state != MINI: k.grind = .28; k.on = e; k.tick = .03; return
	if Swarm.count() > 0: Swarm.blast(b, k.r + .5, make_hit(power() * .8 * k.mult, b))
func _catch(o: WpnProp) -> void: o.end(); discs.erase(o); hot = .4; sfx("saw_catch", null, randf_range(.95, 1.1)); flash = .5
func _shield() -> void:
	for o in discs:
		if o.data.state == ORBIT:
			for s: Shot in Shots.list: if not s.friendly and not s.dead and s.pos.distance_squared_to(o.global_position) < 2.2: s.dead = true; FX.hit_spark(s.pos, Game.up, null)
func _fling() -> void:
	orbiting = false; charge = 0.0; alt_cool = alt_time; var d := player.aim_dir(); var c := player.aim_from() + d * 40.0; var l := in_cone(25.0, 60.0); if l: c = l[0].center()
	for o in discs:
		if not is_instance_valid(o) or o.data.state != ORBIT: continue
		o.data.state = OUT; o.age = 0.0; o.data.seen.clear(); o.data.fling = true; o.data.mult = 1.6; o.vel = (c - o.global_position).normalized() * 58.0
	FX.ring(player.center(), color, 5.0, .3, Game.up); FX.shake(.3); sfx("saw_fling"); jolt(.07, 6.0); Events.weapon_fired.emit(self, true)
