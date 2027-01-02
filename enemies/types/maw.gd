extends Foe
## GLUTTON: a flying demon head, red, horned, all mouth. Opens wide and sucks you and your bullets in, then bites. What it ate, it spits back. Its throat is soft: shoot into it when it is open.
const SKIN := Color("8e2030"); const DARK := Color("3c1428"); const HORN := Color("b9bccb")
var top: Node3D
var low: Node3D
var wings: Array[Node3D] = []
var _open := .1
var _cool := 2.0
var _eaten := 0
func _init() -> void: title = "GLUTTON"; max_hp = 300.0; radius = 2.0; flying = true; speed = 8.0; touch_damage = 0.0; credits = 15; color = Color(1, .2, .2); second = Color(1, .6, .1); knock_resist = .9; poise = 9.0; spawn_time = 1.0
func build() -> void:
	top = pivot(model, Vector3(0, 0, .9)); part(top, Kit.painted("glutton_top", func(k: Kit):
		k.ink(SKIN, true)
		var s := []                                  # half a ball, open below
		for i in 9: var a := PI * .5 * i / 8.0; s.append([Vector3(0, sin(a) * 1.85 - .1, -.8), cos(a) * 2.05, cos(a) * 2.0])
		k.loft(s, 20, 0, Vector3.BACK); k.ink(DARK, true); k.orb(Vector3(0, .0, -.8), Vector3(1.9, .22, 1.85), 8, 18); k.ink(HORN); for i in 11: var a := PI * (-.05 + 1.1 * i / 10.0); k.spike(Vector3(cos(a) * 1.72, .0, -.85 - sin(a) * 1.7), Vector3(cos(a) * 1.62, -.62 - .22 * (i % 2), -.85 - sin(a) * 1.64), .2, 6)
		k.ink(DARK, false, true); k.loft([[Vector3(0, 1.95, -.4), .5, .16], [Vector3(0, 1.72, -1.5), .7, .2], [Vector3(0, 1.1, -2.45), .5, .16], [Vector3(0, .35, -2.95), .16, .1]], 6, .5); k.fins(Vector3(0, 1.9, -1.5), Vector3(0, 1.5, .8), Vector3(0, .9, .3), 5, .24, Vector3(0, 0, .4)); k.mirror = true; k.neon(); k.box(Vector3(.16, .55, -2.82), Vector3(.07, .2, .1), .3, Basis(Vector3.BACK, -.4))
		k.ink(Color(1, .75, .2), false, false, 1.0); k.box(Vector3(.8, .95, -2.3), Vector3(.72, .17, .2), .3, Basis(Vector3.UP, -.35) * Basis(Vector3.BACK, .5)); k.box(Vector3(1.2, .68, -2.12), Vector3(.34, .1, .16), .3, Basis(Vector3.UP, -.5) * Basis(Vector3.BACK, .5)); k.ink(DARK, false, true); k.blade([Vector3(.3, .85, -2.6), Vector3(.95, 1.35, -2.25), Vector3(1.75, 2.0, -1.3)], .34, .4, Vector3.UP, 1.0)
		k.ink(HORN, true); k.smooth = true; k.loft([[Vector3(1.0, 1.25, -.9), .42, .42], [Vector3(1.75, 1.75, -.95), .34, .34], [Vector3(2.35, 2.45, -1.1), .22, .22], [Vector3(2.3, 3.2, -1.4), .1, .1], [Vector3(2.1, 3.55, -1.6), 0, 0]], 10)))
	low = pivot(model, Vector3(0, 0, .9)); part(low, Kit.painted("glutton_low", func(k: Kit):
		k.ink(SKIN, true); var s := []
		for i in 9: var a := PI * .5 * i / 8.0; s.append([Vector3(0, -sin(a) * 1.35 + .05, -.8), cos(a) * 1.95, cos(a) * 1.9])
		k.loft(s, 20, 0, Vector3.BACK); k.ink(Color("ff5a3c"), true, false, .5); k.orb(Vector3(0, .0, -.8), Vector3(1.75, .2, 1.72), 8, 18); k.ink(Color("e0708a"), true); k.orb(Vector3(0, .2, -1.35), Vector3(.72, .2, 1.3), 8, 12); k.ink(HORN); for i in 9: var a := PI * (.02 + .96 * i / 8.0); k.spike(Vector3(cos(a) * 1.62, .0, -.85 - sin(a) * 1.62), Vector3(cos(a) * 1.58, .6 + .3 * (i % 2), -.85 - sin(a) * 1.58), .19, 6)
		k.ink(DARK); k.spike(Vector3(0, -1.0, -1.9), Vector3(0, -1.9, -2.3), .3, 6)))
	for q in [-1.0, 1.0]:
		var w := pivot(model, Vector3(1.7 * q, .6, 1.0)); wings.append(w); part(w, wing("glutton", q, 2.9, DARK, SKIN.darkened(.1)))
