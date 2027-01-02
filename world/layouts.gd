class_name WorldLayouts
## The arenas. Every function builds one kind of place, with sizes, counts and heights from the random generator.
## Rules: one big connected floor for the fight, something high, something to run along, something to fly through, holes into the void.
const LIST := {
	0: ["crossroads", "canyon", "stacks", "rings", "gemini"],
	1: ["asteroids", "crater", "spiral", "galaxy", "rings"],
	2: ["hexfield", "cells", "bowl", "pipe", "stacks"],
	3: ["ribcage", "temple", "lotus", "bowl", "crater"],
	4: ["monoliths", "galaxy", "lotus", "spiral", "temple"],
}
const OPEN := ["crossroads", "rings", "crater", "bowl", "temple", "hexfield", "monoliths", "galaxy", "pipe"]      ## room enough for a horde
static var _last := ""
static func pick(sector: int, kind: String, rng: RandomNumberGenerator) -> String:
	var l: Array = LIST[sector % 5].duplicate()
	if kind == "horde": l = l.filter(func(x): return x in OPEN)
	if l.size() > 1: l.erase(_last)
	_last = l[rng.randi() % l.size()]; return _last
static func make(name: String, b: WorldBuilder) -> void:
	_build(name, b)
	if not name in ["shop", "boss", "training"]: towers(b)
## Tall pillars on the big floors of every arena: there is always something to grapple
static func towers(b: WorldBuilder) -> void:
	var mesh: String = ["box", "hex", "hex", "oct", "box"][b.sector]; var big := b.decks.filter(func(d): return d.inr > 5.0); big.sort_custom(func(x, y): return x.area > y.area); var all: Array[Vector3] = []
	for round_ in 3:
		for d in big:
			if all.size() >= 9: return
			if d.area < 260.0 * round_ + 90.0: continue
			for t in 14:
				var p := b.random_on(d, b.rng, 2.6); var h := b.rf(10.0, 15.0)
				if p.distance_to(b.start) < 10.0 or all.any(func(o): return o.distance_to(p) < 15.0) or not b.free_at(p, 2.5, h + 2.0): continue
				if b.pads.any(func(x): return x[0].distance_to(p) < 6.0 or x[1].distance_to(p) < 5.0) or b.rings.any(func(x): return Vector2(x[0].x - p.x, x[0].z - p.z).length() < 5.0): continue
				b.pillar(mesh, p, 1.15, h, snappedf(b.rng.randf() * TAU, PI / 4)); d.busy = true; all.append(p)
				if all.size() % 2 == 1: b.grapple(p + Vector3(0, h + 3.5, 0))
				break
static func _build(name: String, b: WorldBuilder) -> void:
	match name:
		"crossroads": crossroads(b)
		"canyon": canyon(b)
		"stacks": stacks(b)
		"rings": rings(b)
		"gemini": gemini(b)
		"asteroids": asteroids(b)
		"crater": crater(b)
		"spiral": spiral(b)
		"galaxy": galaxy(b)
		"hexfield": hexfield(b)
		"cells": cells(b)
		"bowl": bowl(b)
		"pipe": pipe(b)
		"ribcage": ribcage(b)
		"temple": temple(b)
		"lotus": lotus(b)
		"monoliths": monoliths(b)
		"shop": shop(b)
		"boss": boss(b)
		"training": training(b)
		_: crossroads(b)

# ---- helpers
static func at(a: float, r: float, y := 0.0) -> Vector3: return Vector3(sin(a) * r, y, cos(a) * r)      ## angle 0 is the player's side (+Z)
static func hi(y: float) -> Dictionary: return {"tint": Color(0, 0, 0, clampf(y / 11.0, 0.0, 1.0))}
static func plate(b: WorldBuilder) -> String: return ["oct", "round", "hex", "oct", "round"][b.sector]
## A ramp from the lower floor to the rim of the higher one. slope: metres forward per metre up
static func ramp_to(b: WorldBuilder, lo: WorldBuilder.Deck, up: WorldBuilder.Deck, w: float, kind := WorldBuilder.FLOOR, slope := 2.0, toward = null) -> void:
	var g := WorldBuilder._gap(lo, up); var head: Vector3 = g[2]
	if toward != null: head = up.closest(toward)
	var dir := (lo.c - head) * Vector3(1, 0, 1)
	if toward != null: dir = (toward - up.c) * Vector3(1, 0, 1)
	dir = dir.normalized(); var need := (up.c.y - lo.c.y) * slope; var foot := head + dir * maxf(need, g[0] + 1.0); foot.y = lo.c.y
	if lo.dist(foot) > -0.3: foot = lo.closest(foot) ; foot += (lo.c - foot).normalized() * 0.5; foot.y = lo.c.y
	head -= dir * 0.4; b.ramp(foot, head, w, kind)
	b.links.append([lo.id, up.id])
