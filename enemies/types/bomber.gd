extends Foe
## Rolls at you, opens, explodes. Punch it into the others: then it is your bomb.
var roll: Node3D
var petals: Array[Node3D] = []
var _open := 0.0
var _thrown := 0.0
var _beep := 0.0
const R := 5.5
func _init() -> void: title = "BOMBER"; max_hp = 30.0; radius = 1.0; height = 1.0; speed = 18.0; touch_damage = 0.0; credits = 3; color = Color(1.0, 0.25, 0.05); second = Color(1, .9, .3); poise = 2.0
func build() -> void:
	roll = pivot(model, Vector3(0, 1, 0))
	part(roll, Kit.made("bomber_core", func(k: Kit): k.paint(1, 0, 1, .5); k.ball(Vector3.ZERO, .56, 5, 9); k.paint(0, 1); for i in 4: k.arc(.62, .05, .05, 0, TAU, 14, Transform3D(Basis(Vector3(0, 0, 1), i * PI / 4), Vector3.ZERO))))
	halo(roll, Vector3.ZERO, 2.4)
	for i in 8:       # shell of eight plates with a horn each
		var b := Basis(Vector3.UP, (i % 4) * PI / 2 + (PI / 4 if i < 4 else 0.0)) * Basis(Vector3.RIGHT, .62 if i < 4 else -.62); var a := pivot(roll); a.basis = b; petals.append(a)
		part(a, Kit.made("bomber_petal", func(k: Kit):
			k.plate([Vector2(-.5, -.42), Vector2(-.62, .1), Vector2(-.3, .55), Vector2(.3, .55), Vector2(.62, .1), Vector2(.5, -.42)], .24, .28, Transform3D(Basis(), Vector3(0, 0, -.84)))
			k.paint(.7, 1); k.loops = false; k.loft([[Vector3(0, .05, -.92), .13, .13], [Vector3(0, .05, -1.28), 0, 0]], 4)))
func ai(delta: float) -> void:
	var d := to_player(); var l := d.length(); _beep -= delta * (1.0 + 20.0 / (l + 2.0))
	if _beep <= 0.0 and state == "move": _beep = 1.0; _heat = 0.0; heat(.9 if l < 25 else .4)
	elif state == "move" and lights > 0.0: heat(maxf(0.0, lights - delta * 4.0))
	match state:
		"move":
			walk((flat(d).normalized() + flat(d).normalized().cross(Game.up) * sin(age * 1.6 + _slot) * .45).normalized() * minf(speed, 7.0 + st * 5.0), delta, 30.0)
			if l < 6.5 or (l < 11.0 and d.dot(Game.up) > 3.0 and is_on_floor()):
				go("arm"); Audio.play("enemy_charge", center(), 1.8); FX.telegraph_circle(global_position + flat(pv) * .2, R, .6, color)
				velocity = flat(d + pv * .3).limit_length(9.0) * 1.3 + Game.up * clampf(8.0 + d.dot(Game.up) * 1.5, 8.0, 20.0)
		"arm":
			moving = Vector3.ZERO; heat(minf(1.0, .3 + st * 1.4))
			if st > .62: explode(false)
		"thrown":
			_thrown += delta; moving = velocity; heat(1.0); velocity += Game.up * Game.GRAVITY * delta * .6
			var hitting := is_on_wall() or _thrown > 1.5 or (_thrown > .25 and is_on_floor())
			for e in Game.enemies:
				if e != self and is_instance_valid(e) and not e.dead and e.center().distance_to(center()) < e.radius + 1.7: hitting = true
			if hitting: explode(true)
func take_hit(hit: Hit) -> float:
	if not dead and state != "thrown" and hit.source in ["melee", "slam", "parry"]:
		go("thrown"); _thrown = 0.0; var t = Combat.nearest_enemy(center() + hit.dir * 14.0, 16.0, [self]); var w: Vector3 = (t.center() - center()).normalized() if t else hit.dir
		velocity = w * 42.0 + Game.up * 3.0; push = Vector3.ZERO; _flash = 1.0; FX.ring(center(), second, 3.0, .25, w); Audio.play("shield_hit", center(), .8); return 1.0
	return super(hit)
func explode(mine: bool) -> void:
	if dead: return
	if mine: state = "thrown"
	die(Hit.make(0.0, "melee" if mine else "world", center(), Vector3.UP))
func on_death(hit: Hit) -> void:
	var mine := state == "thrown" or (hit != null and hit.depth == 0 and not hit.source in ["", "world", "enemy"])
	_boom.bind(center(), color, mine, state == "thrown", hurt_mult(), get_tree()).call_deferred()
static func _boom(at: Vector3, c: Color, mine: bool, thrown: bool, mult: float, tree: SceneTree) -> void:
	await tree.create_timer(.06, false).timeout                # so chains ripple instead of happening at once
	if not Game.playing(): return
	FX.explosion(at, c, R); FX.shake(.5, at); Audio.play("explode_big" if thrown else "explode_small", at)
	var h := Hit.make((110.0 if thrown else 60.0) * Game.enemy_hp_mult(), "melee" if thrown else "world", at); h.knock = 22.0; h.depth = 1; h.can_crit = false; h.element = "fire"; Combat.blast(at, R + (2.5 if thrown else 0.0), h)
	if is_instance_valid(Game.player) and not thrown and Game.player.center().distance_to(at) < R * (.6 if mine else 1.0): Game.player.hurt(20.0 * mult, at, "BOMBER"); Game.player.impulse((Game.player.center() - at).normalized() * 14.0)
func pose(delta: float) -> void:
	var v := flat(velocity); var s := v.length()
	if s > .3 and state != "arm": roll.global_rotate(Game.up.cross(v / s).normalized(), s / 1.0 * delta)
	_open = lerpf(_open, 1.0 if state == "arm" or stun > 0.0 else 0.0, 1.0 - exp(-delta * 12.0))
	for p in petals: p.get_child(0).position.z = -_open * .55; p.get_child(0).rotation.x = _open * .5
	if state == "arm": roll.scale = Vector3.ONE * (1.0 + st * .35 + sin(age * 60.0) * .04)
