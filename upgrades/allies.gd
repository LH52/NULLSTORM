class_name UpAllies extends Node3D
## Everything that fights for the player: pet stars, risen ghosts, drones. Also draws the clones and moons.
class Ally:
	var kind := ""
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var target = null
	var think := 0.0
	var cool := 0.0
	var life := 9999.0
	var seed_ := 0.0
	var color := Color.WHITE
	var count := 0
const LIMIT := {"pet": 56, "ghost": 14, "drone": 4}
var m: Effects
var list: Array[Ally] = []
var you: UpCrowd              ## clones put themselves here in their draw hook
var planets: UpCrowd
var _crowds := {}
func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	you = UpCrowd.make("you", UpLooks.GHOST, 24); planets = UpCrowd.make("ball", UpLooks.PLANET, 40); add_child(you); add_child(planets)
	for k in LIMIT: _crowds[k] = UpCrowd.make(k, UpLooks.GHOST if k == "ghost" else UpLooks.SOLID, LIMIT[k]); add_child(_crowds[k])
func count(kind: String) -> int:
	var c := 0
	for a in list: if a.kind == kind: c += 1
	return c
func add(kind: String, pos: Vector3, life := 9999.0, color := Color(0.6, 1, 0.9), limit := 99) -> Ally:
	if count(kind) >= mini(limit, LIMIT[kind]): return null
	var a := Ally.new(); a.kind = kind; a.pos = pos; a.life = life; a.color = color; a.seed_ = randf() * TAU; a.cool = randf_range(0.2, 0.7); a.vel = Game.up * 6.0; list.append(a); return a
func new_room() -> void:
	list = list.filter(func(a): return a.kind != "ghost")
	for a in list: a.pos = m.p.center() + Vector3(randf_range(-2, 2), randf_range(0, 2), randf_range(-2, 2)); a.target = null; a.vel = Vector3.ZERO
func step(delta: float) -> void:
	if list.is_empty(): return
	var home := m.p.center(); var drones := 0; var gone := false; var cult := m.syn.has("cult")
	for a in list:
		a.life -= delta; a.cool -= delta; a.think -= delta
		if a.life <= 0.0: gone = true; FX.trail_puff(a.pos, a.color, 1.2); continue
		if a.target != null and (not is_instance_valid(a.target) or a.target.dead): a.target = null
		match a.kind:
			"pet":
				if a.think <= 0.0:
					a.think = randf_range(0.25, 0.5); a.target = Combat.nearest_enemy(a.pos, 26.0) if randf() < 0.6 else null
					if a.target == null: var l := m.some(1); if l: a.target = l[0]
				var goal: Vector3 = a.target.center() if a.target else home + Vector3(cos(m.now * 1.7 + a.seed_) * 3.0, sin(m.now * 2.3 + a.seed_ * 2.0) * 0.8 + 1.2, sin(m.now * 1.7 + a.seed_) * 3.0)
				var d: Vector3 = goal - a.pos; var l2 := d.length()
				a.vel = a.vel.lerp(d / maxf(l2, 0.1) * (24.0 if a.target else minf(l2 * 5.0, 40.0)) + Vector3(sin(m.now * 9.0 + a.seed_), cos(m.now * 8.0 + a.seed_), sin(m.now * 7.0 - a.seed_)) * 3.0, 1.0 - exp(-delta * 6.0))
				if a.target and l2 < a.target.radius + 1.0 and a.cool <= 0.0:
					a.cool = 0.5; a.vel = -a.vel * 0.7 + Game.up * 5.0
					m.deal(a.target, m.flat(9.0), "pets", "", 2)
					if m.syn.has("badpets") and randf() < 0.35: m.boom(a.pos, 3.5, m.flat(38.0), "pets", Color(0.7, 1, 0.1), "", 2); a.pos = home; a.vel = Game.up * 9.0
			"ghost":
				if a.think <= 0.0: a.think = 0.5; a.target = Combat.nearest_enemy(a.pos, 60.0)
				var goal: Vector3 = (a.target.center() + (a.pos - a.target.center()).normalized().rotated(Game.up, 0.5) * 8.0 + Game.up * 2.0) if a.target else home + Vector3(cos(a.seed_ + m.now), 1.5, sin(a.seed_ + m.now)) * 4.0
				a.vel = a.vel.lerp((goal - a.pos).limit_length(1.0) * 17.0, 1.0 - exp(-delta * 4.0))
				if a.target and a.cool <= 0.0:
					a.cool = 0.38 if cult else 0.75
					var b := m.shoot(a.pos, (a.target.center() - a.pos).normalized() * 55.0, m.flat(20.0), "ghosts", a.color, "shard", 4.0, 2)
					if b: b.target = a.target
			"drone":
				var side := (drones % 2) * 2 - 1; var goal := home + m.p.global_basis.x * side * (1.5 + 0.7 * int(drones / 2.0)) + Game.up * (1.0 + 0.3 * sin(m.now * 2.0 + a.seed_)); drones += 1
				a.vel = (goal - a.pos) * 9.0
				if a.pos.distance_to(goal) > 25.0: a.pos = goal
				if a.think <= 0.0:
					a.think = 0.25; var dir := m.p.aim_dir(); var best = null; var bs := 0.0
					for e in Game.enemies:
						if not is_instance_valid(e) or e.dead: continue
						var q: Vector3 = e.center() - home; var sc := maxf(0.1, 1.0 + q.normalized().dot(dir)) / (12.0 + q.length())
						if sc > bs: bs = sc; best = e
					a.target = best
				if a.target and a.cool <= 0.0:
					a.cool = 0.5; a.count += 1; var d: Vector3 = (a.target.center() - a.pos).normalized(); var rocket := m.syn.has("airforce") and a.count % 3 == 0
					var b := m.shoot(a.pos + d * 0.5, d * (60.0 if rocket else 95.0), m.flat(45.0 if rocket else 13.0), "wingman", a.color, "rocket" if rocket else "bolt", 3.0, 1)
					if b and rocket: b.blast = 4.0
					FX.muzzle(a.pos + d * 0.4, a.color, d)
		a.pos += a.vel * delta
	if gone: list = list.filter(func(a): return a.life > 0.0)
func draw(_delta: float) -> void:
	you.end(); you.begin(); planets.end(); planets.begin()
	for k in _crowds: _crowds[k].begin()
	var f := Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second - 1.0 / Engine.physics_ticks_per_second
	var eye := m.p.aim_from()
	for a in list:
		var c: UpCrowd = _crowds[a.kind]; var d: Vector3 = a.vel if a.target == null or a.kind == "pet" else a.target.center() - a.pos if is_instance_valid(a.target) else a.vel
		var z := minf(1.0, a.life * 2.0) * (1.0 if a.kind != "ghost" else 1.15 + 0.1 * sin(m.now * 6.0 + a.seed_))
		z *= clampf((a.pos.distance_to(eye) - 1.4) / 3.0, 0.0, 1.0) if a.kind != "drone" else 0.6      # never in the player's face
		c.put(a.pos + a.vel * f, UpCrowd.look(d).scaled(Vector3.ONE * z), a.color)
	for k in _crowds: _crowds[k].end()