## Cover in the style of the sector
static func prop(b: WorldBuilder, p: Vector3, big := 1.0) -> void:
	var y := b.rf(0, TAU)
	match b.sector:
		0:
			if b.chance(0.5): b.cover(p, b.rf(2.5, 5) * big, b.rf(1.5, 2.6) * big, b.rf(1.2, 2.2), snappedf(y, PI / 4))
			else: b.pillar("box", p, b.rf(0.9, 1.5) * big, b.rf(4, 11) * big, snappedf(y, PI / 4))
		1:
			var s := Vector3(b.rf(2.5, 4.5), b.rf(2.4, 5.5), b.rf(2.5, 4.5)) * big; var x := Transform3D(Basis(Vector3.UP, y), p + Vector3(0, s.y * 0.38, 0)); b.look("rock", x, s * 1.15, WorldBuilder.SOLID, 0.0); b.collide(b.main, "oct", x, s * Vector3(0.95, 1, 0.95)); b.remember(x, s, true); _busy(b, p)
		2:
			var n := b.ri(1, 4)
			for i in n: b.pillar("hex", p + at(y + i * 2.1, 0.0 if n == 1 else 1.45 * big), 0.95 * big, b.rf(1.4, 6.5) * big)
		3:
			if b.chance(0.5): b.pillar("hex", p, b.rf(1.0, 1.8) * big, b.rf(3, 10) * big, y)
			else:
				var l := b.rf(5, 10) * big; b.solid("box", Transform3D(Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, b.rf(-0.35, 0.35)), p + Vector3(0, l * 0.36, 0)), Vector3(b.rf(1.6, 3.0), l, b.rf(0.9, 1.5)))
		_: b.cover(p, b.rf(1.6, 3.2) * big, b.rf(3.5, 11) * big, b.rf(0.6, 1.1), y)
static func _busy(b: WorldBuilder, p: Vector3) -> void:
	var d := b.deck_at(p); if d: d.busy = true
static func props(b: WorldBuilder, d: WorldBuilder.Deck, n: int, big := 1.0, keep := 4.0) -> void:
	for i in n:
		for t in 6:
			var p := b.random_on(d, b.rng, 3.2)
			if p.distance_to(d.c) < keep or p.distance_to(b.start) < 9.0 or not b.free_at(p, 2.9 * big, 3.0) or b.pads.any(func(x): return x[0].distance_to(p) < 5.0): continue
			prop(b, p, big); break
static func perch(b: WorldBuilder, p: Vector3, r := 4.0) -> WorldBuilder.Deck:       # a small high place with a grapple point above
	var d := b.disc(plate(b), p, r, 0.0, 0.9, hi(p.y)); b.grapple(p + Vector3(0, 7.5, 0)); return d

# ---- sector 0 and friends
static func crossroads(b: WorldBuilder) -> void:          # a plaza, arms over the void, neon walls between the outer roofs
	var n := b.ri(4, 6); var R := b.rf(43, 48); var mid := b.disc(plate(b), Vector3.ZERO, b.rf(20, 23), PI / 8 if b.sector == 0 else 0.0, 1.6); var outer := []; var turn := 0.0
	for i in n:
		var a := turn + TAU * i / n; var y: float = 0.0 if i == 0 else [0.0, 3.5, 0.0, 5.0][i % 4]
		var d := b.disc(plate(b), at(a, R, y), b.rf(10.5, 13.0), a, 1.6, hi(y)); outer.append(d); ramp_to(b, mid, d, b.rf(6.5, 8.0), WorldBuilder.FLOOR, 2.4)
		if i > 0: props(b, d, b.ri(1, 2))
	b.start = at(0, R - 2)
	for i in n:
		var a := turn + TAU * (i + 0.5) / n; var l := 2.0 * R * sin(PI / n) - 15.0; var y: float = (outer[i].c.y + outer[(i + 1) % n].c.y) * 0.5
		b.wall(at(a, R * cos(PI / n) + b.rf(-2, 3), y + 4.0), l, 7.0, a)
		if i % 2 == 0: b.ring(at(a, R * 0.72, y + 8), at(a + PI / 2, 1), 44.0)
	var k := b.ri(2, 3)
	for i in k:
		var a := turn + TAU * (i + 0.5) / k + 0.3; var p := perch(b, at(a, b.rf(13, 17), b.rf(9.5, 12)), 4.6); b.pad(at(a, 6.0), p.c)
	props(b, mid, 4, 1.0, 9.0)
static func canyon(b: WorldBuilder) -> void:             # two rows of roofs, a gorge with walls to run along, bridges at different heights
	var w := b.rf(7.5, 9.0); var rows := [[], []]
	for s in 2:
		var side := -1.0 if s == 0 else 1.0; var z := 56.0; var i := 0
		while z > -50.0:
			var l := b.rf(19, 27); var y: float = 0.0 if i % 2 == 0 else [0.0, 3.0][b.ri(0, 1)]; var d := b.deck(Vector3(side * (w + 9.5), y, z - l * 0.5), 19, l, 0.0, 1.6, hi(y)); rows[s].append(d)
			if i > 0: b.link(rows[s][i - 1].c, d.c); _step(b, rows[s][i - 1], d)
			if b.chance(0.75) and i > 0:
				var u := b.deck(Vector3(side * (w + 14.0), y + 8.0, z - l * 0.5), 8.5, l * 0.8, 0.0, 1.0, hi(9)); u.busy = true; b.pad(Vector3(side * (w + 4.5), y, z - l * 0.5 + 4), u.c); b.pillar("box", Vector3(side * (w + 17.0), y, z - l * 0.5), 0.9, 7.0)
			props(b, d, 1 if i == 0 else 2, 0.9, 0.0); z -= l + b.rf(3.0, 5.5); i += 1
	for i in 4:
		var z := 30.0 - i * 24.0 + b.rf(-3, 3)
		if i % 2 == 0: b.deck(Vector3(0, 0.03, z), w * 2 + 2.0, 6.5, 0.0, 1.2)
		else:
			b.wall(Vector3(0, 4.5, z), 19, 8, PI / 2); b.ring(Vector3(-w * 0.55, 5, z + 12), Vector3(0, 0.05, -1), 46); b.ring(Vector3(w * 0.55, 5, z - 12), Vector3(0, 0.05, 1), 46)
	var hub := perch(b, Vector3(0, 13, -6), 6.0); b.pad(Vector3(0, 0.03, 30 + b.rf(-1, 1)), hub.c)
	b.start = Vector3((w + 9.5) * -1.0, 0, 48); b.extent = 62.0
