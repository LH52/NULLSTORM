extends Foe
## Faceless priest in a cloak of blades. Opens rifts that pour mites. A strong hit breaks its prayer. Blinks away when you come close.
var robe: Node3D
var flaps: Array[Node3D] = []
var hands: Array[Node3D] = []
var orbit_n: Node3D
var crown: Node3D
var _cool := 1.5
var _blink := 3.0
var _rift: Hazard
func _init() -> void: title = "HERALD"; max_hp = 115.0; radius = 1.25; flying = true; speed = 7.0; touch_damage = 0.0; credits = 9; color = Color(0.62, 0.15, 1.0); second = Color(1, .5, 1); poise = .16
func build() -> void:
	robe = pivot(model)
	part(robe, Kit.made("herald_body", func(k: Kit):
		k.rails = 0b001001; k.loft([[Vector3(0, 1.15, 0), .2, .18], [Vector3(0, .95, .05), .62, .4], [Vector3(0, .4, .05), .42, .34], [Vector3(0, -.3, .1), .5, .45], [Vector3(0, -1.0, .25), .25, .25], [Vector3(0, -1.9, .5), 0, 0]], 6, .5, Vector3.BACK)
		k.mirror = true; k.blade([Vector3(.4, 1.0, .0), Vector3(1.0, 1.35, .15), Vector3(1.35, 1.1, .4)], .28, .4, Vector3.UP); k.blade([Vector3(.4, 1.1, .1), Vector3(.85, 1.75, .3), Vector3(1.0, 2.3, .8)], .2, .25, Vector3.BACK); k.mirror = false
		k.paint(1, 0); k.gem(Vector3(0, .62, -.34), Vector3(.13, .3, .1), 4)))
	crown = pivot(robe, Vector3(0, 1.45, 0)); part(crown, Kit.made("herald_head", func(k: Kit):
		k.loft([[Vector3(0, .5, .08), .1, .12], [Vector3(0, .32, 0), .28, .3], [Vector3(0, .0, -.05), .24, .28], [Vector3(0, -.35, -.12), .06, .08]], 6, 0, Vector3.BACK)
		for i in 5: var a := (i - 2) * .42; var l: float = [1.0, 1.35, 1.75, 1.35, 1.0][i]; k.blade([Vector3(sin(a) * .22, .35, .05), Vector3(sin(a) * .6, .35 + cos(a) * l * .55, .15), Vector3(sin(a) * .75, .4 + cos(a) * l, .1)], .1, .3, Vector3.BACK)
		k.paint(1, 0); k.quad(Vector3(-.03, .38, -.33), Vector3(.03, .38, -.33), Vector3(.05, -.2, -.38), Vector3(-.05, -.2, -.38), Vector3.ZERO, false, false, false, false)))
	halo(crown, Vector3(0, .1, -.35), 2.0)
	for i in 8:
		var a := pivot(robe, Vector3(0, -.15, .1)); a.rotation.y = i * TAU / 8; var b := pivot(a, Vector3(0, 0, -.42)); flaps.append(b)
		part(b, Kit.made("herald_flap%d" % (i % 2), func(k: Kit): var l := 2.3 if i % 2 else 1.8; k.blade([Vector3.ZERO, Vector3(0, -l * .45, -.3), Vector3(0, -l, -.25)], .34, .15, Vector3.BACK, .8); k.paint(1, 0); k.blade([Vector3(0, -l * .5, -.37), Vector3(0, -l * .75, -.36), Vector3(0, -l * .95, -.28)], .05, .5, Vector3.BACK)))
	for s in [-1.0, 1.0]:
		var h := pivot(model, Vector3(1.25 * s, .2, -.6)); hands.append(h); part(h, Kit.made("herald_hand%d" % s, func(k: Kit):
			k.gem(Vector3.ZERO, Vector3(.14, .2, .1), 5); for i in 4: k.blade([Vector3((i - 1.5) * .08, .1, 0), Vector3((i - 1.5) * .16, .35, -.1), Vector3((i - 1.5) * .18, .6, -.02)], .05, .6, Vector3.BACK)))
	orbit_n = pivot(model, Vector3(0, .3, 0))
	for i in 6: var a := i * TAU / 6; var m := part(orbit_n, Kit.made("herald_glyph", func(k: Kit): k.paint(.25, 2); k.plate([Vector2(0, .42), Vector2(.17, .1), Vector2(.09, -.4), Vector2(-.09, -.4), Vector2(-.17, .1)], .06, .2)), Vector3(cos(a), 0, sin(a)) * 2.1); m.rotation.y = -a + PI / 2
