extends Node
## All damage goes through here.
const WORLD := 1
const PLAYER := 2
const ENEMY := 4

## Finds the thing that can be hurt behind a collider: the collider itself or its "hurt" meta (boss parts, weak spots)
func victim(c: Object):
	if c == null: return null
	if c.has_meta("hurt"): return c.get_meta("hurt")
	return c if c.has_method("take_hit") else null

func damage(target, hit: Hit, collider: Object = null) -> float:
	if not is_instance_valid(target) or target.get("dead") == true: return 0.0
	if collider and collider.has_meta("weak"): hit.weak = true; hit.damage *= float(collider.get_meta("weak"))
	var p = Game.player
	if is_instance_valid(p) and hit.source != "enemy" and hit.source != "world":
		if hit.depth == 0 or hit.source.begins_with("upgrade"): hit.damage *= p.stats.v("damage")
		if target.get("is_boss") == true: hit.damage *= p.stats.v("boss_damage")
		if hit.element != "": hit.damage *= p.stats.v("element_damage")
		Events.before_hit.emit(target, hit)
		if hit.can_crit and not hit.crit: hit.crit = randf() < p.stats.v("crit_chance")
		if hit.crit: hit.damage *= p.stats.v("crit_mult")
	var done: float = target.take_hit(hit)
	if Game.run and hit.source != "enemy": Game.run.damage += done
	Events.hit_landed.emit(target, hit)
	if target.get("dead") == true and not hit.killed:
		hit.killed = true
	return done

## Everything in a sphere. falloff: 0 none, 1 linear to zero. Returns how many were hit
func blast(pos: Vector3, radius: float, hit: Hit, falloff := 0.5, skip = null) -> int:
	var n := 0
	for e in Game.enemies.duplicate():
		if e == skip or not is_instance_valid(e) or e.dead: continue
		var c: Vector3 = e.center(); var d := maxf(0.0, c.distance_to(pos) - e.radius)
		if d > radius: continue
		var h := Hit.make(hit.damage * (1.0 - falloff * d / radius), hit.source, c, (c - pos).normalized())
		h.knock = hit.knock; h.element = hit.element; h.depth = hit.depth; h.proc = hit.proc; h.can_crit = hit.can_crit
		damage(e, h); n += 1
	n += Swarm.blast(pos, radius, hit)
	return n

## A bullet line. Returns {point, normal, target (or null), collider, mite (index or -1)}; point is the far end when nothing is hit
func ray(from: Vector3, to: Vector3, exclude: Array[RID] = [], width := 0.0) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, WORLD | ENEMY, exclude)
	q.collide_with_areas = true
	var r := get_viewport().world_3d.direct_space_state.intersect_ray(q)
	var out := {"point": to, "normal": Vector3.ZERO, "target": null, "collider": null, "mite": -1}
	if r: out.point = r.position; out.normal = r.normal; out.collider = r.collider; out.target = victim(r.collider)
	var m: int = Swarm.ray(from, out.point, width)
	if m >= 0: out.mite = m; out.point = Swarm.position_of(m); out.target = null; out.collider = null; out.normal = (from - out.point).normalized()
	return out

## One hitscan shot with piercing. hit.damage is used for each target. Returns the end point
func shoot(from: Vector3, dir: Vector3, hit: Hit, length := 250.0, pierce := 0, width := 0.15) -> Vector3:
	var start := from; var end := from + dir * length; var skip: Array[RID] = []
	for i in pierce + 1:
		var r := ray(start, end, skip, width)
		if r.target == null and r.mite < 0:
			if r.collider: FX.impact(r.point, r.normal)
			return r.point
		var h := Hit.make(hit.damage, hit.source, r.point, dir)
		h.element = hit.element; h.knock = hit.knock; h.proc = hit.proc; h.depth = hit.depth; h.crit = hit.crit; h.can_crit = hit.can_crit
		if r.mite >= 0: Swarm.hurt(r.mite, h)
		else: damage(r.target, h, r.collider); skip.append(r.collider.get_rid())
		FX.hit_spark(r.point, r.normal, h)
		start = r.point + dir * 0.05
		if i == pierce: return r.point
	return end

func nearest_enemy(pos: Vector3, max_dist := 60.0, skip := [], need_sight := false):
	var best = null; var bd := max_dist * max_dist
	for e in Game.enemies:
		if not is_instance_valid(e) or e.dead or e in skip: continue
		var d: float = e.center().distance_squared_to(pos)
		if d < bd and (not need_sight or sees(pos, e.center())): bd = d; best = e
	return best
func sees(a: Vector3, b: Vector3) -> bool:
	return get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, WORLD)).is_empty()
func ground(pos: Vector3, length := 200.0) -> Dictionary:       ## first floor below pos, along gravity
	return get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pos, pos - Game.up * length, WORLD))
