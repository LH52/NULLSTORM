class_name WorldBuilder
## Collects the pieces of an arena: what you stand on, run along and hide behind. finish() turns them into a few bodies and MultiMeshes.
## It also knows the geometry without physics: spawn points, free space, and which platform can be reached from which.
enum { FLOOR, WALL, SOLID, UNDER, TRIM, ENERGY }
const CLIMB := 4.4            ## a jump and a double jump get up this high
const SHAPES := {"box": 0, "hex": 6, "oct": 8, "round": 20, "tri": 3}
class Deck:
	var id := 0
	var c := Vector3.ZERO     ## middle of the top
	var b := Basis()          ## only turned around Y
	var hx := 1.0             ## half size, or circumradius
	var hz := 1.0
	var h := 1.0
	var sides := 0            ## 0 box
	var inr := 1.0            ## inradius
	var area := 1.0
	var drop := false         ## the collapse event may take it
	var busy := false         ## carries a wall or a pad, so it stays
	var inst: Array = []      ## [mesh, index] of its pictures
	var body: StaticBody3D
	var state := 0            ## 0 solid, 1 warns, 2 gone
	var mover = null
	var tag := ""
	func local(p: Vector3) -> Vector3: return b.inverse() * (p - c)
	func dist(p: Vector3) -> float:            ## horizontal distance from the rim, negative inside
		var q := local(p)
		if sides == 0: return maxf(absf(q.x) - hx, absf(q.z) - hz)
		if sides > 8: return Vector2(q.x, q.z).length() - inr
		var l := Vector2(q.x, q.z).length(); var a := fposmod(atan2(q.z, q.x), TAU / sides) - PI / sides
		return l * cos(a) - inr
	func closest(p: Vector3) -> Vector3:       ## nearest point of the top
		var q := local(p); q.y = 0
		if sides == 0: q.x = clampf(q.x, -hx, hx); q.z = clampf(q.z, -hz, hz)
		else:
			var d := dist(p); var l := Vector2(q.x, q.z).length()
			if d > 0.0 and l > 0.01: q *= maxf(0.0, l - d * (1.0 if sides > 8 else 1.05)) / l
		return c + b * q
class Solid:                  ## for the free-space test: a turned box (prisms count as boxes)
	var x := Transform3D()
	var inv := Transform3D()
	var h := Vector3.ONE
	var r := 1.0
	var round_ := false
var arena
var root: Node3D
var rng: RandomNumberGenerator
var sector := 0
var decks: Array[Deck] = []
var solids: Array[Solid] = []
var links: Array = []         ## [a, b] deck ids joined by a ramp
var pads: Array = []          ## [pos, target, deck]
var rings: Array = []         ## [pos, dir, speed]
var grapples: Array[Vector3] = []
var lamps: Array = []         ## [pos, color, range, energy]
var movers: Array = []
var inst := {}                ## mesh id -> PackedFloat32Array
var count := {}
var mms := {}                 ## mesh id -> MultiMesh
var mat: ShaderMaterial
var main: StaticBody3D
var start := Vector3(0, 0, 40)
var top := 10.0
var bottom := 0.0
var extent := 60.0
var under_look := "auto"      ## "auto" per sector, "none"
var _convex := {}

func _init(a, r: RandomNumberGenerator, s: int) -> void:
	arena = a; root = a; rng = r; sector = s; main = StaticBody3D.new(); main.collision_layer = 1; main.collision_mask = 0; main.name = "Solid"
func rf(a: float, b: float) -> float: return rng.randf_range(a, b)
func ri(a: int, b: int) -> int: return rng.randi_range(a, b)
func chance(p: float) -> bool: return rng.randf() < p
static func yaw_basis(y: float) -> Basis: return Basis(Vector3.UP, y)

# ---- raw pieces
func look(mesh: String, x: Transform3D, size: Vector3, kind: int, edge := 1.0, tint := Color(0, 0, 0, 0), warn := 0.0) -> Array:
	var b := Basis(x.basis.x * size.x, x.basis.y * size.y, x.basis.z * size.z); var o := x.origin; var n: int = count.get(mesh, 0); count[mesh] = n + 1
	if not inst.has(mesh): inst[mesh] = PackedFloat32Array()
	inst[mesh].append_array(PackedFloat32Array([b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z, tint.r, tint.g, tint.b, tint.a, kind, rng.randf(), edge, warn]))
	return [mesh, n]
