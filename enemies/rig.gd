class_name Rig extends RefCounted
## A body with a head, two arms and two legs that takes poses. Enemies with a rig say what they do with their whole body: pose({...}) and the limbs follow.
## Model space: -z forward, x right, y up. Hands are given from the middle of the shoulders, for a body of scale 1.
var foe: Foe
var s := 1.0
var hips: Node3D
var chest: Node3D
var head: Node3D
var grip: Node3D               ## the weapon in the right hand, -z is where it points
var off: Node3D                ## the thing in the left hand
var hip_y := 1.05
var torso := .62
var wide := .36
var a1 := .5
var a2 := .5
var gap := .17
var sway := 1.0
var _up: Array[Node3D] = []
var _low: Array[Node3D] = []
var hand: Array[Vector3] = [Vector3(-.5, -.8, 0), Vector3(.5, -.8, 0)]
var _c := {"lean": 0.0, "twist": 0.0, "roll": 0.0, "drop": 0.0, "push": 0.0, "nod": 0.0, "turn": 0.0}
var _w := Vector3.FORWARD
var _wu := Vector3.UP
var _ow := Vector3.FORWARD

## o: s hip torso wide arm [a, b] leg [a, b] gap stance stride time. m: meshes pelvis chest head uarm farm thigh shin (and weapon, left)
static func make(foe_: Foe, o: Dictionary, m: Dictionary) -> Rig:
	var g := Rig.new(); g.foe = foe_; g.s = o.get("s", 1.0); var k := g.s; g.hip_y = o.get("hip", 1.05) * k; g.torso = o.get("torso", .62) * k; g.wide = o.get("wide", .36) * k; g.gap = o.get("gap", .17) * k
	var a: Array = o.get("arm", [.5, .5]); g.a1 = a[0] * k; g.a2 = a[1] * k; var lg: Array = o.get("leg", [.56, .58])
	g.hips = foe_.pivot(foe_.model, Vector3(0, g.hip_y, 0)); foe_.part(g.hips, m.pelvis).scale *= k; g.chest = foe_.pivot(g.hips); foe_.part(g.chest, m.chest).scale *= k; g.head = foe_.pivot(g.chest, Vector3(0, g.torso + o.get("neck", .16) * k, o.get("head_z", 0.0) * k)); foe_.part(g.head, m.head).scale *= k
	for i in 2: g._up.append(foe_.part(foe_.model, m.uarm)); g._low.append(foe_.part(foe_.model, m.farm if i or not m.has("farm_l") else m.farm_l)); g.hand[i] *= k
	if m.has("thigh"):
		for i in 2:
			var x := -1.0 if i == 0 else 1.0; var l := Leg.own(foe_, Vector3(g.gap * x, g.hip_y, 0), Vector3((g.gap + o.get("stance", .1) * k) * x, 0, 0), lg[0] * k, lg[1] * k, m.thigh, m.shin, Vector3(.25 * x, 0, -1)); l.group = i; l.big = k; l.stride = o.get("stride", .55) * k; l.lift = o.get("lift", .28) * k; l.time = o.get("time", .15)
	if m.has("weapon"): g.grip = foe_.pivot(foe_.model); foe_.part(g.grip, m.weapon).scale *= k
	if m.has("left"): g.off = foe_.pivot(foe_.model); foe_.part(g.off, m.left).scale *= k
	foe_.rig = g; return g