## Joins neighbours in a row: a ramp if the height differs
static func _step(b: WorldBuilder, a: WorldBuilder.Deck, d: WorldBuilder.Deck) -> void:
	if absf(a.c.y - d.c.y) > 0.5: ramp_to(b, a if a.c.y < d.c.y else d, d if a.c.y < d.c.y else a, 6.0, WorldBuilder.ENERGY, 2.2)
	elif b.chance(0.6): var g := WorldBuilder._gap(a, d); b.ramp(g[1] - (g[2] - g[1]).normalized() * 0.6, g[2] + (g[2] - g[1]).normalized() * 0.6, 5.0, WorldBuilder.ENERGY)
static func stacks(b: WorldBuilder) -> void:             # roofs at many heights around a low plaza
	var m := "box" if b.sector == 0 else "hex"; var mid: WorldBuilder.Deck = b.deck(Vector3.ZERO, 36, 36, 0, 1.6) if m == "box" else b.disc("hex", Vector3.ZERO, 21, 0, 1.6); var prev: WorldBuilder.Deck = null; var first: WorldBuilder.Deck = null; var n := b.ri(7, 8)
	for i in n:
		var a := TAU * i / n; var y: float = [0.0, 3.5, 7.0, 3.5, 0.0, 4.0, 8.0, 4.0][i]; var r := b.rf(36, 39); var s := b.rf(18, 21)
		var d: WorldBuilder.Deck = b.deck(at(a, r, y), s, s, a, 1.6, hi(y)) if m == "box" else b.disc("hex", at(a, r, y), s * 0.56, a, 1.6, hi(y))
		if y < 5.0: ramp_to(b, mid, d, 6.0)
		if prev: _step(b, prev, d)
		else: first = d
		prev = d
		if i > 0: props(b, d, 2, 0.9, 0.0)
	_step(b, prev, first); b.start = at(0, 40)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0; var y := b.rf(13, 17); var p := perch(b, at(a, b.rf(50, 54), y), b.rf(5, 6.5)); var q := at(a, 20.0); q = mid.closest(q); q += (mid.c - q).normalized() * 3.0; if b.free_at(q, 1.3): b.pad(q, p.c)
		b.wall(at(a, 27.5, 6.0), 15, 7, a + PI / 2)
	b.ring(Vector3(0, 11, 0), Vector3(0, 0.3, -1), 46); props(b, mid, 4, 1.1, 7.0)
static func rings(b: WorldBuilder) -> void:              # rings around a core, broken by gaps
	var mid := b.disc(plate(b), Vector3.ZERO, 13.5, 0, 1.6); var n := b.ri(8, 10); var inner := []; var gaps := b.ri(0, 3)
	for i in n:
		var a := TAU * i / n; var l := 2.0 * 31.0 * tan(PI / n); var d := b.deck(at(a, 26.5, 0.04 * (i % 2)), l, 9.5, a, 1.4, {"drop": true}); inner.append(d)
		if i % 2 == 0: b.ramp(at(a, 12.6), at(a, 22.3), 5.5, WorldBuilder.ENERGY)
	var n2 := b.ri(10, 12); var prev: WorldBuilder.Deck = null; var first: WorldBuilder.Deck = null
	for i in n2:
		if i % 4 == 3 and gaps > 0: gaps -= 1; prev = null; b.wall(at(TAU * i / n2, 48, 7), 2.0 * 46.0 * tan(PI / n2) + 4.0, 7, TAU * i / n2); continue
		var a := TAU * i / n2; var y: float = 0.0 if i % 4 == 0 else 4.0 if i % 4 != 2 else 7.0; var l := 2.0 * 50.0 * tan(PI / n2) - 1.0; var d := b.deck(at(a, 48, y), l, 11.5, a, 1.5, hi(y)); if first == null: first = d
		if prev: _step(b, prev, d)
		if i % 4 == 0: b.ramp(at(a, 30.5), at(a, 43.0), 7.0)
		if i > 0: props(b, d, 1, 0.9, 3.0)
		prev = d
	b.start = at(0, 49); var tw := perch(b, Vector3(0, 12, 0), 5.5); tw.busy = true; b.pad(at(PI * 0.9, 9.5), tw.c)
	for i in 4: b.pillar("box" if b.sector == 0 else "round", at(TAU * (i + 0.5) / 4, 8.5), 1.1, b.rf(7, 9), TAU * (i + 0.5) / 4); b.ring(at(TAU * (i + 0.5) / 4, 38, 7), at(TAU * (i + 0.5) / 4 + PI / 2, 1, 0.1), 44)