func shape(mesh: String, size: Vector3) -> Shape3D:
	if mesh == "box": var s := BoxShape3D.new(); s.size = size; return s
	var key := "%s%.2v" % [mesh, size]
	if _convex.has(key): return _convex[key]
	var pts := PackedVector3Array(); var n: int = SHAPES.get(mesh, 6); var low := 1.0
	match mesh:
		"hexcone": low = 0.42
		"roundcone": n = 12; low = 0.3
		"crag": n = 10; low = 0.35
		"round": n = 16
	for i in n:
		var a := TAU * i / n; var p := Vector3(cos(a), 0, sin(a)) * 0.5 / (cos(PI / n) if n > 8 else 1.0); pts.append((p + Vector3(0, 0.5, 0)) * size); pts.append((Vector3(p.x * low, -0.5, p.z * low)) * size)
	var c := ConvexPolygonShape3D.new(); c.points = pts; _convex[key] = c; return c
func collide(body: CollisionObject3D, mesh: String, x: Transform3D, size: Vector3) -> void:
	var o := body.create_shape_owner(body); body.shape_owner_set_transform(o, x); body.shape_owner_add_shape(o, shape(mesh, size))
func remember(x: Transform3D, size: Vector3, round_ := false) -> void:
	var s := Solid.new(); s.x = x; s.inv = x.affine_inverse(); s.h = size * 0.5; s.r = s.h.length(); s.round_ = round_; solids.append(s)
	top = maxf(top, x.origin.y + absf(x.basis.x.y) * s.h.x + absf(x.basis.y.y) * s.h.y + absf(x.basis.z.y) * s.h.z)
## Something solid that is not a floor: pillars, covers, walls, arches
func solid(mesh: String, x: Transform3D, size: Vector3, kind := SOLID, edge := 1.0, tint := Color(0, 0, 0, 0)) -> void:
	look(mesh, x, size, kind, edge, tint); collide(main, mesh, x, size); remember(x, size, mesh != "box")
	for d in decks:
		if not d.busy and absf(x.origin.y - size.y * 0.5 - d.c.y) < 3.0 and d.dist(x.origin) < maxf(size.x, size.z) * 0.5: d.busy = true

# ---- floors
func deck(c: Vector3, sx: float, sz: float, yaw := 0.0, h := 1.4, opts := {}) -> Deck: return _deck("box", c, sx, sz, yaw, h, opts)
func disc(mesh: String, c: Vector3, r: float, yaw := 0.0, h := 1.4, opts := {}) -> Deck: return _deck(mesh, c, r, r, yaw, h, opts)
func _deck(mesh: String, c: Vector3, sx: float, sz: float, yaw: float, h: float, opts: Dictionary) -> Deck:
	var d := Deck.new(); d.id = decks.size(); d.c = c; d.b = yaw_basis(yaw); d.h = h; d.sides = SHAPES[mesh]; d.drop = opts.get("drop", false); d.tag = opts.get("tag", "")
	var size := Vector3(sx, h, sz)
	if d.sides == 0: d.hx = sx * 0.5; d.hz = sz * 0.5; d.inr = minf(d.hx, d.hz); d.area = sx * sz
	else: d.hx = sx; d.hz = sx; d.inr = sx * cos(PI / d.sides); d.area = PI * d.inr * d.inr; size = Vector3(sx * 2.0, h, sx * 2.0)
	var x := Transform3D(d.b, c - Vector3(0, h * 0.5, 0)); d.inst.append(look(mesh, x, size, opts.get("kind", FLOOR), opts.get("edge", 1.0), opts.get("tint", Color(0, 0, 0, 0))))
	if d.drop: d.body = StaticBody3D.new(); d.body.collision_layer = 1; d.body.collision_mask = 0; collide(d.body, mesh, x, size)
	else: collide(main, mesh, x, size)
	remember(x, size, d.sides > 0); decks.append(d); bottom = minf(bottom, c.y)
	if opts.get("under", true) and under_look != "none": _under(d, mesh, size)
	return d
