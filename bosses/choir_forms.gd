class_name ChoirForms
## The shapes of the Choir: for each form two textures with position + size and direction + kind of every singer.
## kinds: 0 plain, 1 glows (eyes), 2 lower lip, 3 upper lip, 11.. rings that turn on their own
static var _done := {}
static var _n := 0
static func count() -> int: return [1536, 2560, 4096, 6144][clampi(int(Save.setting("quality")), 0, 3)]
static func mesh() -> Mesh:
	var k := BossMesh.new(); var side := Color(0, 0, .5, .9); var r := func(s: float, y: float) -> Array:
		var o := []
		for i in 6: var a := TAU * i / 6.0; o.append(Vector3(cos(a) * s, y, sin(a) * s))
		return o
	k.loft([r.call(.82, -1.1), r.call(.95, .75), r.call(.72, 1.0)], [side, side], false); var t: Array = r.call(.72, 1.0)
	for i in 6: k.tri(t[i], t[(i + 1) % 6], Vector3(0, 1.0, 0), Color(1, 0, 1, 0), Vector3.ZERO)
	return k.commit()
static func form(id: String) -> Array:       ## [position texture, direction texture]
	var n := count()
	if n != _n: _done.clear(); _n = n
	if _done.has(id): return _done[id]
	var p := PackedFloat32Array(); var d := PackedFloat32Array(); p.resize(n * 4); d.resize(n * 4); var g := RandomNumberGenerator.new(); g.seed = 42
	var put := func(i: int, at: Vector3, dir: Vector3, s: float, kind := 0.0) -> void:
		p[i * 4] = at.x; p[i * 4 + 1] = at.y; p[i * 4 + 2] = at.z; p[i * 4 + 3] = s; d[i * 4] = dir.x; d[i * 4 + 1] = dir.y; d[i * 4 + 2] = dir.z; d[i * 4 + 3] = kind
	match id:
		"cloud":
			for i in n: var v := Vector3(g.randfn(), g.randfn(), g.randfn()).normalized(); put.call(i, v * g.randf_range(95, 190) + Vector3.UP * 40, v, .6)
		"sphere":
			var main := int(n * .84); var s := sqrt(4.0 * PI * 18 * 18 / main) * .62
			for i in n:
				if i < main:
					var v := fib(i, main); var hole := 0.0
					hole = v.dot(Vector3(0, -.05, 1).normalized()) - .035
					for h in [Vector3(.85, .35, -.4), Vector3(-.85, .35, -.4), Vector3(0, -1, 0), Vector3(0, 1, .1)]: hole = maxf(hole, v.dot(h.normalized()))
					var lip := smoothstep(.84, .9, hole); var out := 1.6 * BossFace.g(hole - .88, .03) - lip * 2.5; var k := 1.0 if absf(hole - .885) < .012 else 0.0; var z := 1.0
					if v.z > .2:                         # a face: slanted eyes under a brow, teeth around the maw where the core burns
						var ax := absf(v.x); var line := .22 + ax * .6; var in_eye := ax > .2 and ax < .66 and absf(v.y - line) < .085 * sin((ax - .2) / .46 * PI) + .012
						if in_eye: k = 1.0; out = -1.0
						else: out += 4.0 * BossFace.g(v.y - line - .17, .07) * smoothstep(.08, .25, ax) * smoothstep(.95, .7, ax)
						var ma := atan2(v.y - .1, v.x); var md := Vector2(v.x, v.y - .1).length()
						if md > .36 and md < .6 and v.y < .3: var tooth := pow(absf(cos(ma * 5.0)), 3.0); out += 5.5 * tooth * smoothstep(.6, .42, md); z = 1.0 - .3 * tooth; k = 0.0
					var az := atan2(v.x, v.y); var spine := pow(maxf(0.0, cos(az * 4.5)), 10.0) * smoothstep(.45, .1, absf(v.z + .15)) * smoothstep(-.35, .2, v.y)       # the crown of spines
					out += spine * 13.0; if spine > .8: k = 1.0
					put.call(i, v * (18.0 + out), v, s * (1.0 - .5 * lip) * z, k)
				else: var a := TAU * (i - main) / float(n - main) * 3.0; var k := i % 3; var q := Basis(Vector3(1, 0, .3).normalized(), .5 + k * 1.05) * Vector3(cos(a), 0, sin(a)); put.call(i, q * (25.0 + k * 2.2 + g.randf()), q, s * .7, 11.0 + k)
		"face":
			var nx := int(sqrt(n * .88 / 1.22)); var ny := int(n * .88 / nx)
			for i in n:
				if i < nx * ny:
					var ix := i % nx; var iy := i / nx; var v := (iy + .5) / ny * 2.0 - 1.0; var u := ((ix + .5 + .5 * (iy % 2)) / nx * 2.0 - 1.0) * BossFace.width(v); var z := BossFace.depth(u, v); var e := .03
					var nrm := Vector3(-(BossFace.depth(u + e, v) - z) / e, -(BossFace.depth(u, v + e) - z) / e, 1.3).normalized(); var k := 1.0 if BossFace.eye(u, v) > .35 else 0.0
					if absf(u) < .42 and v < -.44 and v > -.56: k = 3.0
					elif absf(u) < .8 and v <= -.56: k = 2.0
					put.call(i, Vector3(u * 25.0, v * 30.0, z * 17.0 - 9.0), nrm, 50.0 / nx * .68, k)
				else: var a := PI * g.randf_range(-.15, 1.15); var q := Vector3(cos(a), sin(a), 0); var r := g.randf_range(0, 1); put.call(i, q * Vector3(31.0, 38.0, 0) * (1.0 + .5 * r * r) + Vector3(0, -2, -6 - r * 8), (q + Vector3(0, 0, .5)).normalized(), 1.1 - r * .6, 11.9 - 11.9)
		"hand", "fist", "hands":
			var two := id == "hands"; var c := n / 2 if two else n; var caps := _hand(id == "fist"); var total := 0.0
			for k in caps: total += (k[0] as Vector3).distance_to(k[1]) * (k[2] + k[3]) + k[2] * k[2] * 1.5
			var i := 0; var s := sqrt(total * PI / c) * .72
			for ki in caps.size():
				var k: Array = caps[ki]; var a: Vector3 = k[0]; var b: Vector3 = k[1]; var m := int(c * (a.distance_to(b) * (k[2] + k[3]) + k[2] * k[2] * 1.5) / total) if ki < caps.size() - 1 else c - i; var ax := BossFX.along(a, b)
				for j in m:
					if i >= c: break
					var t := (j + .5) / m * 1.16 - .08; var q := ax.x * cos(j * 2.39996) + ax.z * sin(j * 2.39996); var r := lerpf(k[2], k[3], clampf(t, 0, 1)) * sqrt(maxf(.05, 1.0 - pow(maxf(0, absf(t - .5) - .5) / .08, 2.0))); var at := a.lerp(b, t) + q * Vector3(1, .78 if k.size() > 4 else 1.0, 1) * r
					var dir := (q + ax.y * (t - .5) * .5).normalized()
					if two: put.call(i, Vector3(-at.y - 3.0, at.z * -1.0 + 20.0, at.x) , Vector3(-dir.y, -dir.z, dir.x), s); put.call(i + c, Vector3(at.y + 3.0, at.z * -1.0 + 20.0, at.x), Vector3(dir.y, -dir.z, dir.x), s)
					else: put.call(i, at, dir, s, 1.0 if ki > 0 and ki % 3 == 0 and t > .8 else 0.0)
					i += 1
		"spear":            # points along -Z, tip at the origin
			for i in n:
				var t := pow((i + .5) / n, .8); var z := t * 62.0; var a := i * 2.39996 + z * .12; var r := .15 + 5.2 * pow(minf(1.0, z / 17.0), .9) if z < 17.0 else 1.5 + 2.2 * BossFace.g(z - 20.0, 2.5) + .5 * sin(z * .9)
				if z < 17.0: r *= .45 + .55 * absf(cos(a * 2.0)) 
				if z > 52.0: r += 3.2 * absf(sin(a * 1.5)) * (z - 52) / 10.0
				var q := Vector3(cos(a), sin(a), 0); put.call(i, q * r + Vector3(0, 0, z), (q + Vector3(0, 0, .55 if z < 17 else .1)).normalized(), .62 + .2 * float(z < 17), 1.0 if (z > 17.0 and z < 19.0) else 0.0)
		"drill":            # points down, tip at the origin
			for i in n:
				var t := sqrt((i + .5) / n); var y := t * 38.0; var a := i * 2.39996; var f := .5 + .5 * sin(a * 3.0 + y * .55); var r := (1.0 + y * .42) * (.72 + .36 * pow(f, 2.0)); var q := Vector3(cos(a), 0, sin(a)); put.call(i, q * r + Vector3(0, y, 0), (q + Vector3(0, -.45, 0) + Vector3(-q.z, 0, q.x) * .5).normalized(), .55 + .055 * y * .5, 1.0 if f > .97 and i % 2 else 0.0)
		"wheels":           # rings within rings, full of eyes
			for i in n:
				var k := i % 5; var m := n / 5; var j := i / 5; var r: float = [10.0, 16.0, 22.5, 29.5, 37.0][k]; var a := TAU * j / m * 4.0; var lane := (j % 4) - 1.5; var b := Basis(Vector3(sin(k * 1.9), 0, cos(k * 1.9)), .4 + k * .75); var eye := BossFace.g(fmod(a * (4 + k) / TAU, 1.0) - .5, .12)
				put.call(i, b * (Vector3(cos(a), 0, sin(a)) * (r + eye * 1.8) + Vector3(0, lane * (1.1 + .12 * r * .5 + eye * 1.6), 0)), b * (Vector3(cos(a), lane * .25, sin(a)).normalized()), .55 + r * .022, 11.0 + k)
		"sponge":           # a Menger sponge, hollow forever
			var cells := []; var u := 2.15
			for x in 27: for y in 27: for z in 27:
				if _menger(x, y, z) and (x in [0, 26] or y in [0, 26] or z in [0, 26] or (x in [9, 17] or y in [9, 17] or z in [9, 17])): cells.append(Vector3(x - 13, y - 13, z - 13))
			for i in range(cells.size() - 1, 0, -1): var j := g.randi() % (i + 1); var t: Vector3 = cells[i]; cells[i] = cells[j]; cells[j] = t
			for i in n:
				var c: Vector3 = cells[i % cells.size()]; var ab := c.abs(); var dir := Vector3(signf(c.x), 0, 0) if ab.x >= ab.y and ab.x >= ab.z else (Vector3(0, signf(c.y), 0) if ab.y >= ab.z else Vector3(0, 0, signf(c.z))); put.call(i, c * u, dir, 1.28 if i < cells.size() else .2, 1.0 if c.x == 0 or c.y == 0 or c.z == 0 else 0.0)
	var out := [_tex(p, n), _tex(d, n)]; _done[id] = out; return out
