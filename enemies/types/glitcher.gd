extends Foe
## A broken recording. Jumps through space in stutters, freezes time around you, then cuts from behind. Kill it: you get the stolen time.
var bits: Array[Node3D] = []
var blade: Node3D
var _cool := 2.0
var _hopt := .6
var _jumps := 0
var _g := 0.0
var _zone := 0.0
func _init() -> void: title = "GLITCH"; max_hp = 85.0; radius = 1.05; flying = true; speed = 5.0; touch_damage = 0.0; credits = 9; color = Color(0.9, 1.0, 1.0); second = Color(1, 0, .35); poise = .3
func build() -> void:
	for i in 7:         # a body cut in slices that do not fit
		var y := 1.25 - i * .42; var p := pivot(model, Vector3(0, y, 0)); bits.append(p)
		part(p, Kit.made("glitch%d" % i, func(k: Kit):
			var w: float = [.24, .3, .72, .62, .42, .3, .16][i]; var t: float = [.26, .26, .36, .34, .26, .2, .12][i]; k.paint(0, 1.3); k.loft([[Vector3(0, .17, 0), w, t], [Vector3(0, -.17, 0), w * .92, t * .92]], 4, .5, Vector3.BACK)
			k.paint(1, 0, 1, 1); k.loft([[Vector3(0, -.17, 0), w * .6, t * .6], [Vector3(0, -.25, 0), w * .6, t * .6]], 4, .5, Vector3.BACK)
			if i == 0: k.paint(1, 0); k.loft([[Vector3(-.15, .02, -.2), .05, .04], [Vector3(.04, .02, -.2), .05, .04]], 4, .5)
			if i == 2: k.paint(0, 1); k.mirror = true; for q in 3: k.gem(Vector3(.95 + q * .28, -.1 - q * .3, -.05 * q), Vector3(.15, .15, .13) * (1.0 - q * .2), 4)))
	halo(bits[0], Vector3(-.05, .02, -.25), 1.7, second); blade = pivot(model, Vector3(1.5, -.1, -.3))
	part(blade, Kit.made("glitch_blade", func(k: Kit): k.paint(0, 2); for i in 4: k.plate([Vector2(-.1, 0), Vector2(.16, .0), Vector2(.14, .5), Vector2(-.14, .42)], .08, .2, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(.05 * (i % 2), 0, -i * .55))); k.paint(1, 0, 1, 1); k.loft([[Vector3(-.12, 0, 0), .03, .04], [Vector3(-.12, 0, -2.1), .0, .0]], 4)))
func ai(delta: float) -> void:
	_cool -= delta; _hopt -= delta; _zone -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			fly(orbit(18.0, 3.0, .6), speed, delta); look(d, delta, 12.0)
			if _hopt <= 0.0:
				_jumps = (_jumps + 1) % 4; _hopt = .07 if _jumps else randf_range(.7, 1.2); var t := orbit(randf_range(12, 20), randf_range(1, 7), randf_range(.2, .6)); _jump(center() + (t - center()).limit_length(6.0))
			if _cool <= 0.0 and l < 45.0 and can_attack(1.5):
				if _zone <= 0.0: go("freeze"); Audio.play("enemy_charge", center(), 1.9)
				else: go("vanish")
		"freeze":
			fly(center(), 1.0, delta); look(d, delta, 12.0); heat(minf(1.0, st / .5))
			if st > .5:
				var at := pc + pv * .55; _zone = 6.0; Hazard.make("time", at, self, {"reach": 7.5, "delay": .8, "life": 4.0, "color": Color(.55, .8, 1)}); FX.lightning(center(), at, color, .3); Audio.play("teleport", at, .5); _cool = .9; go("move")
		"vanish":                         # away, a flicker behind you, then the cut
			heat(1.0)
			if st > .12: var back := -flat(P.aim_dir()).normalized() if P else Vector3.BACK; _jump(pc + back * 5.5 + Game.up * .4, true); look(to_player(), 1.0, 99.0); go("slash"); Audio.play("enemy_charge", center(), 2.0)
		"slash":
			look(d, delta, 20.0); heat(minf(1.0, .4 + st * 1.5))
			if st < .42: fly(center(), 1.0, delta)
			elif not parry_open and st < .6: parry_open = true; velocity = d.normalized() * 34.0
			if parry_open and strike(16.0, 2.5): parry_open = false
			if st > .72: parry_open = false; _jump(center() - d.normalized() * 9.0 + Game.up * 4.0); _cool = randf_range(1.4, 2.4); go("move")
func _jump(to: Vector3, far := false) -> void:
	if Game.up.y > 0.0: to.y = maxf(to.y, -3.0)
	var c := center(); var r := cast(pc if far else c, to)
	if r: to = r.position + r.normal * 1.4
	Debris.ghost(self, .3); global_position = to; reset_physics_interpolation(); velocity = Vector3.ZERO; _g = 1.0
	if _jumps == 0 or far: Audio.play("teleport", to, randf_range(1.2, 1.7), -6.0)
func on_hurt(_h: Hit) -> void: _g = maxf(_g, .7)
func on_death(_h: Hit) -> void:
	FX.glitch(.5, .25)
	if P: P.focus = minf(P.stats.v("focus_max"), P.focus + .4); Style.add(15.0, "TIME RECLAIMED")
func pose(delta: float) -> void:
	_g = maxf(0.0, _g - delta * 3.0); var s := maxf(_g, .22 + lights * .3)
	if tick % 3 == 0: mood({"glitch": s}); for i in 7: bits[i].position.x = (randf() - .5) * .5 * s if randf() < .4 else 0.0; bits[i].rotation.y = (randf() - .5) * s
	var cut := state == "slash"; blade.rotation = blade.rotation.lerp(Vector3(.9 if cut and not parry_open else -.6 if cut else .1, .8 if cut and not parry_open else -.9 if cut else 0.0, 0), 1.0 - exp(-delta * 22.0)); model.position.y = sin(age * 2.3) * .1
