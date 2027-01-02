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
## War mask r wide, cut from few big facets. part 0 all, 1 above the mouth, 2 the jaw. Looks toward +Z. horns: how long they are
static func mask(r: float, part: int, nx := 12, ny := 16, horns := 1.0) -> ArrayMesh:
	var k := BossMesh.new(); var h := 1.28; var v0 := -1.0 if part != 1 else -.5; var v1 := 1.0 if part != 2 else -.58; var rows := maxi(3, int(ny * (v1 - v0) / 2.0)); var skin := Color(0, 0, .8, 0); var plate := Color(0, 0, 1.3, .9); var light := Color(4.0, 1, 1, 0)
	var at := func(u: float, v: float, out := 0.0) -> Vector3: return Vector3(u * r, v * r * h, (depth(u, v) + out) * r)
	var f := func(i: float, j: float) -> Vector3: var v := lerpf(v0, v1, j / rows); var q := (i / nx * 2.0 - 1.0) * width(v); return at.call(q, v)
	for j in rows: for i in nx:
		var v := lerpf(v0, v1, (j + .5) / rows); var u := ((i + .5) / nx * 2.0 - 1.0) * width(v); var c := skin; c.b = .35 + .9 * clampf(depth(u, v) - .3, 0, 1)
		if eye(u, v) > .3: c.b = .05
		k.quad(f.call(i, j), f.call(i + 1, j), f.call(i + 1, j + 1), f.call(i, j + 1), c, Vector3(0, v * r * .4, -r * .6))
		if i == 0 or i == nx - 1: var s := 0 if i == 0 else nx; var a: Vector3 = f.call(s, j); var b: Vector3 = f.call(s, j + 1); k.quad(a, b, b * Vector3(.86, .96, 1) - Vector3(0, 0, r * .5), a * Vector3(.86, .96, 1) - Vector3(0, 0, r * .5), plate, Vector3.ZERO)
	for j in [0, rows]: for i in nx: var a: Vector3 = f.call(i, j); var b: Vector3 = f.call(i + 1, j); k.quad(a, b, Vector3(b.x * .86, b.y * .98, b.z * .35 - r * .25), Vector3(a.x * .86, a.y * .98, a.z * .35 - r * .25), Color(0, 0, .4, .6), Vector3(0, 0, r * .2))
	for s in [-1.0, 1.0]:
		if part != 2:
			var e := [Vector2(.12, .05), Vector2(.3, .15), Vector2(.68, .31), Vector2(.6, .15), Vector2(.34, .02)]      # the slit of an eye
			for q in range(1, e.size() - 1): k.tri(at.call(e[0].x * s, e[0].y, .09), at.call(e[q].x * s, e[q].y, .09), at.call(e[q + 1].x * s, e[q + 1].y, .09), light, Vector3(0, 0, -r))
			k.horn([at.call(.05 * s, .14, .1), at.call(.36 * s, .3, .16), at.call(.74 * s, .5, .1), Vector3(1.12 * s, .98, .1) * r], [.07 * r, .13 * r, .1 * r, .0], 4, [plate])          # brow
			k.horn([at.call(.3 * s, -.06, .04), at.call(.6 * s, -.2, .1), at.call(.62 * s, -.42, .1), Vector3(.5 * s, -1.0, .75) * r], [.04 * r, .12 * r, .1 * r, .0], 4, [plate])         # cheek blade
			for q in 4: var x: float = (.07 + q * .1) * s; k.crystal(Transform3D(Basis(), at.call(x, -.47, .02)), 4, .05 * r, .05 * r, (.3 if q == 2 else .17) * r, Color(.05, 0, 1.6, .6), Color(0, 0, 1, 0))
			if horns > 0.0: k.horn([Vector3(.68 * s, .78, .15) * r, Vector3(1.15 * s, 1.0, .05) * r, Vector3(1.15 * s + .45 * s * horns, 1.05 + .5 * horns, .1) * r, Vector3(1.0 * s + .4 * s * horns, 1.1 + 1.25 * horns, .45) * r], [.2 * r, .18 * r, .11 * r, .0], 5, [plate, plate, Color(.35, 0, 1, .9)])
		if part != 1:
			for q in 3: var x: float = (.12 + q * .11) * s; k.crystal(Transform3D(Basis(), at.call(x, -.62, .03)), 4, .05 * r, (.3 if q == 2 else .16) * r, .05 * r, Color(0, 0, 1, 0), Color(.05, 0, 1.6, .6))
			k.horn([at.call(.42 * s, -.64, .02), at.call(.3 * s, -.84, .1), Vector3(.12 * s, -1.5, .8) * r], [.07 * r, .1 * r, .0], 4, [plate])
	if part != 2:
		k.horn([at.call(0, .18, .1), at.call(0, .5, .14), at.call(0, .86, .16), Vector3(0, 1.75, .35) * r], [.05 * r, .11 * r, .12 * r, .0], 4, [plate]); k.crystal(Transform3D(Basis(), at.call(0, .5, .26)), 4, .07 * r, .2 * r, .2 * r, Color(3.0, 0, 1, 0), Color(3.0, 0, 1, 0))      # crest and the third eye
	return k.commit()