## What hangs below a platform gives each sector its silhouette
func _under(d: Deck, mesh: String, size: Vector3) -> void:
	var c := d.c - Vector3(0, d.h, 0); var big := minf(size.x, size.z); var body: StaticBody3D = d.body if d.drop else main
	match sector:
		0:      # roofs of towers which drop into the abyss
			if not d.drop and big >= 9.0 and not _above_other(d):
				var s := Vector3(size.x * 0.9, 2.2, size.z * 0.9); d.inst.append(look(mesh, Transform3D(d.b, c - Vector3(0, 1.1, 0)), s, UNDER, 0.5)); collide(body, mesh, Transform3D(d.b, c - Vector3(0, 1.1, 0)), s)
				s = Vector3(size.x * 0.8, 150, size.z * 0.8); arena.scenery.shaft(mesh, Transform3D(d.b, c - Vector3(0, 77, 0)), s); collide(body, mesh, Transform3D(d.b, c - Vector3(0, 24, 0)), Vector3(s.x, 44, s.z))
			else:
				var s := Vector3(size.x * 0.6, 1.1, size.z * 0.6); d.inst.append(look(mesh, Transform3D(d.b, c - Vector3(0, 0.55, 0)), s, UNDER, 1.2)); d.inst.append(look(mesh, Transform3D(d.b, c - Vector3(0, 1.2, 0)), Vector3(s.x * 0.5, 0.25, s.z * 0.5), TRIM))
		1:
			var t := clampf(big * 0.6, 2.0, 16.0); var x := Transform3D(d.b * yaw_basis(rng.randf() * TAU if d.sides > 0 else 0.0), c - Vector3(0, t * 0.5 - 0.3, 0)); d.inst.append(look("crag", x, Vector3(size.x * 0.98, t, size.z * 0.98), UNDER, 0.0)); collide(body, "crag", x, Vector3(size.x * 0.8, t * 0.7, size.z * 0.8))
			if big > 8.0:
				for i in 3:
					var a := rng.randf() * TAU; var r := big * 0.2; var l := rf(0.3, 0.7) * t; look("gem", Transform3D(Basis(Vector3.RIGHT, rf(-0.3, 0.3)), c + Vector3(cos(a) * r, -t * 0.55 - l * 0.3, sin(a) * r)), Vector3(l * 0.16, l, l * 0.16), TRIM, 1.0, Color(0, 0, 0, rng.randf()))
		2:      # bundles of hexagon columns
			var n := clampi(int(d.area / 22.0), 1, 9)
			for i in n:
				var a := TAU * i / n + rng.randf(); var r := 0.0 if n == 1 else rf(0.25, 0.62) * big * 0.5; var w := clampf(big * rf(0.18, 0.34), 1.0, 7.0); var l := rf(1.5, 5.0) + maxf(0.0, big * 0.35 - r * 0.5) * rf(0.6, 1.6)
				var x := Transform3D(Basis(), c + d.b * Vector3(cos(a) * r, -l * 0.5, sin(a) * r)); d.inst.append(look("hex", x, Vector3(w, l, w), UNDER, 0.8))
			collide(body, mesh, Transform3D(d.b, c - Vector3(0, 1.0, 0)), Vector3(size.x * 0.7, 2, size.z * 0.7))
		3:      # basalt with a burning belly
			var n := clampi(int(d.area / 30.0), 1, 8); var s := Vector3(size.x * 0.82, 1.6, size.z * 0.82); d.inst.append(look(mesh, Transform3D(d.b, c - Vector3(0, 0.8, 0)), s, UNDER, 1.2)); collide(body, mesh, Transform3D(d.b, c - Vector3(0, 0.8, 0)), s)
			for i in n:
				var l := rf(3.0, 9.0) * clampf(big / 14.0, 0.4, 1.8); var w := clampf(big * 0.28, 0.8, 4.5); var p := Vector3(rf(-0.3, 0.3) * size.x, -1.6 - l * 0.5, rf(-0.3, 0.3) * size.z); d.inst.append(look("spike", Transform3D(d.b * Basis(Vector3.RIGHT, rf(-0.12, 0.12)), c + d.b * p), Vector3(w, l, w), UNDER, 1.0))
		4:      # it already falls apart
			var s := Vector3(size.x * 0.7, 0.8, size.z * 0.7); d.inst.append(look(mesh, Transform3D(d.b, c - Vector3(0, 0.4, 0)), s, UNDER, 1.0)); collide(body, mesh, Transform3D(d.b, c - Vector3(0, 0.4, 0)), s)
			for i in clampi(int(d.area / 25.0), 2, 10):
				var w := big * rf(0.05, 0.16); d.inst.append(look("box", Transform3D(Basis(Vector3(rf(-1, 1), 1, rf(-1, 1)).normalized(), rng.randf() * TAU), c + d.b * Vector3(rf(-0.45, 0.45) * size.x, -rf(1.5, 3.0 + big * 0.5), rf(-0.45, 0.45) * size.z)), Vector3(w, w * rf(0.4, 1.6), w), UNDER, 1.0))