static func gemini(b: WorldBuilder) -> void:             # two big platforms and three ways between them
	var t := b.rf(-0.25, 0.25); var d1 := b.deck(at(0, 37), 62, 32, 0, 1.8); var d2 := b.deck(at(PI, 37, 3.0), 62, 32, 0, 1.8, hi(3)); var x := b.rf(17, 21)
	b.ramp(Vector3(-x, 0, 22), Vector3(-x, 3, -22), 8); b.ramp(Vector3(x, 0, 22), Vector3(x, 3, -22), 8); b.wall(Vector3(0, 6.0, 0), 34, 8, PI / 2 + t); b.ring(Vector3(-5, 7, 20), Vector3(0, 0.05, -1), 48); b.ring(Vector3(5, 7, -18), Vector3(0, 0.05, 1), 48)
	for s: float in [-1.0, 1.0]:
		var u := b.deck(Vector3(s * 42, 8, s * 8), 13, 44, 0, 1.2, hi(8)); b.pad(Vector3(s * 26, 0, 26) if s > 0 else Vector3(s * 26, 3, -26), u.c + Vector3(0, 0, 10 * s)); b.wall(Vector3(s * 34.5, 6, s * 12), 24, 6, PI / 2); props(b, u, 2, 0.8, 0.0)
		var v := b.deck(Vector3(s * 14, 8 + s * 1.5 , s * 47), 26, 9, 0, 1.0, hi(8)); b.pad(Vector3(s * 4, 0 if s > 0 else 3, s * 34), v.c); b.pillar("box", Vector3(s * 26, 0 if s > 0 else 3, s * 47), 1.2, 7.2 + s * 1.5 - (0.0 if s > 0 else 3.0))
	perch(b, Vector3(0, 15, 0), 6); b.start = Vector3(-10, 0, 46); props(b, d1, 4); props(b, d2, 5)

# ---- sector 1
static func asteroids(b: WorldBuilder) -> void:          # rocks tied together by bridges of light
	var all := [b.disc("round", Vector3.ZERO, b.rf(17, 20), 0, 1.6)]; var n := b.ri(6, 7); var off := 0.0
	for i in n:
		var a := off + TAU * i / n + (b.rf(-0.12, 0.12) if i > 0 else 0.0); var y: float = 0.0 if i == 0 else b.rf(-3.5, 6.0); var r := b.rf(10.5, 14); var d := b.disc("round", at(a, b.rf(40, 47), y), r, 0, 1.6, hi(y)); all.append(d)
		_bridge(b, all[0], d, 6.0); if i > 1 and b.chance(0.7): _bridge(b, all[i], d, 4.5)
		if i > 0: props(b, d, 2, b.rf(0.8, 1.2), 2.0)
	b.start = all[1].c + Vector3(0, 0, 4)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0; var p := b.disc("round", at(a, b.rf(24, 28), b.rf(10, 15)), b.rf(4.5, 6.5), 0, 1.0, hi(12)); b.grapple(p.c + Vector3(0, 8, 0))
		if i % 2 == 0: b.pad(all[0].closest(at(a, 30)) + at(a, -3.5), p.c)
		b.ring(at(a + 0.6, 30, 7), at(a + 0.6 + PI / 2, 1, 0.15), 44)
	b.wall(at(PI, 27, 6), 18, 7, 0.5); b.wall(at(PI * 0.5, 28, 5), 18, 7, PI / 2 - 0.3); props(b, all[0], 4, 1.1, 5.0)
	b.mover(at(0.9, 56, 3), 8, 8, Vector3(0, 6, 0), 9.0); b.mover(at(-0.9, 56, 3), 8, 8, Vector3(0, 6, 0), 9.0, 0.5)
static func _bridge(b: WorldBuilder, p: WorldBuilder.Deck, q: WorldBuilder.Deck, w: float) -> void:
	var g := WorldBuilder._gap(p, q); var d: Vector3 = (g[2] - g[1]); d.y = 0
	if g[0] < 1.2:
		if absf(p.c.y - q.c.y) > 0.6: ramp_to(b, p if p.c.y < q.c.y else q, q if p.c.y < q.c.y else p, w)
		else: b.links.append([p.id, q.id])
		return
	d = d.normalized(); b.ramp(g[1] - d * 0.8, g[2] + d * 0.8, w, WorldBuilder.ENERGY)
static func crater(b: WorldBuilder) -> void:             # a great round floor with a hill, islands all around
	var R := b.rf(36, 39); var mid := b.disc("round" if b.sector != 2 else "hex", Vector3.ZERO, R, 0, 2.2); var h1 := b.disc(plate(b), Vector3(0, 3.2, 0), 13, 0, 3.2, {"under": false, "tint": Color(0, 0, 0, 0.3)}); var h2 := b.disc(plate(b), Vector3(0, 6.6, 0), 6, 0.3, 3.4, {"under": false, "tint": Color(0, 0, 0, 0.8)}); mid.busy = true; h1.busy = true
	for i in 3: ramp_to(b, mid, h1, 6.5, WorldBuilder.FLOOR, 2.2, at(TAU * i / 3 + 0.4, 30)); 
	ramp_to(b, h1, h2, 3.5, WorldBuilder.FLOOR, 1.6, at(PI, 20, 3.2)); var n := b.ri(5, 7)
	for i in n:
		var a := TAU * (i + 0.5) / n; var y := b.rf(3.5, 9.0); var d := b.disc(plate(b), at(a, R + b.rf(15, 18), y), b.rf(7, 9), 0, 1.4, hi(y)); 
		if i % 2 == 0: ramp_to(b, mid, d, 5.0, WorldBuilder.ENERGY, 2.0)
		else: b.pad(at(a, R - 5), d.c)
		if b.chance(0.5): props(b, d, 1, 0.8, 2.5)
	for i in 6: var a := TAU * i / 6 + 0.25; if i > 0: b.wall(at(a, R - 9, 3.2), 13, 6.4, a + b.rf(-0.5, 0.5))
	for i in 3: b.ring(at(TAU * i / 3 + 1, 22, 11), at(TAU * i / 3 + 1 + PI / 2, 1, 0.1), 44); b.grapple(at(TAU * i / 3, 24, 19))
	b.start = at(0, R - 6); props(b, mid, 8, 1.1, 20.0)
