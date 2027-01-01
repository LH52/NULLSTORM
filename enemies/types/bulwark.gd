extends Foe
## A walking gate. The shield eats everything from the front: go around, above, punch it, or parry the bash.
var torso: Node3D
var arm: Node3D
var shield: Node3D
var panel: MeshInstance3D
var fist: Node3D
var wall := 150.0
var wall_max := 150.0
var _cool := 1.0
var _hitglow := 0.0
var _open := 0.0
func _init() -> void: title = "BULWARK"; max_hp = 95.0; radius = 1.35; height = 1.9; speed = 7.5; touch_damage = 0.0; credits = 6; color = Color(0.2, 0.55, 1.0); second = Color(.7, 1, 1); knock_resist = .6; poise = .5; climbs = 7.0
func build() -> void:
	wall_max = 130.0 * Game.enemy_hp_mult(); wall = wall_max; torso = pivot(model, Vector3(0, 1.75, 0))
	part(torso, Kit.made("bulwark_body", func(k: Kit):
		k.rails = 0b00100100; k.loft([[Vector3(0, -.35, .05), .5, .38], [Vector3(0, .1, .0), .62, .5], [Vector3(0, .75, -.05), 1.15, .72], [Vector3(0, 1.1, .0), .95, .6], [Vector3(0, 1.28, .1), .4, .35]], 8, .5, Vector3.BACK)
		k.paint(1, 0); k.loft([[Vector3(0, .95, -.5), .0, .0], [Vector3(0, .98, -.62), .42, .05], [Vector3(0, .99, -.72), .3, .04]], 6)                 # visor
		k.paint(.9, 1, 1, 1); for i in 3: k.loft([[Vector3(0, .25 + i * .3, .52), .3 - i * .04, .07], [Vector3(0, .25 + i * .3, .78), .2, .05]], 4, .5)      # hot vents on the back: shoot here
		k.paint(0, 1); k.mirror = true; k.loft([[Vector3(.75, .85, 0), .5, .55], [Vector3(1.3, 1.1, 0), .55, .6], [Vector3(1.65, .95, 0), .3, .35]], 6, .5, Vector3.UP)
		k.blade([Vector3(1.1, 1.4, .1), Vector3(1.3, 2.0, .3), Vector3(1.1, 2.5, .7)], .22, .3, Vector3.RIGHT)))
	halo(torso, Vector3(0, .98, -.65), 2.0)
	arm = pivot(torso, Vector3(-1.1, .7, 0)); part(arm, Kit.made("bulwark_arm", func(k: Kit): k.loft([[Vector3.ZERO, .22, .22], [Vector3(.1, -.35, -.5), .3, .3], [Vector3(.5, -.3, -1.05), .22, .22]], 6)))
	shield = pivot(model, Vector3(0, 1.9, -1.55))
	part(shield, Kit.made("bulwark_shield", func(k: Kit):
		k.mirror = true; k.paint(0, 1.3)
		k.plate([Vector2(1.15, 1.2), Vector2(1.5, .9), Vector2(1.6, -.6), Vector2(1.3, -.9), Vector2(1.35, .6)], .3, .2); k.plate([Vector2(.0, 1.95), Vector2(.5, 1.9), Vector2(1.2, 1.25), Vector2(1.0, 1.1), Vector2(.4, 1.6), Vector2(.0, 1.62)], .3, .1)
		k.plate([Vector2(0, -1.8), Vector2(.35, -1.65), Vector2(1.3, -.95), Vector2(1.1, -.8), Vector2(.3, -1.35), Vector2(0, -1.4)], .3, .1)
		k.mirror = false; k.paint(1, 0); k.gem(Vector3(0, .1, -.02), Vector3(.2, .3, .12), 6); k.paint(0, 1); k.arc(.42, .05, .08, 0, TAU, 12, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, .1, 0)))))
	panel = MeshInstance3D.new(); panel.mesh = Kit.made("bulwark_panel", func(k: Kit): k.plate([Vector2(0, 1.7), Vector2(1.15, 1.1), Vector2(1.38, -.8), Vector2(0, -1.45), Vector2(-1.38, -.8), Vector2(-1.15, 1.1)], .05, .0))
	panel.material_override = Kit.material("bubble"); panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; shield.add_child(panel)
	fist = pivot(torso, Vector3(1.35, .7, 0)); part(fist, Kit.made("bulwark_fist", func(k: Kit):
		k.loft([[Vector3.ZERO, .24, .24], [Vector3(.1, -.6, .1), .3, .3], [Vector3(.1, -.95, .0), .5, .5], [Vector3(.05, -1.5, -.1), .58, .58], [Vector3(.05, -1.75, -.1), .3, .3]], 7, 0, Vector3.BACK)
		k.paint(1, 0); k.loft([[Vector3(.1, -.98, 0), .53, .53], [Vector3(.1, -1.06, 0), .53, .53]], 7, 0, Vector3.BACK)))
	for s in [-1.0, 1.0]: var l := Leg.make(self, Vector3(.42 * s, 1.5, .05), Vector3(.62 * s, 0, .05), .8, .95, .32, 2, Vector3(.25 * s, 0, -1)); l.group = 0 if s < 0 else 1; l.stride = .8; l.lift = .35; l.time = .2
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length(); var f := flat(d).normalized(); var fw := -model.global_basis.z.normalized(); var armed := wall > 0.0
	match state:
		"move":
			walk(f * speed * (1.0 if armed else 2.4) * (1.0 if l > 4.0 else .1), delta, 26.0); _face(f, delta, 1.7 if armed else 5.0)
			if _cool <= 0.0 and l < 9.0 and fw.dot(f) > .8 and can_attack(1.5): go("wind"); Audio.play("enemy_charge", center(), .6)
			elif _cool <= 0.0 and l < 42.0 and armed and can_attack(1.2): go("pulse"); Audio.play("enemy_charge", center(), .8)
		"pulse":                                  # the shield throws a slow wall of rings: slip between them
			walk(Vector3.ZERO, delta); _face(f, delta, 2.5); heat(minf(.8, st / .6))
			if st > .65:
				for s in fan(d.normalized(), 5, .16, 21.0, 9.0, shield.global_position): s.look = "ring"; s.size = 2.0; s.radius = .5
				Audio.play("enemy_shoot", center(), .6); _hitglow = 1.0; _cool = randf_range(2.4, 3.6); go("move")
		"wind":
			walk(-f * 2.0, delta); _face(f, delta, 3.0); heat(minf(1.0, st / .55))
			if st > .58: go("bash"); heat(1.0); parry_open = true; velocity = fw * 30.0 + Game.up * 1.0; Audio.play("enemy_leap", center(), .6)
		"bash":
			moving = velocity; steer(fw * 27.0, delta, 30.0)
			if strike(16.0, 3.0): P.impulse(fw * 26.0 + Game.up * 10.0); parry_open = false; FX.shake(.5); Audio.play("shield_hit", center(), .7); st = 1.0
			if st > .38: _cool = randf_range(1.8, 2.8); go("rest"); heat(0.0)
		"rest":
			walk(Vector3.ZERO, delta)
			if st > .6: go("move")