## A slope between two floors. a and b are the middles of its ends, on the surface
func _above_other(d: Deck) -> bool:
	for o in decks: if o != d and o.c.y < d.c.y - 1.0 and o.dist(d.c) < d.inr * 0.9: return true
	return false
func ramp(a: Vector3, b: Vector3, width: float, kind := FLOOR, tint := Color(0, 0, 0, 0)) -> void:
	var d := b - a; var l := d.length(); var z := d / l; var x := Vector3.UP.cross(z).normalized(); var y := z.cross(x); var t := 0.7
	# a little longer than needed, so that the ends sink into the floors
	var bs := Basis(x, y, z); var m := Transform3D(bs, (a + b) * 0.5 - y * (t * 0.5 - 0.02)); var s := Vector3(width, t, l + 0.5)
	look("box", m, s, kind, 1.3, tint); collide(main, "box", m, s); remember(m, s)
	for k: float in [-1.0, 1.0]: look("box", Transform3D(bs, (a + b) * 0.5 + x * k * (width * 0.5 - 0.12) + y * 0.05), Vector3(0.14, 0.1, l), TRIM, 1.0, Color(0, 0, 0, 0.0))
	link(a, b)
func link(a: Vector3, b: Vector3) -> void:
	var da := deck_at(a, 3.0); var db := deck_at(b, 3.0)
	if da and db and da != db: links.append([da.id, db.id])
func deck_at(p: Vector3, reach := 0.5) -> Deck:
	var best: Deck = null; var bd := 99.0
	for d in decks:
		var dy := absf(p.y - d.c.y)
		if dy > 1.6: continue
		var k := maxf(d.dist(p), 0.0) + dy
		if k < reach + 1.0 and k < bd: bd = k; best = d
	return best
## A wall made for running along it
func wall(c: Vector3, length: float, height: float, yaw: float, thick := 0.9) -> void: solid("box", Transform3D(yaw_basis(yaw), c), Vector3(length, height, thick), WALL, 1.0, Color(0, 0, 0, 1))
func pillar(mesh: String, foot: Vector3, r: float, h: float, yaw := 0.0, edge := 1.0) -> void: solid(mesh, Transform3D(yaw_basis(yaw), foot + Vector3(0, h * 0.5, 0)), Vector3(r * 2, h, r * 2), SOLID, edge)
func cover(p: Vector3, w: float, h: float, t: float, yaw: float) -> void: solid("box", Transform3D(yaw_basis(yaw), p + Vector3(0, h * 0.5, 0)), Vector3(w, h, t), SOLID)
func trim(mesh: String, x: Transform3D, size: Vector3, hue := 0.0, tint := Color(0, 0, 0, 0)) -> void: look(mesh, x, size, TRIM, 1.0, tint if tint.r + tint.g + tint.b > 0.0 else Color(0, 0, 0, hue))
func grapple(p: Vector3) -> void: grapples.append(p)
func ring(p: Vector3, dir: Vector3, speed := 42.0) -> void: rings.append([p, dir.normalized(), speed])
func lamp(p: Vector3, col: Color, reach := 30.0, energy := 3.0) -> void: lamps.append([p, col, reach, energy])
## A floor that glides to and fro. Real moving physics body
func mover(c: Vector3, sx: float, sz: float, way: Vector3, period: float, phase := 0.0) -> void:
	for k: float in [-1.0, 0.0, 1.0]: for d in decks: if d.dist(c + way * k) < maxf(sx, sz) * 0.72 + 0.8: return      # would push into a floor
	movers.append({"c": c, "size": Vector3(sx, 1.0, sz), "way": way, "period": period, "phase": phase})
