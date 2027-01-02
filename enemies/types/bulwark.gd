extends Foe
## GUARD: a black and blue riot trooper behind a door of a shield, with a mace. Nothing gets through the front: go around, jump over, or punch the shield to pieces.
const Trooper := preload("res://enemies/types/lancer.gd")
const SUIT := Color("252a38"); const ARMOR := Color("2f66d0"); const PALE := Color("dfe9ff")
var wall := 150.0
var wall_max := 150.0
var _cool := 1.0
func _init() -> void: title = "GUARD"; max_hp = 95.0; radius = 1.2; height = 1.6; speed = 7.0; touch_damage = 0.0; credits = 6; color = Color(.25, .6, 1); second = Color(.7, 1, 1); knock_resist = .6; poise = .5; climbs = 7.0
func build() -> void:
	wall_max = 110.0 * Game.enemy_hp_mult(); wall = wall_max
	var mace := Kit.painted("mace", func(k: Kit):
		k.ink(Color("4a4f58"), false, true); k.drum(Vector3(0, 0, -.45), .045, 1.2, 8); k.ink(PALE, false, true); k.orb(Vector3(0, 0, -1.15), Vector3(.2, .2, .22), 6, 8); for i in 8: var a := i * TAU / 8; var q := Vector3(cos(a), sin(a), 0); k.spike(Vector3(0, 0, -1.15) + q * .14, Vector3(0, 0, -1.15) + q * .36, .07, 4))
	var shield := Kit.painted("tower_shield", func(k: Kit):
		k.ink(ARMOR, false, true); var sh := [Vector2(-.72, .9), Vector2(.72, .9), Vector2(.8, .3), Vector2(.7, -.95), Vector2(0, -1.25), Vector2(-.7, -.95), Vector2(-.8, .3)]; k.plate(sh, .2, .1, Transform3D(Basis(), Vector3(0, 0, -.12))); k.ink(PALE, false, true); for y in [.95, -.0]: k.box(Vector3(0, y * .72, -.26), Vector3(1.3, .09, .06), .2)
		k.box(Vector3(0, -.15, -.27), Vector3(.1, 1.7, .07), .2); k.ink(Color("10131a")); k.box(Vector3(0, .48, -.25), Vector3(.9, .2, .06), .2); k.neon(); k.box(Vector3(0, .48, -.275), Vector3(.8, .07, .04), .2); k.ink(PALE, false, true); k.mirror = true; k.blade([Vector3(.7, .8, -.1), Vector3(.98, 1.1, -.12), Vector3(1.02, 1.5, -.05)], .2, .3, Vector3.BACK, 1.0); for y in 3: k.blade([Vector3(.72, .2 - y * .42, -.12), Vector3(.9, .1 - y * .42, -.2), Vector3(1.08, -.1 - y * .42, -.34)], .13, .4, Vector3.BACK, 1.0); k.neon(); k.box(Vector3(.45, -.35, -.245), Vector3(.05, .85, .04), .2, Basis(Vector3.BACK, -.25)))
	var m := Trooper.trooper("guard", SUIT, ARMOR, Color(.4, .85, 1), mace, func(k: Kit): k.ink(SUIT.lightened(.1)); k.box(Vector3(0, .78, .05), Vector3(.56, .24, .4), .25)); m.left = shield
	Rig.make(self, {"s": 1.25, "hip": 1.08, "wide": .42, "gap": .2, "stance": .16, "leg": [.53, .57], "stride": .5}, m)
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length(); var f := flat(d).normalized(); var fw := -model.global_basis.z.normalized(); var armed := wall > 0.0
	match state:
		"move":
			walk(f * speed * (1.0 if armed else 1.7) * (1.0 if l > 4.5 else .0), delta, 26.0); _face(f, delta, 1.7 if armed else 5.0)
			if _cool <= 0.0 and l < 7.0 and fw.dot(f) > .7 and can_attack(1.5): wind("raise", PARRY, .6, .7)
			elif _cool <= 0.0 and l < 20.0 and l > 9.0 and armed and fw.dot(f) > .8 and can_attack(1.5): wind("brace", PARRY, .7, .6)
		"raise":                                  # the mace, high over the shield
			walk(f * 3.0, delta); _face(f, delta, 3.5)
			if st > due: go("smash"); heat(1.0); parry_open = true; velocity = fw * 12.0 + Game.up * velocity.dot(Game.up); Audio.play("blade", center(), .5)
		"smash":
			steer(Vector3.ZERO, delta, 40.0)
			if st > .05 and st < .24 and strike(16.0, 3.6, center() + fw * 1.6): parry_open = false; st = .24
			if st > .24: parry_open = false; heat(0.0)
			if st > .9: _cool = randf_range(1.4, 2.4); go("move")
		"brace":                                  # the whole door comes at you
			walk(Vector3.ZERO, delta); _face(f, delta, 3.0)
			if st > due: go("bash"); heat(1.0); parry_open = true; velocity = fw * 27.0 + Game.up; Audio.play("enemy_leap", center(), .6)
		"bash":
			moving = velocity; steer(fw * 25.0, delta, 30.0)
			if strike(15.0, 2.9): parry_open = false; P.launch(fw * 20.0 + Game.up * 8.0); FX.shake(.5); Audio.play("shield_hit", center(), .7); st = 1.0
			if st > .55: _cool = randf_range(1.8, 2.8); go("rest"); heat(0.0)
		"rest":
			walk(Vector3.ZERO, delta)
			if st > .7: go("move")