static func spiral(b: WorldBuilder) -> void:             # climb around a tower
	var mid := b.disc("round", Vector3.ZERO, 27, 0, 1.8); mid.busy = true; b.pillar("round" if b.sector != 2 else "hex", Vector3.ZERO, 5.0, 21.0); var s := 1.0 if b.chance(0.5) else -1.0; var prev: WorldBuilder.Deck = mid; var n := 7
	for i in n:
		var a := PI + s * i * 0.82; var y := 3.0 + i * 2.7; var d := b.deck(at(a, 15.5, y), 11.5, 9.0, a, 1.0, {"tint": Color(0, 0, 0, clampf(y / 14.0, 0, 1)), "under": false}); d.busy = true
		if i == 0: b.ramp(at(a - s * 0.95, 15.5), at(a - s * 0.32, 15.5, y), 6.5)
		else: b.link(prev.c, d.c)
		prev = d
	var tp := b.disc(plate(b), Vector3(0, 22.0, 0), 9.5, 0, 1.0, {"tint": Color(0, 0, 0, 1), "under": false}); tp.busy = true; b.links.append([prev.id, tp.id]); var m := b.ri(5, 6)
	for i in m:
		var a := TAU * i / m; var y: float = [0.0, 2.5, 5.0][i % 3]; var d := b.disc(plate(b), at(a, 47, y), b.rf(10, 12), a, 1.5, hi(y)); ramp_to(b, mid, d, 6.5, WorldBuilder.ENERGY if i % 2 else WorldBuilder.FLOOR, 2.0)
		if i > 0: props(b, d, 2)
		b.wall(at(a + PI / m, 44, 5.0), 19, 7, a + PI / m); if i % 2 == 0: b.ring(at(a + PI / m, 33, 9), at(a + PI / m - s * PI / 2, 1, 0.25), 46)
	b.pad(at(0.7, 23), at(0.7, 5.0, 22.0)); b.start = at(0, 48); props(b, mid, 4, 0.9, 20.5); b.grapple(at(1.5, 20, 26)); b.grapple(at(-1.5, 20, 26))
static func galaxy(b: WorldBuilder) -> void:             # arms which curl outwards and rise
	var mid := b.disc(plate(b), Vector3.ZERO, 18, 0, 1.8); var n := b.ri(3, 4); var s := 1.0 if b.chance(0.5) else -1.0
	for i in n:
		var prev: WorldBuilder.Deck = mid; var a0 := TAU * i / n
		for k in 4:
			var a := a0 + s * k * 0.36; var r := 27.0 + k * 11.0 - k * k * 0.7; var y: float = k * (1.9 if i % 2 else 0.0) ; var d := b.disc(plate(b), at(a, r, y), 9.0 - k * 0.2, a, 1.4, {"tint": Color(0, 0, 0, clampf(y / 8.0, 0, 1)), "drop": k == 2})
			_bridge(b, prev, d, 7.0); prev = d
			if k > 1: props(b, d, 1, 0.9, 2.5)
			if i == 0 and k == 3: b.start = d.c
		var a2 := a0 + s * 1.1 + PI / n; var hp := perch(b, at(a2, 34, 11.0 + i), 5.5); b.pad(at(a2, 13.5), hp.c); b.wall(at(a0 + PI / n, 42, 6), 20, 8, a0 + PI / n + 0.4 * s); b.ring(at(a0 + PI / n, 25, 6), at(a0 + PI / n + s * PI / 2, 1, 0.15), 46)
	props(b, mid, 5, 1.1, 7.0)
	for i in 2: b.mover(at(TAU * (i + 0.5) / 2, 60, 6), 9, 9, at(TAU * (i + 0.5) / 2 + PI / 2, 9), 11.0, i * 0.5)

# ---- sector 2
static func hexfield(b: WorldBuilder) -> void:           # a floor of living tiles with holes and mesas
	var r := 8.0; var st := Vector2(r * 1.5, r * sqrt(3.0)); var fn := FastNoiseLite.new(); fn.seed = b.ri(0, 99999); fn.frequency = 0.022; var tiles := {}
	for x in range(-5, 6):
		for z in range(-5, 6):
			var p := Vector3(x * st.x, 0, (z + 0.5 * (x & 1)) * st.y)
			if p.length() > 60.0: continue
			var v := fn.get_noise_2d(p.x, p.z); var home := p.length() < 15.0 or (absf(p.x) < 9.0 and p.z > 30.0)
			if v < -0.24 and not home:
				if p.length() < 50.0 and b.chance(0.3): b.grapple(p + Vector3(0, 12, 0))
				continue
			var y := 4.0 if v > 0.20 and not home and p.length() > 20.0 else 0.0
			var d := b.disc("hex", p + Vector3(0, y, 0), r * 0.985, 0, 1.5 + y, {"drop": y == 0.0 and not home, "tint": Color(0, 0, 0, y / 4.0), "edge": 0.75}); tiles[Vector2i(x, z)] = d
			if p.z > 40.0 and absf(p.x) < 7.0: b.start = d.c
	var done := 0
	for k: Vector2i in tiles:
		var d: WorldBuilder.Deck = tiles[k]
		if d.c.y < 1.0: continue
		for o in tiles.values():
			if o.c.y < 1.0 and Vector2(o.c.x - d.c.x, o.c.z - d.c.z).length() < r * 1.9 and b.chance(0.34): ramp_to(b, o, d, 5.5); o.busy = true; done += 1; break
	for i in 3:
		var a := TAU * i / 3 + b.rf(0, 1); var p := perch(b, at(a, b.rf(24, 36), b.rf(11, 14)), 6.0); var q := b.deck_at(at(a + 0.5, 20), 6.0)
		if q and b.free_at(q.c, 1.3): b.pad(q.c, p.c)
		b.wall(at(a + 1, 40, 8.5), 18, 6.5, a + 1.0 + b.rf(-0.6, 0.6)); b.ring(at(a + 1.6, 24, 8), at(a + 1.6 + PI / 2, 1, 0.1), 44)
	for d in b.decks.duplicate(): if d.c.y < 1 and not d.busy and d.c.distance_to(b.start) > 14 and b.chance(0.2): prop(b, d.c + Vector3(b.rf(-2, 2), 0, b.rf(-2, 2)), 1.0)
