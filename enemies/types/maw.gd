extends Foe
## A hungry hole with teeth. Inhales you and your bullets; what it eats, it spits back. Its throat is soft: feed it beams, fists and slams.
var up_jaw: Node3D
var low_jaw: Node3D
var disc: Node3D
var ball: MeshInstance3D
var _open := .1
var _cool := 2.0
var _eaten := 0
func _init() -> void: title = "MAW"; max_hp = 300.0; radius = 2.0; flying = true; speed = 8.0; touch_damage = 0.0; credits = 15; color = Color(0.45, 0.2, 1.0); second = Color(1, .6, .1); knock_resist = .9; poise = 9.0; spawn_time = 1.0
func build() -> void:
	ball = MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 1.25; sp.height = 2.5; sp.radial_segments = 28; sp.rings = 14; ball.mesh = sp; ball.material_override = Kit.material("bubble"); ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; model.add_child(ball); ball.set_instance_shader_parameter("kind", 2)
	halo(model, Vector3.ZERO, 6.5)
	for s in [1.0, -1.0]:
		var j := pivot(model, Vector3(0, 0, .5)); part(j, Kit.made("maw_jaw%d" % s, func(k: Kit):
			for i in 7:            # shell of overlapping ribs
				var a := (i - 3) * .42; var b := Basis(Vector3.BACK, a * -s); var w := 1.0 - absf(i - 3) * .1; k.paint(0, 1.1)
				k.blade([b * Vector3(0, .9 * s, 1.1), b * Vector3(0, 2.0 * s, .35), b * Vector3(0, 2.05 * s, -.9), b * Vector3(0, 1.0 * s * w, -2.1)], .5, .3, b * Vector3.BACK, .7)
				k.paint(1, 0, 1, 1); k.loft([[b * Vector3(0, 1.45 * s, -1.55), .13, .13], [b * Vector3(0, .75 * s, -2.0), .07, .07], [b * Vector3(0, .25 * s, -1.9), 0, 0]], 4)
			k.paint(0, 1.3); k.blade([Vector3(0, 1.9 * s, .6), Vector3(0, 2.9 * s, 1.0), Vector3(0, 3.3 * s, 2.3)], .5, .2, Vector3.RIGHT); k.mirror = true; k.blade([Vector3(1.0, 1.6 * s, .5), Vector3(1.8, 2.3 * s, 1.0), Vector3(2.1, 2.5 * s, 2.1)], .36, .2, Vector3.RIGHT)))
		if s > 0: up_jaw = j
		else: low_jaw = j
	disc = pivot(model); disc.rotation.x = .35; part(disc, Kit.made("maw_disc", func(k: Kit): k.paint(1, 0); k.arc(3.0, .05, .015, 0, TAU, 40); k.paint(1, 0, 1, 1); k.arc(3.35, .11, .012, 0, 4.4, 30, Transform3D(), true); k.paint(.6, 1); k.arc(3.8, .05, .01, 2.0, 6.6, 30, Transform3D(), true); k.paint(0, 1.5); for i in 7: var a := i * .9; k.gem(Vector3(cos(a), 0, sin(a)) * (3.2 + (i % 3) * .3), Vector3(.14, .1, .2), 4)))
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length(); look(d, delta, 3.0 if state == "inhale" else 5.0)
	match state:
		"move":
			fly(pc - d.normalized() * 14.0 + Game.up * 2.0, speed, delta, 12.0)
			if _cool <= 0.0 and l < 32.0 and can_attack(3.0): go("inhale"); _eaten = 0; Audio.play("enemy_charge", center(), .35); FX.distort(center(), 9.0, .8)
		"inhale":
			fly(center(), 2.0, delta); heat(.5 + .3 * sin(st * 9.0)); var n := d.normalized()
			if P and st > .5 and _sees and l < 34.0: P.impulse(-n * (42.0 if l > 7.0 else 26.0) * delta * clampf(1.4 - l / 40.0, .4, 1.0) + Game.up * 6.0 * delta)
			if tick % 2 == 0:
				var c := center()
				for s: Shot in Shots.list:
					if s.dead or not s.friendly or s.blast > 0.0: continue
					var q := c - s.pos; var m := q.length()
					if m < 3.4 and s.vel.normalized().dot(d.normalized()) > -.2: s.dead = true; _eaten += 1          # from behind and the side: eaten
					elif m < 11.0: s.vel = s.vel.lerp(q / m * s.vel.length(), .12)
				Swarm.pull(c, 14.0, 20.0)
			if tick % 24 == 0: FX.distort(center(), 7.0, .5); FX.ring(center() + d.normalized() * 6.0, color, 5.0, .35, d.normalized())
			if l < 5.0 and st > .5 or st > 3.2: go("bite"); Audio.play("enemy_leap", center(), .5)
		"bite":
			heat(1.0); parry_open = st > .18 and st < .5
			if st < .18: fly(center(), 1.0, delta)
			elif st < .5:
				velocity = d.normalized() * 26.0
				if strike(24.0, 3.3): P.impulse(d.normalized() * 24.0 + Game.up * 9.0); FX.shake(.7); parry_open = false; st = .5
			elif st > .6:
				var c := center(); var n := clampi(8 + _eaten, 8, 30); var ax := d.normalized(); var side := ax.cross(Game.up).normalized()           # spits a cone
				for i in n: var a := i * 2.4; var r := .06 + .38 * sqrt(float(i) / n); var s := shoot_at(c + ax * 10.0 + (side * cos(a) + side.cross(ax) * sin(a)) * r * 10.0, 24.0 - r * 12.0, 9.0, c + ax * 1.5); s.size = 1.5; s.color = second if i % 2 else color
				Audio.play("enemy_shoot", c, .5); velocity = -ax * 10.0; _cool = randf_range(2.5, 3.8); go("move")
func take_hit(hit: Hit) -> float:
	var throat := hit.dir.dot(-model.global_basis.z.normalized()) < -.55
	if _open > .5 and throat: hit.damage *= 2.2; hit.weak = true
	elif _open < .5 and not hit.source in ["melee", "slam", "parry"]: hit.damage *= .55
	return super(hit)
func pose(delta: float) -> void:
	var want := 1.0 if state == "inhale" else (1.25 if st < .18 or st > .55 else 0.0) if state == "bite" else .12 + .08 * sin(age * 2.0)
	_open = lerpf(_open, want, 1.0 - exp(-delta * (26.0 if state == "bite" else 7.0))); up_jaw.rotation.x = _open * .85 - .1; low_jaw.rotation.x = -_open * .85 + .1
	disc.rotation.y += delta * (1.2 + _open * 6.0); disc.scale = Vector3.ONE * (1.0 - .12 * _open + .04 * sin(age * 20.0) * _open); ball.scale = Vector3.ONE * (1.0 + .06 * sin(age * 9.0) * _open)