func _face(f: Vector3, delta: float, turn: float) -> void:        # constant slow turn: you can outrun it
	var fw := flat(-model.global_basis.z).normalized(); var a := fw.signed_angle_to(f, Game.up); var s := clampf(a, -turn * delta, turn * delta); model.global_basis = Basis(Game.up, s) * model.global_basis
func flipped() -> void: model.global_basis = Basis.looking_at(flat(-model.global_basis.z).normalized(), Game.up)
func take_hit(hit: Hit) -> float:
	if dead: return 0.0
	var fw := -model.global_basis.z.normalized()
	if wall > 0.0 and stun <= 0.0 and not state in ["smash", "raise"] and hit.source != "parry" and hit.dir.dot(fw) < -.3 and hit.dir.dot(Game.up) > -.72 and hit.element != "void":
		var strong := hit.source in ["melee", "slam"]; wall -= hit.damage * (3.0 if strong else .8); Audio.play("shield_hit", hit.pos, randf_range(.9, 1.1), -6.0); FX.impact(hit.pos, fw, color); rig.hand[0].z += .12
		rig.off.get_child(0).set_instance_shader_parameter("flash", .8); var w := create_tween(); w.tween_method(func(x: float): if is_instance_valid(rig.off.get_child(0)): rig.off.get_child(0).set_instance_shader_parameter("flash", x), .8, 0.0, .12)
		if wall <= 0.0: _break()
		return hit.damage * .01
	if hit.dir.dot(fw) > .4: hit.damage *= 1.5; hit.weak = true
	return super(hit)
func _break() -> void:
	wall = 0.0; rig.off.visible = false; _solid.erase(rig.off.get_child(0)); var at := rig.off.global_position; FX.sphere(at, color, 3.5, .35); FX.explosion(at, color, 2.0); Audio.play("explode_small", center(), 1.4); Style.add(20.0, "SHIELD BREAK"); stagger(1.2); _cool = 1.5
func parried(p) -> void:
	if wall > 0.0: _break()
	super(p); stun = 2.4
func pose(delta: float) -> void:
	var p := {"l": Vector3(-.05, -.5, -.62), "ow": Vector3.FORWARD, "r": Vector3(.6, -.5, -.05), "w": Vector3(.1, .9, -.4), "lean": .12}; var r := 9.0
	if wall <= 0.0: p.l = Vector3(-.5, -.5, -.4)
	match state:
		"raise": p = {"lean": -.25, "twist": .5, "l": Vector3(-.35, -.45, -.55), "r": Vector3(.5, .75, .2), "w": Vector3(.1, .75, .8)}; r = 10.0
		"smash": p = {"lean": .6, "twist": -.45, "push": .25, "drop": .2, "l": Vector3(-.5, -.5, -.4), "r": Vector3(.15, -.55, -.9), "w": Vector3(0, -.45, -1)}; r = 24.0
		"brace": p = {"lean": .5, "push": -.3, "drop": .3, "l": Vector3(0, -.4, -.5), "r": Vector3(.55, -.3, .4), "w": Vector3(.3, .4, .9)}; r = 11.0
		"bash": p = {"lean": .7, "push": .2, "drop": .2, "l": Vector3(0, -.35, -.8), "r": Vector3(.5, -.4, .4), "w": Vector3(.3, .2, .9)}; r = 20.0
	if stun > 0.0: p = {"lean": -.4, "roll": .25, "l": Vector3(-.9, -.1, -.1), "ow": Vector3(-.8, 0, -.5), "r": Vector3(.8, .1, .1), "w": Vector3(.7, .6, .2)}; r = 16.0
	rig.pose(p, delta, r)