## p: lean (forward), twist (right shoulder back), roll, drop (crouch), push (body forward), nod (head), turn (head), l and r (hands), w (weapon direction), wu (its upper side), two (left hand on the weapon, this far along it), ow (direction of the left thing)
func pose(p: Dictionary, delta: float, rate := 12.0) -> void:
	var q := 1.0 - exp(-delta * rate)
	for k in _c: _c[k] = lerpf(_c[k], p.get(k, 0.0), q)
	var run := clampf(foe.flat(foe.velocity).length() / maxf(foe.speed, 4.0), 0.0, 1.0) if foe.legs else 0.0; var z := [0.0, 0.0]
	if foe.legs:
		for i in 2: z[i] = clampf((foe._inv * foe.legs[i].foot).z, -1.0, 1.0)
	var bob := absf(z[0] - z[1]) * .1 * run + sin(foe.age * 2.2 + foe._slot) * .012 * s
	hips.position = Vector3(0, hip_y - _c.drop * s - bob, -_c.push * s); chest.rotation = Vector3(-_c.lean - .1 * run * sway, -_c.twist + (z[0] - z[1]) * .18 * run, _c.roll); head.rotation = Vector3(_c.lean * .75 + _c.nod, _c.twist * .8 + _c.turn, -_c.roll * .6)
	var ct := hips.transform * chest.transform; var mid := hips.position + Vector3(0, torso * .92, -_c.lean * torso * .8)
	for i in 2:
		var x := -1.0 if i == 0 else 1.0; var key := "l" if i == 0 else "r"; var at: Vector3 = p.get(key, Vector3(x * (wide / s + .14), -.78, -.08 + (z[i] * -1.1 * sway) / s)) * s
		if p.has(key) and run > .1: at += Vector3(0, absf(z[0]) * .05, z[i] * -.12)
		hand[i] = hand[i].lerp(at, q)
	_w = _w.lerp(p.get("w", Vector3(0, -.3, -1)), q); _wu = _wu.lerp(p.get("wu", Vector3.UP), q); _ow = _ow.lerp(p.get("ow", Vector3.FORWARD), q)
	var w := _w.normalized(); var b := Basis.looking_at(w, _wu if absf(_wu.normalized().dot(w)) < .97 else Vector3.BACK)
	var hr := mid + hand[1]; var hl := mid + hand[0] if not p.has("two") else hr + w * float(p.two) * s
	hr = _arm(1, ct, hr); hl = _arm(0, ct, hl)
	if grip: grip.transform = Transform3D(b, hr)
	if off: var o := _ow.normalized(); off.transform = Transform3D(Basis.looking_at(o, Vector3.UP if absf(o.y) < .97 else Vector3.BACK), hl)
	for i in mini(2, foe.legs.size()): var x := -1.0 if i == 0 else 1.0; foe.legs[i].hip = hips.position + Vector3(gap * x, -.04 * s, 0)
func _arm(i: int, ct: Transform3D, to: Vector3) -> Vector3:
	var x := -1.0 if i == 0 else 1.0; var a := ct * Vector3(wide * x, torso * .88, 0); var d := to - a; var l := clampf(d.length(), absf(a1 - a2) + .03, a1 + a2 - .01); d = d.normalized(); var pole := Vector3(x * .75, -.8, .55)
	var ca := (a1 * a1 + l * l - a2 * a2) / (2.0 * a1 * l); var side := (pole - d * pole.dot(d)).normalized(); var e := a + d * (a1 * ca) + side * (a1 * sqrt(maxf(0.0, 1.0 - ca * ca))); var end := a + d * l
	_up[i].transform = Transform3D(Basis.looking_at(e - a, pole if absf((e - a).normalized().dot(pole.normalized())) < .98 else Vector3.BACK).scaled(Vector3.ONE * s), a)
	_low[i].transform = Transform3D(Basis.looking_at(end - e, pole if absf((end - e).normalized().dot(pole.normalized())) < .98 else Vector3.BACK).scaled(Vector3.ONE * s), e); return end
func muzzle(length: float) -> Vector3: return foe.model.global_transform * (grip.transform * Vector3(0, 0, -length * s))

# ---- limbs: dark inside, armor in facets outside, light in the joints. a: sleeve or skin, b: glove, boot or armor
static func uarm(l: float, r: float, a: Color, b := Color(0, 0, 0, 0)) -> Mesh:
	return Kit.painted("ua%.2f%.2f%s%s" % [l, r, a.to_html(), b.to_html()], func(k: Kit):
		k.ink(a, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -l), r * 1.1, r * .75, .12, 7); k.neon(); k.drum(Vector3(0, 0, -l), r * .8, r * .55, 8)
		if b.a > 0.0: k.ink(b, false, true); k.loft([[Vector3(0, r * .2, -l * .02), r * .9, r * .9], [Vector3(0, r * .35, -l * .22), r * 1.5, r * 1.55], [Vector3(0, r * .2, -l * .72), r * 1.05, r * 1.1]], 6, .5))