## A bat wing, also used by the gargoyle
static func wing(key: String, q: float, l: float, bone: Color, skin: Color) -> Mesh:
	return Kit.painted("%s_wing%d" % [key, q], func(k: Kit):
		var tip := [Vector3(l * q, l * .25, .3), Vector3(l * .8 * q, -l * .28, .35), Vector3(l * .48 * q, -l * .46, .3), Vector3(l * .12 * q, -l * .4, .2)]; var wrist := Vector3(l * .42 * q, l * .42, .0); k.ink(bone, true); k.tube_(Vector3.ZERO, wrist, l * .035, l * .028); k.ink(HORN); k.spike(wrist, wrist + Vector3(.05 * q, l * .14, -.1), l * .03, 5); k.ink(bone); for t in tip: k.spike(wrist, t, l * .024, 5)
		k.ink(skin)
		for i in 3:
			var a: Vector3 = tip[i]; var b: Vector3 = tip[i + 1]; var m := a.lerp(b, .5).lerp(wrist, .22)
			for s in [-.02, .02]: var o := Vector3(0, 0, s); var ref := wrist.lerp(m, .5) + Vector3(0, 0, .17) - o * 40.0; k.quad(wrist + o, a + o, m + o, m + o, ref, false, false, false, false); k.quad(wrist + o, m + o, b + o, b + o, ref, false, false, false, false)
		for s in [-.02, .02]: var o := Vector3(0, 0, s); k.quad(Vector3.ZERO + o, wrist + o, tip[3] + o, tip[3] + o, wrist * .4 + Vector3(0, 0, .1) - o * 40.0, false, false, false, false))
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length(); look(d, delta, 3.0 if state == "inhale" else 5.0)
	match state:
		"move":
			fly(pc - d.normalized() * 14.0 + Game.up * 2.0, speed, delta, 12.0)
			if _cool <= 0.0 and l < 32.0 and can_attack(3.0): wind("gape", DODGE, .7, .5); _eaten = 0
		"gape":
			fly(center(), 1.0, delta)
			if st > due: go("inhale"); FX.distort(center(), 9.0, .8)
		"inhale":
			fly(center(), 2.0, delta); heat(.35 + .2 * sin(st * 9.0)); var n := d.normalized()
			if P and _sees and l < 34.0: P.impulse(-n * (40.0 if l > 7.0 else 25.0) * delta * clampf(1.4 - l / 40.0, .4, 1.0) + Game.up * 6.0 * delta)
			if tick % 2 == 0:
				var c := center()
				for s: Shot in Shots.list:
					if s.dead or not s.friendly or s.blast > 0.0: continue
					var q := c - s.pos; var m := q.length()
					if m < 3.4 and s.vel.normalized().dot(n) > -.2: s.dead = true; _eaten += 1          # from behind and the side: eaten
					elif m < 11.0: s.vel = s.vel.lerp(q / m * s.vel.length(), .12)
			if tick % 24 == 0: FX.distort(center(), 7.0, .5); FX.ring(center() + n * 6.0, color, 5.0, .35, n)
			if l < 5.5 or st > 2.8: wind("jaws", PARRY, .35, .6)
		"jaws":
			fly(center(), 1.0, delta)
			if st > due: go("bite"); heat(1.0); parry_open = true; Audio.play("enemy_leap", center(), .5)
		"bite":
			if st < .34:
				velocity = d.normalized() * 26.0
				if strike(24.0, 3.3): FX.shake(.7); parry_open = false; st = .34
			elif st > .55:
				var c := center(); var n := clampi(8 + _eaten, 8, 26); var ax := d.normalized(); var side := ax.cross(Game.up).normalized()           # spits a cone
				for i in n: var a := i * 2.4; var r := .06 + .38 * sqrt(float(i) / n); var s := shoot_at(c + ax * 10.0 + (side * cos(a) + side.cross(ax) * sin(a)) * r * 10.0, 24.0 - r * 12.0, 9.0, c + ax * 1.5); s.size = 1.5; s.color = second if i % 2 else color
				Audio.play("enemy_shoot", c, .5); velocity = -ax * 10.0; _cool = randf_range(2.5, 3.8); go("move")
			else: parry_open = false
func take_hit(hit: Hit) -> float:
	var throat := hit.dir.dot(-model.global_basis.z.normalized()) < -.55
	if _open > .5 and throat: hit.damage *= 2.2; hit.weak = true
	elif _open < .5 and not hit.source in ["melee", "slam", "parry"]: hit.damage *= .65
	return super(hit)
func pose(delta: float) -> void:
	var want := {"gape": 1.0, "inhale": .9 + .08 * sin(age * 22.0), "jaws": 1.25, "bite": 0.0 if st < .45 else 1.0}.get(state, .14 + .08 * sin(age * 2.0)) as float
	_open = lerpf(_open, want, 1.0 - exp(-delta * (26.0 if state == "bite" else 7.0))); top.rotation.x = _open * .5; low.rotation.x = -_open * .5; model.rotation.z = sin(age * 1.4) * .06
	for i in 2: var s := -1.0 if i == 0 else 1.0; wings[i].rotation = Vector3(0, -.3 * s, s * sin(age * 6.0) * .5)