static func _menger(x: int, y: int, z: int) -> bool:
	for i in 3:
		if int(x % 3 == 1) + int(y % 3 == 1) + int(z % 3 == 1) >= 2: return false
		x /= 3; y /= 3; z /= 3
	return true
static func fib(i: int, n: int) -> Vector3: var y := 1.0 - 2.0 * (i + .5) / n; var r := sqrt(1.0 - y * y); var a := i * 2.39996; return Vector3(cos(a) * r, y, sin(a) * r)
## Capsules [a, b, ra, rb]: palm looks down (-Y), fingers toward +Z
static func _hand(fist: bool) -> Array:
	var o := [[Vector3(-5.5, 0, -3), Vector3(-5.0, 0, 9), 5.0, 4.4], [Vector3(0, .3, -4), Vector3(0, .5, 10), 5.4, 4.6], [Vector3(5.5, 0, -3), Vector3(5.0, 0, 9), 5.0, 4.2], [Vector3(0, 1, -20), Vector3(0, .6, -6), 4.2, 5.2]]
	for f in 4:
		var x := -8.1 + f * 5.3; var l: float = [8.0, 9.6, 9.0, 6.8][f]; var spread := (f - 1.5) * .11; var d0 := Vector3(spread, .18, 1).normalized(); var d1 := Vector3(spread, -.35, 1).normalized(); var d2 := Vector3(spread, -.85, 1).normalized()
		if fist: d0 = Vector3(0, -.15, 1).normalized(); d1 = Vector3(0, -1, -.1).normalized(); d2 = Vector3(0, -.15, -1).normalized()
		var a := Vector3(x, .6, 11.5 - absf(f - 1.3) * 1.2); var b := a + d0 * l; var c := b + d1 * l * .75; o.append_array([[a, b, 2.5, 2.3], [b, c, 2.3, 2.0], [c, c + d2 * l * .55, 2.0, 1.3]])
	var t := Vector3(9.5, -.5, -1); var u := t + Vector3(.75, -.15, .65).normalized() * 8.5; var w := u + (Vector3(.25, -.3, 1) if not fist else Vector3(-.8, -.5, .5)).normalized() * 7.0; o.append_array([[t, u, 3.2, 2.5], [u, w, 2.5, 1.6]]); return o
static func _tex(a: PackedFloat32Array, n: int) -> ImageTexture: return ImageTexture.create_from_image(Image.create_from_data(64, n / 64, false, Image.FORMAT_RGBAF, a.to_byte_array()))
