extends Foe
## BOMB: a round black bomb with legs, a fuse and bad intentions. Runs at you, stops, swells, explodes. Punch it: then it flies into the others and it is your bomb.
const IRON := Color("2b2f3b"); const SHOE := Color("e8402a"); const R := 5.5
var ball: Node3D
var fuse: Node3D
var _fly_t := 0.0
var _swell := 0.0
func _init() -> void: title = "BOMB"; max_hp = 30.0; radius = 1.0; height = 1.15; speed = 15.0; touch_damage = 0.0; credits = 3; color = Color(1.0, 0.35, 0.05); second = Color(1, .9, .3); poise = 2.0
func build() -> void:
	ball = pivot(model, Vector3(0, 1.45, 0))
	part(ball, Kit.painted("bomb_ball", func(k: Kit):
		k.ink(IRON, true, true); k.orb(Vector3.ZERO, Vector3(.88, .88, .88), 12, 18); k.smooth = false; k.ink(Color("59616e"), false, true); k.drum(Vector3(0, .9, 0), .28, .26, 12, Basis(Vector3.RIGHT, PI / 2)); k.ink(SHOE, false, true); k.arc(.885, .03, .09, 0, TAU, 24, Transform3D(Basis(), Vector3(0, -.32, 0)).scaled(Vector3(.95, 1, .95)))
		k.mirror = true; k.ink(Color(1, .96, .85), true, false, .55); k.orb(Vector3(.3, .2, -.76), Vector3(.19, .24, .14), 8, 10); k.ink(Color("14060a"), true); k.orb(Vector3(.25, .17, -.89), Vector3(.075, .1, .04), 6, 8); k.ink(SHOE); k.box(Vector3(.31, .47, -.76), Vector3(.46, .11, .16), .25, Basis(Vector3.BACK, .42))
		k.mirror = false; k.ink(Color("14060a")); k.box(Vector3(0, -.19, -.84), Vector3(.62, .2, .1), .25); k.ink(Color("fff3e0")); for i in 5: k.box(Vector3(-.23 + i * .115, -.15, -.895), Vector3(.095, .1, .04), .2)))
	fuse = pivot(ball, Vector3(0, 1.02, 0)); part(fuse, Kit.painted("bomb_fuse", func(k: Kit): k.ink(Color("d9c08a"), true); k.tube_(Vector3.ZERO, Vector3(.08, .28, .1), .05, .05); k.tube_(Vector3(.08, .28, .1), Vector3(.25, .45, .2), .05, .045); k.ink(Color(1, .65, .1), true, false, 1.0); k.orb(Vector3(.28, .49, .22), Vector3(.11, .11, .11), 5, 7); for i in 6: var a := i * TAU / 6; k.spike(Vector3(.28, .49, .22), Vector3(.28 + cos(a) * .3, .49 + sin(a) * .3, .22), .04, 4)))
	for s in [-1.0, 1.0]: var l := Leg.own(self, Vector3(.36 * s, .85, 0), Vector3(.42 * s, 0, 0), .42, .46, Rig.thigh(.42, .11, IRON), Rig.shin(.46, .12, IRON, SHOE), Vector3(.2 * s, 0, -1)); l.group = 0 if s < 0 else 1; l.stride = .55; l.time = .08; l.lift = .35
func ai(delta: float) -> void:
	var d := to_player(); var l := d.length()
	match state:
		"move":
			walk((flat(d).normalized() + flat(d).normalized().cross(Game.up) * sin(age * 1.6 + _slot) * .45).normalized() * minf(speed, 7.0 + st * 4.0), delta, 30.0); look(d, delta, 9.0)
			if tick % 8 == 0: FX.trail_puff(fuse.to_global(Vector3(.28, .5, .22)), Color(1, .6, .1), .25)
			if l < 6.5 or (l < 11.0 and d.dot(Game.up) > 3.0 and is_on_floor()):
				wind("arm", DODGE, .75, 1.6); FX.telegraph_circle(global_position + flat(pv) * .2, R, due, WARN[DODGE]); velocity = flat(d + pv * .3).limit_length(7.0) * 1.2 + Game.up * clampf(7.0 + d.dot(Game.up) * 1.5, 7.0, 20.0)
		"arm":
			moving = Vector3.ZERO; look(d, delta, 9.0); steer(Vector3.ZERO, delta, 14.0)
			if st > due: explode(false)
		"thrown":
			_fly_t += delta; moving = velocity; heat(1.0); velocity += Game.up * Game.GRAVITY * delta * .6
			var hitting := is_on_wall() or _fly_t > 1.5 or (_fly_t > .25 and is_on_floor())
			for e in Game.enemies:
				if e != self and is_instance_valid(e) and not e.dead and e.center().distance_to(center()) < e.radius + 1.7: hitting = true
			if hitting: explode(true)
func take_hit(hit: Hit) -> float:
	if not dead and state != "thrown" and hit.source in ["melee", "slam", "parry"]:
		go("thrown"); _fly_t = 0.0; var t = Combat.nearest_enemy(center() + hit.dir * 14.0, 16.0, [self]); var w: Vector3 = (t.center() - center()).normalized() if t else hit.dir
		velocity = w * 42.0 + Game.up * 3.0; push = Vector3.ZERO; _flash = 1.0; FX.ring(center(), second, 3.0, .25, w); Audio.play("shield_hit", center(), .8); return 1.0
	return super(hit)
func explode(mine: bool) -> void:
	if dead: return
	if mine: state = "thrown"
	die(Hit.make(0.0, "melee" if mine else "world", center(), Vector3.UP))
func on_death(hit: Hit) -> void:
	var mine := state == "thrown" or (hit != null and hit.depth == 0 and not hit.source in ["", "world", "enemy"])
	_boom.bind(center(), color, mine, state == "thrown", hurt_mult(), get_tree()).call_deferred()
static func _boom(at: Vector3, c: Color, mine: bool, far: bool, mult: float, tree: SceneTree) -> void:
	await tree.create_timer(.06, false).timeout                # so chains ripple instead of happening at once
	if not Game.playing(): return
	FX.explosion(at, c, R); FX.shake(.5, at); Audio.play("explode_big" if far else "explode_small", at)
	var h := Hit.make((110.0 if far else 60.0) * Game.enemy_hp_mult(), "melee" if far else "world", at); h.knock = 26.0; h.depth = 1; h.can_crit = false; h.element = "fire"; Combat.blast(at, R + (2.5 if far else 0.0), h)
	if is_instance_valid(Game.player) and not far and Game.player.center().distance_to(at) < R * (.6 if mine else 1.0): Game.player.hurt(20.0 * mult, at, "BOMB")
func pose(delta: float) -> void:
	var k := 1.0 - exp(-delta * 12.0); var run := clampf(flat(velocity).length() / speed, 0, 1); _swell = lerpf(_swell, clampf(st / due, 0, 1) if state == "arm" and due > 0.0 else 0.0, k)
	ball.scale = Vector3.ONE * (1.0 + _swell * .4 + _swell * sin(age * 55.0) * .05); ball.position.y = 1.45 + absf(sin(age * 11.0)) * .14 * run + _swell * .3; fuse.scale = Vector3(1, 1.0 - _swell * .75, 1) * (1.0 + sin(age * 40.0) * .08)
	if state == "thrown": ball.rotation.x -= delta * 18.0
	else: ball.rotation = Vector3(-.18 * run + (.5 if stun > 0.0 else 0.0), 0, sin(age * 11.0) * .12 * run)