func _face(f: Vector3, delta: float, turn: float) -> void:        # constant slow turn: you can outrun it
	var fw := flat(-model.global_basis.z).normalized(); var a := fw.signed_angle_to(f, Game.up); var s := clampf(a, -turn * delta, turn * delta)
	model.global_basis = Basis(Game.up, s) * model.global_basis
func flipped() -> void: model.global_basis = Basis.looking_at(flat(-model.global_basis.z).normalized(), Game.up)
func take_hit(hit: Hit) -> float:
	if dead: return 0.0
	var fw := -model.global_basis.z.normalized()
	if wall > 0.0 and stun <= 0.0 and hit.source != "parry" and hit.dir.dot(fw) < -.3 and hit.dir.dot(Game.up) > -.72 and hit.element != "void":
		var strong := hit.source in ["melee", "slam"]; wall -= hit.damage * (3.0 if strong else .8); _hitglow = 1.0; Audio.play("shield_hit", hit.pos, randf_range(.9, 1.1), -6.0); FX.impact(hit.pos, fw, color)
		if wall <= 0.0: _break()
		return hit.damage * .01
	if hit.dir.dot(fw) > .4: hit.damage *= 1.5; hit.weak = true
	return super(hit)
func _break() -> void:
	wall = 0.0; shield.visible = false; _solid.erase(shield.get_child(0)); FX.sphere(shield.global_position, color, 3.5, .35); FX.explosion(shield.global_position, color, 2.0); Audio.play("explode_small", center(), 1.4); Style.add(20.0, "SHIELD BREAK"); stagger(1.2); _cool = 1.5
func parried(p) -> void:
	if wall > 0.0: _break()
	super(p); stun = 2.4
func pose(delta: float) -> void:
	_hitglow = maxf(0.0, _hitglow - delta * 5.0); panel.set_instance_shader_parameter("tint", color); panel.set_instance_shader_parameter("hit", _hitglow); panel.set_instance_shader_parameter("power", .5 + .5 * wall / wall_max)
	var k := 1.0 - exp(-delta * 12.0); var walkk := clampf(flat(velocity).length() / 6.0, 0, 1); var back := .5 if state == "wind" else -.6 if state == "bash" else 0.0
	shield.position = shield.position.lerp(Vector3(0, 1.9 + sin(age * 3.0) * .05, -1.55 + back + (_hitglow * .15)), k); shield.rotation.x = lerpf(shield.rotation.x, -.15 if state == "bash" else .25 if stun > 0.0 else 0.0, k); shield.position.x = lerpf(shield.position.x, -1.6 if stun > 0.0 else 0.0, k)
	torso.position.y = 1.75 + sin(age * 7.0) * .06 * walkk; torso.rotation = torso.rotation.lerp(Vector3(.35 if stun > 0.0 else -.12 * walkk - lights * .15, sin(age * 3.5) * .08 * walkk, 0), k); fist.rotation.x = lerpf(fist.rotation.x, -1.1 if state == "wind" else .6 if state == "bash" else sin(age * 3.5) * .4 * walkk, k)