static func cells(b: WorldBuilder) -> void:              # seven rooms with open doors, walkways on the roofs of their walls
	var r := 17.0; var D := 31.5; var mid := b.disc("hex", Vector3.ZERO, r, PI / 6, 1.8); var out := []
	for i in 6:
		var a := TAU * i / 6; var y: float = [0.0, 0.0, 3.0, 0.0, 3.0, 0.0][i]; var d := b.disc("hex", at(a, D + 3, y), r, PI / 6, 1.8, hi(y)); out.append(d); ramp_to(b, mid, d, 7.0, WorldBuilder.ENERGY, 2.0)
	for i in 6:
		_bridge(b, out[i], out[(i + 1) % 6], 5.5); var a := TAU * i / 6
		for k: float in [-1.0, 1.0]: b.wall(at(a, r * 0.866 + 0.6) + at(a + PI / 2, k * 7.2) + Vector3(0, 4.0, 0), 5.6, 8.0, a)
		b.wall(at(a + PI / 6, 54, out[i].c.y + 5), 17, 7, a + PI / 6)
		if i % 2 == 0: var p := b.disc("hex", at(a + PI / 6, 19.5, 10.5), 6.0, 0, 1.0, hi(11)); b.pad(at(a + PI / 6, 8.5), p.c); b.grapple(p.c + Vector3(0, 8, 0))
		else: b.ring(at(a + PI / 6, 31, 9), at(a + PI / 6 + PI / 2, 1, 0.1), 42)
		if i > 0: props(b, out[i], 2, 1.0, 3.0)
	b.start = at(0, D + 8); props(b, mid, 2, 1.0, 4.0)
static func bowl(b: WorldBuilder) -> void:               # slopes all around: slide in, fly out
	var n := 12; var r0 := b.rf(17, 20); var r1 := r0 + 20.0; var H := b.rf(7.5, 9.5); var mid := b.disc("oct" if b.sector == 3 else "hex", Vector3.ZERO, r0 + 2.0, 0, 1.8); mid.busy = true; var hole := b.ri(1, 2)
	var seg := []
	for i in n:
		var a := TAU * i / n; var skip := i % 4 == 2 and i / 4 < hole + 1 and i != 0
		if not skip: b.ramp(at(a, r0 - 0.2), at(a, r1, H), 2.0 * (r0 + 12.0) * tan(PI / n)); b.links.append([mid.id, b.decks.size()])
		var d := b.deck(at(a, r1 + 5.5, H + 0.04 * (i % 2)), 2.0 * (r1 + 9.0) * tan(PI / n), 11.5, a, 1.5, {"tint": Color(0, 0, 0, 0.9)}); seg.append(d)
		if i % 3 == 1: b.wall(at(a, r1 + 12, H + 5), 17, 7, a)
		if i > 0 and i % 2 == 0: props(b, d, 1, 0.9, 2.5)
	b.start = at(0, r1 + 5, H); var tw := perch(b, Vector3(0, 15, 0), 6.5)
	for i in 3: b.pad(at(TAU * i / 3 + PI, r0 * 0.6), tw.c + at(TAU * i / 3 + PI, 3)); b.ring(at(TAU * i / 3, r0 + 8, 12), at(TAU * i / 3 + PI / 2, 1, 0.1), 46)
	for i in 4: b.pillar("hex", at(TAU * (i + 0.5) / 4, 9), 1.5, b.rf(4, 11))
static func pipe(b: WorldBuilder) -> void:               # a long half pipe with bridges above
	var w := 8.0; var mid: Array = []; var H := 7.5
	for i in 3:
		var z := 37.0 - i * 37.0; var d := b.deck(Vector3(0, 0, z), w * 2, 34, 0, 1.6); mid.append(d)
		if i > 0: b.ramp(Vector3(0, 0, z + 21), Vector3(0, 0, z + 16), 7, WorldBuilder.ENERGY)
		for s: float in [-1.0, 1.0]:
			b.ramp(Vector3(s * (w - 0.3), 0, z), Vector3(s * (w + 15), H, z), 34.0); var u := b.deck(Vector3(s * (w + 21), H, z), 12.5, 34, 0, 1.4, hi(8)); b.links.append([d.id, u.id]); props(b, u, 2, 0.9, 0.0)
			if i != 1: b.wall(Vector3(s * (w + 30), H + 4.5, z), 26, 7, PI / 2)
			else: var o := b.disc("hex", Vector3(s * 48, H + 3.5, z), 10.5, 0, 1.4, hi(11)); ramp_to(b, u, o, 5.0, WorldBuilder.ENERGY); props(b, o, 2, 1.0, 2.0)
	for i in 3:
		var z := 50.0 - i * 40.0 + b.rf(-5, 5)
		if i == 1: b.deck(Vector3(0, H + 0.03, z), 31, 6, 0, 0.9, hi(8))
		elif i == 2: var p := perch(b, Vector3(0, 12.5, z), 6.5); b.pad(Vector3(0, 0, z + 12), p.c)
		b.ring(Vector3(b.rf(-3, 3), 4.5, z - 10), Vector3(0, 0.1, -1 if i % 2 else 1), 48)
	b.start = Vector3(0, 0, 49); for d in mid: props(b, d, 2, 1.0, 4.0)