func ai(delta: float) -> void:
	_cool -= delta; _blink -= delta; var d := to_player(); var l := d.length()
	if l < 9.0 and _blink <= 0.0 and state != "cast": _away()
	match state:
		"move":
			fly(orbit(30.0, 6.5, .35), speed, delta, 16.0); look(d, delta, 5.0)
			if _cool <= 0.0 and can_attack(1.5): go("cast"); Audio.play("summon", center())
			elif _cool < 1.0 and l < 50.0 and int(age * 2.0) % 5 == 0 and _blink < 2.0: _blink = 2.5; _volley()
		"cast":
			fly(center(), 1.0, delta, 30.0); look(d, delta, 5.0); heat(minf(1.0, st / 1.2))
			if st > 1.25:
				var at := center() + d.normalized() * minf(9.0, l * .5) + Game.up * 2.5; var r := cast(center(), at); if r: at = r.position + r.normal * 1.5
				_rift = Hazard.make("rift", at, self, {"reach": 2.2, "life": 4.6}); FX.distort(at, 4.0, .5); FX.ring(at, color, 5.0, .4, d.normalized())
				_cool = randf_range(5.0, 7.0); go("move")
func _volley() -> void:          # three seeking shards
	for i in 3: var s := shoot_at(center() + model.global_basis.x * (i - 1) * 4.0 + Game.up * 5.0, 15.0, 8.0, center() + Game.up); s.look = "shard"; s.size = 1.4; s.homing = 1.7; s.life = 4.0; s.accel = 5.0
	Audio.play("enemy_shoot", center(), .7)
func _away() -> void:
	_blink = 5.0; var from := center(); Debris.ghost(self, .5); Audio.play("teleport", from)
	for i in 6:
		var a := flat(from - pc).normalized().rotated(Game.up, randf_range(-1.6, 1.6)); var q := pc + a * 27.0 + Game.up * randf_range(4, 9)
		if _clear(pc + Game.up * 2.0, q): global_position = q; reset_physics_interpolation(); velocity = Vector3.ZERO; FX.sphere(q, color, 2.5, .3); FX.lightning(from, q, color, .2); return
func on_stagger() -> void: _cool = 3.0; if is_inside_tree(): FX.glitch(.15, .1)
func pose(delta: float) -> void:
	var up := lights; var k := 1.0 - exp(-delta * 8.0); orbit_n.rotation.y += delta * (1.0 + up * 9.0); orbit_n.position.y = .3 + up * 1.0; orbit_n.scale = Vector3.ONE * (1.0 - up * .25)
	robe.position.y = sin(age * 1.7) * .15; robe.rotation.x = clampf(velocity.dot(-model.global_basis.z.normalized()) * -.03, -.3, .3)
	for i in 8: flaps[i].rotation.x = -.12 - sin(age * 2.2 + i * .8) * .12 - up * .45
	for i in 2: var s := -1.0 if i == 0 else 1.0; hands[i].position = hands[i].position.lerp(Vector3((1.25 - up * .35) * s, .2 + up * 1.7 + sin(age * 2.0 + i) * .1, -.6), k); hands[i].rotation.z = s * (-.3 + up * .5)
	crown.rotation.y = sin(age * .8) * .2