static func farm(l: float, r: float, a: Color, b: Color, hard := false) -> Mesh:
	return Kit.painted("fa%.2f%.2f%s%s%d" % [l, r, a.to_html(), b.to_html(), int(hard)], func(k: Kit):
		k.ink(a, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -l * .85), r * .9, r * .75, .2, 7)
		if hard:
			k.ink(b, false, true); k.loft([[Vector3(0, 0, -l * .1), r * 1.1, r * 1.1], [Vector3(0, r * .15, -l * .3), r * 1.5, r * 1.6], [Vector3(0, 0, -l * .82), r * 1.05, r * 1.05]], 6, .5)
			k.blade([Vector3(0, r * .9, -l * .5), Vector3(0, r * 1.9, -l * .1), Vector3(0, r * 2.3, l * .32)], r * .75, .3, Vector3.RIGHT, .9); k.neon(); k.box(Vector3(0, r * 1.55, -l * .5), Vector3(r * .3, r * .3, l * .42), .2)
		k.ink(b.darkened(.45), false, true); k.box(Vector3(0, 0, -l), Vector3(r * 2.1, r * 1.6, r * 2.3), .28); for i in 3: k.spike(Vector3((i - 1) * r * .7, -r * .2, -l - r), Vector3((i - 1) * r * .8, -r * .7, -l - r * 2.1), r * .34, 4); k.spike(Vector3(r, 0, -l), Vector3(r * 1.1, -r * .4, -l - r * 1.3), r * .36, 4))
static func thigh(l: float, r: float, a: Color, b := Color(0, 0, 0, 0)) -> Mesh:
	return Kit.painted("th%.2f%.2f%s%s" % [l, r, a.to_html(), b.to_html()], func(k: Kit):
		k.ink(a, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -l), r * 1.2, r * .8, .08, 7); k.neon(); k.drum(Vector3(0, 0, -l), r * .85, r * .5, 8)
		if b.a > 0.0: k.ink(b, false, true); k.loft([[Vector3(0, r * .5, -l * .05), r * .8, r * .7], [Vector3(0, r * .6, -l * .3), r * 1.35, r * 1.2], [Vector3(0, r * .5, -l * .85), r * .75, r * .7]], 6, .5))
static func shin(l: float, r: float, a: Color, b: Color, hard := false) -> Mesh:
	return Kit.painted("sh%.2f%.2f%s%s%d" % [l, r, a.to_html(), b.to_html(), int(hard)], func(k: Kit):
		k.ink(a, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -l * .9), r * .85, r * .6, .25, 7)
		k.ink(b, false, true); k.loft([[Vector3(0, r * .5, -l * .1), r * .5, r * .5], [Vector3(0, r * .45, -l * .3), r * 1.2, r * 1.25], [Vector3(0, r * .1, -l * .78), r * .8, r * .85], [Vector3(0, r * .1, -l + r * .5), r * .95, r * 1.1]], 6, .5)
		k.loft([[Vector3(0, -r * 1.1, -l + r * .55), r * .8, r * .55], [Vector3(0, r * .7, -l + r * .65), r * 1.25, r * .9], [Vector3(0, r * 2.9, -l + r * .25), r * .55, r * .3]], 4, .5, Vector3.BACK)
		k.neon(); k.box(Vector3(0, r * 1.5, -l * .42), Vector3(r * .3, r * .3, l * .36), .2)
		if hard: k.ink(b.lightened(.2), false, true); k.blade([Vector3(0, r * 1.0, -l * .2), Vector3(0, r * 1.7, 0), Vector3(0, r * 1.6, l * .22)], r * .8, .4, Vector3.RIGHT, .9))