# ---- sector 3
static func ribcage(b: WorldBuilder) -> void:            # the spine of something enormous
	var z := 52.0; var prev: WorldBuilder.Deck = null; var i := 0; var x := 0.0
	while z > -52.0:
		var l := b.rf(21, 25); var y: float = [0.0, 0.0, 3.0][i % 3]; var d := b.deck(Vector3(x, y, z - l * 0.5), 23, l, 0, 1.8, hi(y)); d.busy = true
		if prev: _step(b, prev, d)
		for s: float in [-1.0, 1.0]:      # ribs: five pieces of an arch
			var c := Vector3(x, y - 2.0, z - l * 0.5); var R := 17.0
			for k in 5:
				var a0 := 0.22 + k * 0.235; var a1 := a0 + 0.25; var p := c + Vector3(s * cos(a0) * R, sin(a0) * R * 1.15, 0); var q := c + Vector3(s * cos(a1) * R, sin(a1) * R * 1.15, 0); var dd := q - p; var wd := 2.6 - k * 0.35
				b.solid("box", Transform3D(Basis(Vector3.BACK.cross(dd.normalized()) * -1.0, dd.normalized(), Vector3.BACK).orthonormalized(), (p + q) * 0.5), Vector3(1.6 - k * 0.15, dd.length() + 0.5, wd))
			if (i + (1 if s > 0 else 0)) % 2 == 0:
				var y2 := b.rf(1.5, 5.5); var o := b.disc("oct", Vector3(x + s * b.rf(36, 40), y + y2, z - l * 0.5), b.rf(11, 13), 0, 1.6, hi(y + y2)); ramp_to(b, d, o, 6.0, WorldBuilder.ENERGY, 2.0); props(b, o, 3, 1.0, 3.0)
			else: b.wall(Vector3(x + s * 24, y + 5, z - l * 0.5), 23, 8, PI / 2); b.ring(Vector3(x + s * 19.5, y + 5, z - 1), Vector3(0, 0.1, -1), 46)
		props(b, d, 2, 0.9, 4.0)
		if prev == null: b.start = d.c + Vector3(0, 0, 4)
		prev = d; z -= l + b.rf(3, 5); x += b.rf(-4, 4); i += 1
	var t := perch(b, Vector3(0, 21.5, 2), 7.0); b.pad(b.decks[0].c + Vector3(7, 0, -6), t.c); b.grapple(Vector3(24, 16, 20)); b.grapple(Vector3(-24, 16, -20))
static func temple(b: WorldBuilder) -> void:             # a stepped pyramid
	var d0 := b.deck(Vector3.ZERO, 74, 74, 0, 2.2); var d1 := b.deck(Vector3(0, 4, 0), 38, 38, 0, 4.0, {"under": false, "tint": Color(0, 0, 0, 0.4)}); var d2 := b.deck(Vector3(0, 8, 0), 19, 19, 0, 4.0, {"under": false, "tint": Color(0, 0, 0, 0.9)}); d0.busy = true; d1.busy = true; d2.busy = true; var t := b.ri(0, 1)
	for i in 4:
		var a := TAU * i / 4; b.ramp(at(a, 28), at(a, 18.6, 4), 9); if i % 2 == t: b.ramp(at(a, 17.0, 4), at(a, 9.1, 8), 6)
		for k: float in [-1.0, 1.0]: b.pillar("box" if b.sector == 3 else "round", at(a, 32) + at(a + PI / 2, k * 12), 1.4, b.rf(9, 15)); b.pillar("box" if b.sector == 3 else "round", at(a, 14, 4) + at(a + PI / 2, k * 9), 1.0, b.rf(5, 8))
		var e := a + PI / 4; var y := b.rf(5, 10); var o := b.disc("oct", at(e, 63, y), 9.0, 0, 1.5, hi(y)); b.pad(at(e, 42), o.c); props(b, o, 1, 0.9, 3.0); b.wall(at(a, 46, 5), 26, 8, a); b.ring(at(e, 32, 9), at(e + PI / 2, 1, 0.1), 46)
	b.start = at(0, 33); props(b, d0, 6, 1.0, 26.0); var pa := b.rf(0, TAU); perch(b, at(pa, 17, 17.5), 5.0); b.pad(at(pa + PI, 3, 8), at(pa, 17, 17.5))
static func lotus(b: WorldBuilder) -> void:              # petals rising from a core
	var n := b.ri(5, 6); var mid := b.disc(plate(b), Vector3.ZERO, 20, 0, 1.8); mid.busy = true
	for i in n:
		var a := TAU * (i + 0.5) / n; var H := b.rf(8, 11); var tip := b.disc(plate(b), at(a, 49, H), 7.5, a, 1.2, hi(H)); b.ramp(at(a, 18.5), at(a, 43, H), 12.0); b.links.append([mid.id, tip.id])
		b.solid("box", Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.5), at(a, 58, H + 3)), Vector3(7, 13, 1.0), WorldBuilder.WALL)
		var c := TAU * i / n; var lo := b.disc(plate(b), at(c, 42, 0), 12.0, c, 1.6, {"drop": false}); _bridge(b, mid, lo, 7.0)
		if i > 0: props(b, lo, 2, 1.0, 3.0)
		if i % 2 == 0: b.ring(at(c, 30, 8), at(c, 1, 0.5), 46)
	b.start = at(0, 44); var t := perch(b, Vector3(0, 13, 0), 6.0); t.busy = true; b.pad(at(PI, 12), t.c); props(b, mid, 5, 1.0, 7.0)