func pad(from: Vector3, to: Vector3) -> void:
	var d := deck_at(from); if d: d.busy = true
	pads.append([from, to, d, 4.0]); var e := deck_at(to)
	if d and e: links.append([d.id, e.id, true])
static func ballistic(a: Vector3, b: Vector3, extra := 4.0) -> Vector3:       ## launch speed that lands on b (the player falls 1.15 times as fast as he rises). extra: how far above the higher end it flies
	var g := Game.GRAVITY; var apex := maxf(a.y, b.y) + extra; var vy := sqrt(2.0 * g * (apex - a.y)); var t := vy / g + sqrt(2.0 * maxf(0.1, apex - b.y) / (g * 1.15)); var d := b - a; return Vector3(d.x / t, vy, d.z / t)

# ---- knowledge about space
func blocked(p: Vector3, r: float) -> bool:           ## is a ball here inside something solid?
	for s in solids:
		var q := s.x.origin - p
		if q.length_squared() > (s.r + r) * (s.r + r): continue
		var l := (s.inv * p).abs()
		if l.y > s.h.y + r: continue
		if s.round_:
			if Vector2(l.x, l.z).length() < s.h.x + r: return true
		elif l.x < s.h.x + r and l.z < s.h.z + r: return true
	return false
func free_at(p: Vector3, r := 0.9, tall := 2.6) -> bool:      ## room to stand here (p is on the floor)
	var y := r + 0.12
	while y < tall:
		if blocked(p + Vector3(0, y, 0), r): return false
		y += r * 1.4
	return true
func random_on(d: Deck, rnd: RandomNumberGenerator, margin := 1.6) -> Vector3:
	if d.sides == 0:
		var mx := maxf(0.0, d.hx - margin); var mz := maxf(0.0, d.hz - margin); return d.c + d.b * Vector3(rnd.randf_range(-mx, mx), 0, rnd.randf_range(-mz, mz))
	var a := rnd.randf() * TAU; var r := sqrt(rnd.randf()) * maxf(0.0, d.inr - margin); return d.c + Vector3(cos(a) * r, 0, sin(a) * r)

# ---- can everything be reached, and can you get back?
static func _gap(a: Deck, b: Deck) -> Array:          ## [horizontal distance, point on a, point on b]
	var p := b.c; var q := p
	for i in 4: q = a.closest(p); p = b.closest(q)
	return [Vector2(p.x - q.x, p.z - q.z).length(), q, p]
func _graph() -> Array:
	var n := decks.size(); var out: Array = []; out.resize(n)
	for i in n: out[i] = {}
	for i in n:
		for k in range(i + 1, n):
			var a := decks[i]; var b := decks[k]; var flat := Vector2(a.c.x - b.c.x, a.c.z - b.c.z).length() - maxf(a.hx, a.hz) * 1.42 - maxf(b.hx, b.hz) * 1.42
			if flat > 16.0: continue
			var g: float = _gap(a, b)[0]; var dy := b.c.y - a.c.y
			if _jump(g, dy): out[i][k] = true
			if _jump(g, -dy): out[k][i] = true
	for l in links:
		out[l[0]][l[1]] = true
		if l.size() < 3: out[l[1]][l[0]] = true
	return out
static func _jump(gap: float, dy: float) -> bool:
	if dy > CLIMB: return false
	if dy > 1.5: return gap < 6.0
	return gap < 9.0 + minf(5.0, maxf(0.0, -dy) * 0.4)
func _flood(g: Array, from: int, back: bool) -> Dictionary:
	var seen := {from: true}; var todo := [from]
	while todo:
		var i: int = todo.pop_back()
		if back:
			for k in g.size():
				if not seen.has(k) and g[k].has(i): seen[k] = true; todo.append(k)
		else:
			for k in g[i]:
				if not seen.has(k): seen[k] = true; todo.append(k)
	return seen
