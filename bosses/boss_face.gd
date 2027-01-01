class_name BossFace
## One face, used everywhere: the King's mask, the wall of the Choir, the mask of Helios.
## u -1..1 left to right, v -1..1 chin to forehead. Depth toward the viewer, about 0..1.3
static func g(x: float, w: float) -> float: return exp(-(x * x) / (w * w))
static func width(v: float) -> float: return 1.0 - .12 * smoothstep(.45, 1.0, v) - .5 * pow(clampf(-v, 0, 1), 2.2)
static func depth(u: float, v: float, mouth := 0.0) -> float:
	var a := absf(u); var d := .95 * sqrt(maxf(0.0, 1.0 - u * u * .85 - v * v * .42))
	d += .2 * g(v - .3 - a * .1, .1) * (1.0 - .5 * a) * (.55 + .45 * smoothstep(.04, .2, a))        # brow
	d -= .42 * g(a - .4, .2) * g(v - .1 - a * .08, .13)                                        # eye sockets
	d += .34 * g(u, .1 + .05 * smoothstep(.1, -.25, v)) * smoothstep(-.34, -.2, v) * smoothstep(.45, .0, v)   # nose
	d += .16 * g(a - .58, .17) * g(v + .16 - a * .12, .12)                                      # cheekbones
	d -= .1 * g(a - .5, .16) * g(v + .48, .16)                                                  # hollow cheeks
	d += .09 * g(a - .0, .36) * (g(v + .45, .05) + g(v + .66 + mouth * .2, .05)) - (.16 + mouth * .5) * g(u, .34) * g(v + .56 + mouth * .1, .045 + mouth * .14)   # lips and mouth
	d += .14 * g(u, .2) * g(v + .86, .1)                                                        # chin
	return d
static func eye(u: float, v: float) -> float: return g(absf(u) - .4, .15) * g(v - .09 - absf(u) * .1, .06)
## Faceted mask r wide. part 0 all, 1 above the mouth, 2 the jaw. Looks toward +Z
static func mask(r: float, part: int, nx := 22, ny := 28, col := Color(0, 0, .8, .35)) -> ArrayMesh:
	var k := BossMesh.new(); var h := 1.28; var v0 := -1.0 if part != 1 else -.55; var v1 := 1.0 if part != 2 else -.57; var rows := int(ny * (v1 - v0) / 2.0)
	var f := func(i: float, j: float) -> Vector3:
		var v := lerpf(v0, v1, j / rows); var u := i / nx * 2.0 - 1.0; var q := u * width(v); return Vector3(q * r, v * r * h, (depth(q, v) + .0) * r)
	for j in rows: for i in nx:
		var v := lerpf(v0, v1, (j + .5) / rows); var u := ((i + .5) / nx * 2.0 - 1.0) * width(v); var e := eye(u, v); var c := col
		if e > .4: c = Color(5.0, 1, 1, 0)
		elif absf(u) < .035 and v > .42: c = Color(1.4, 0, 1, 0)                     # a seam of light down the forehead
		elif absf(absf(u) - .46 - (v + .2) * .15) < .03 and v < -.02 and v > -.6: c = Color(1.1, 1, 1, 0)     # tears
		else: c.a *= .15 + 1.1 * float((i * 7 + j * 3) % 11 == 0); c.b = .3 + .9 * clampf(depth(u, v) - .3, 0, 1)
		k.quad(f.call(i, j), f.call(i + 1, j), f.call(i + 1, j + 1), f.call(i, j + 1), c, Vector3(0, v * r * .4, -r * .6))
		if i == 0 or i == nx - 1: var s := 0 if i == 0 else nx; var a: Vector3 = f.call(s, j); var b: Vector3 = f.call(s, j + 1); k.quad(a, b, b * Vector3(.86, .96, 1) - Vector3(0, 0, r * .5), a * Vector3(.86, .96, 1) - Vector3(0, 0, r * .5), col, Vector3.ZERO)
	for j in [0, rows]: for i in nx: var a: Vector3 = f.call(i, j); var b: Vector3 = f.call(i + 1, j); k.quad(a, b, Vector3(b.x * .86, b.y * .98, b.z * .35 - r * .25), Vector3(a.x * .86, a.y * .98, a.z * .35 - r * .25), Color(col.r, col.g, .4, .6), Vector3(0, 0, 0))
	return k.commit()