# ---- sector 4
static func monoliths(b: WorldBuilder) -> void:          # black plates and a forest of tall slabs
	var mid := b.disc("round", Vector3.ZERO, 24, 0, 1.8); mid.busy = true; var n := 5; var plates := []
	for i in n:
		var a := TAU * i / n; var y: float = [0.0, 0.0, 3.0, 1.5, 0.0][i]; var d := b.deck(at(a, 42, y), 30, 21, a + b.rf(-0.12, 0.12), 1.8, hi(y)); plates.append(d); ramp_to(b, mid, d, 9.0, WorldBuilder.FLOOR, 2.4); props(b, d, 1 if i == 0 else 4, 1.2, 3.0)
	for i in n: _bridge(b, plates[i], plates[(i + 1) % n], 5.0)
	var s := 1.0 if b.chance(0.5) else -1.0; var k := b.ri(7, 9)
	for i in k: var a := TAU * i / k; b.wall(at(a, 14.5, 5.5), 9.5, 11, a + PI / 2 + 0.75 * s, 1.0)
	for i in 4:
		var a := TAU * (i + 0.5) / 4; var p := perch(b, at(a, b.rf(28, 33), b.rf(12, 16)), 5.5); var q := at(a, 19.5); if b.free_at(q, 1.3): b.pad(q, p.c)
		b.wall(at(a, 57, 7), 22, 10, a); b.ring(at(a + 0.5, 30, 9), at(a + 0.5 + s * PI / 2, 1, 0.1), 46)
	b.start = at(0, 45)

# ---- special rooms
static func shop(b: WorldBuilder) -> void:               # a small island at the end of everything
	var d := b.disc(plate(b), Vector3.ZERO, 17, 0, 1.8); d.busy = true; b.disc(plate(b), at(PI, 25, 1.2), 9, 0, 1.4, hi(8)); b.ramp(at(PI, 15), at(PI, 18, 1.2), 6); b.start = at(0, 12); b.extent = 20
	for i in 4: var a := PI + (i - 1.5) * 0.95; b.pillar("hex", at(a, 12.5), 0.9, 1.3, a)
	for i in 5: var a := TAU * (i + 0.5) / 5; if absf(wrapf(a, -PI, PI)) > 0.5: b.disc(plate(b), at(a, b.rf(28, 36), b.rf(-5, 7)), b.rf(3, 5), 0, 1.0, hi(5))
static func training(b: WorldBuilder) -> void:           # the tutorial: a roof to move on, a gap with two walls, and a roof with targets
	var a := b.deck(Vector3(0, 0, 40), 54, 44, 0.0, 1.8); var c := b.deck(Vector3(0, 0, -49), 62, 62, 0.0, 1.8); a.busy = true; c.busy = true
	b.deck(Vector3(-17, 3.6, 38), 11, 11, 0.0, 3.6, hi(6)).busy = true; b.grapple(Vector3(17, 12, 34)); b.grapple(Vector3(-17, 14, 30)); b.grapple(Vector3(0, 13, 0))
	for s: float in [-1.0, 1.0]: b.wall(Vector3(s * 5.5, 4.0, 0), 40, 9, PI / 2)
	b.ramp(Vector3(22, 0, 19), Vector3(22, 0, -19), 6.0); b.links.append([a.id, c.id])
	for s: float in [-1.0, 1.0]: b.cover(Vector3(s * 18, 0, -42), 5, 2.4, 1.6, 0.0); b.pillar("box", Vector3(s * 28, 0, -76), 1.6, 9)
	for p in [Vector3(20, 0, 50), Vector3(12, 0, 25), Vector3(-20, 0, -30), Vector3(20, 0, -30)]: b.pillar("box", p, 1.15, 12)
	b.start = Vector3(0, 0, 56); b.extent = 82.0
static func boss(b: WorldBuilder) -> void:               # flat and wide, a few pillars, high places at the rim
	var m: String = plate(b); var mid := b.disc(m, Vector3.ZERO, 30, 0, 2.2); mid.busy = true; var n := 16
	for i in n:
		var a := TAU * i / n; b.deck(at(a, 42.5, -0.05 - 0.04 * (i % 2)), 2.0 * 56.0 * tan(PI / n), 27, a, 1.6, {"drop": true, "edge": 0.8}); b.links.append([mid.id, b.decks.size() - 1])
	var k := b.ri(4, 6)
	for i in k: b.pillar("box" if b.sector in [0, 4] else "hex", at(TAU * (i + 0.5) / k, 25.5), 2.0, b.rf(7, 11), TAU * (i + 0.5) / k)
	for i in 4:
		var a := TAU * (i + 0.5) / 4; var p := b.disc(m, at(a, 64, 9), 7.5, a, 1.4, hi(10)); b.pad(at(a, 52, -0.07), p.c); b.grapple(at(a, 64, 18)); b.ring(at(a + PI / 4, 47, 8), at(a + PI / 4 + PI / 2, 1, 0.06), 48); b.wall(at(a + PI / 4, 61, 6), 20, 8, a + PI / 4); b.grapple(at(a + PI / 4, 30, 21))
	b.start = at(0, 46, 0); b.extent = 56.0