## Adds jump pads until every platform can be reached from the start and the other way round. Returns how many could not be fixed
func connect_all() -> int:
	fix_pads(); var s := deck_at(start, 4.0); var g := _graph(); var bad := 0
	if s == null: return 99
	for round_ in 24:
		var can := _flood(g, s.id, false); var home := _flood(g, s.id, true); bad = 0; var fixed := false
		for d in decks:
			for dir in 2:
				if (can if dir == 0 else home).has(d.id): continue
				bad += 1
				if fixed: continue
				var from: Dictionary = can if dir == 0 else home; var near := decks.filter(func(o): return from.has(o.id) and o != d); near.sort_custom(func(x, y): return x.c.distance_squared_to(d.c) < y.c.distance_squared_to(d.c))
				for o in near.slice(0, 7):
					var a: Deck = o if dir == 0 else d; var b: Deck = d if dir == 0 else o
					if auto_pad(a, b): g[a.id][b.id] = true; fixed = true; break
		if bad == 0 or not fixed: break
	return bad
func auto_pad(a: Deck, b: Deck) -> bool:
	if a.inr < 1.8: return false
	var gp := _gap(a, b); var p0: Vector3 = gp[1]; var to := b.c.lerp(gp[2], 0.35 if b.inr > 5.0 else 0.0)
	for i in 14:
		var t := 0.25 + 0.05 * (i % 7); var p := p0.lerp(a.c, clampf(t, 0.0, 1.0)) + (Vector3(rf(-3, 3), 0, rf(-3, 3)) if i > 1 else Vector3.ZERO); p.y = a.c.y
		if a.dist(p) > -1.7 or not free_at(p, 1.3, 3.0): continue
		var e := _path(p, to)
		if e > 0.0: pad(p, to); pads[-1][3] = e; return true
	return false
## How high above its target a launch must fly to hit nothing on its way. 0: impossible
func _path(p: Vector3, to: Vector3) -> float:
	for extra: float in [4.0, 2.5, 6.5, 9.0]:
		var v := ballistic(p, to, extra); var ok := true; var q := p + Vector3(0, 1.2, 0); var tt := 0.1
		while tt < 4.0:
			var up := v.y / Game.GRAVITY; var fall := maxf(0.0, tt - up); var w := q + Vector3(v.x * tt, v.y * minf(tt, up) - 0.5 * Game.GRAVITY * minf(tt, up) ** 2 - 0.575 * Game.GRAVITY * fall * fall, v.z * tt)
			if v.y - Game.GRAVITY * tt < 0.0 and w.y < to.y + 1.8: break
			if blocked(w, 0.75): ok = false; break
			tt += 0.07
		if ok: return extra
	return 0.0
## Pads which the layout placed by hand: move the ones that are blocked or would throw you against something
func fix_pads() -> void:
	for p in pads.duplicate():
		var d: Deck = p[2]; var ok := false
		if d:
			for i in 40:
				var q: Vector3 = p[0] if i == 0 else random_on(d, rng, 1.9)
				if i > 0 and i < 26 and q.distance_to(p[0]) > 6.0 + i * 0.6: continue
				q.y = d.c.y
				if d.dist(q) > -1.5 or not free_at(q, 1.35, 3.0) or q.distance_to(start) < 4.0 or pads.any(func(o): return o != p and o[0].distance_to(q) < 4.0): continue
				var e := _path(q, p[1])
				if e > 0.0: p[0] = q; p[3] = e; ok = true; break
		if ok: continue
		pads.erase(p); var t := deck_at(p[1])
		if d and t: links.erase([d.id, t.id, true])

# ---- making it real
func finish() -> void:
	for m in inst:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = WorldMeshes.get_mesh(m); mm.instance_count = count[m]; mm.buffer = inst[m]; mms[m] = mm
		var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = mat; i.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; i.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400)); root.add_child(i)
	root.add_child(main)
	for d in decks: if d.body: root.add_child(d.body)
## Moves the pictures of one deck (collapse event)
func shift(d: Deck, off: Vector3, turn: Basis, warn: float) -> void:
	for p in d.inst:
		var mm: MultiMesh = mms[p[0]]; var b: PackedFloat32Array = inst[p[0]]; var k: int = p[1] * 20
		var x := Transform3D(Basis(Vector3(b[k], b[k + 4], b[k + 8]), Vector3(b[k + 1], b[k + 5], b[k + 9]), Vector3(b[k + 2], b[k + 6], b[k + 10])), Vector3(b[k + 3], b[k + 7], b[k + 11]))
		mm.set_instance_transform(p[1], Transform3D(turn * x.basis, d.c + turn * (x.origin - d.c) + off)); mm.set_instance_custom_data(p[1], Color(b[k + 16], b[k + 17], b[k + 18], warn))
