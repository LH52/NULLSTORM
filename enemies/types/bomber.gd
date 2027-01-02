extends Foe
## BOMB: a round black bomb with legs, a fuse and bad intentions. Runs at you, stops, swells, explodes. Punch it: then it flies into the others and it is your bomb.
const IRON := Color("454c60"); const SHOE := Color("c43a20"); const R := 5.5
var ball: Node3D
var fuse: Node3D
var _fly_t := 0.0
var _swell := 0.0
func _init() -> void: title = "BOMB"; max_hp = 30.0; radius = 1.0; height = 1.15; speed = 15.0; touch_damage = 0.0; credits = 3; color = Color(1.0, 0.35, 0.05); second = Color(1, .9, .3); poise = 2.0
func build() -> void:
	ball = pivot(model, Vector3(0, 1.45, 0))
	part(ball, Kit.painted("bomb_ball", func(k: Kit):
		k.neon(); k.ball(Vector3.ZERO, .76, 6, 10); k.ink(IRON, false, true)
		for j in 3:
			for i in 6:
				var a := (i + .5 * (j % 2)) * TAU / 6; var e := (j - 1) * .78; var d := Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e)); var w: float = .42 if j == 1 else .33; k.ink(IRON.lightened(.06 * (i % 3)), false, true); k.plate([Vector2(-w, -.3), Vector2(w, -.3), Vector2(w * (1.1 if j == 0 else .8), .3), Vector2(-w * (1.1 if j == 0 else .8), .3)], .16, .25, Transform3D(Basis.looking_at(d), d * .82))
				if j == 1 and i != 4: k.spike(d * .85, d * 1.25, .09, 5)
		k.ink(SHOE, false, true); k.arc(.93, .05, .06, 0, TAU, 12, Transform3D(Basis(), Vector3(0, .41, 0)).scaled(Vector3(.84, 1, .84))); k.arc(.93, .05, .06, 0, TAU, 12, Transform3D(Basis(), Vector3(0, -.41, 0)).scaled(Vector3(.84, 1, .84)))
		k.drum(Vector3(0, .9, 0), .3, .26, 8, Basis(Vector3.RIGHT, PI / 2)); k.ink(Color("10131a"), false, true); k.box(Vector3(0, .06, -.9), Vector3(.8, .36, .16), .3); k.eyes(Vector3(.19, .08, -.99), Vector3(.27, .08, .05), .35, SHOE, -.1)))
	fuse = pivot(ball, Vector3(0, 1.02, 0)); part(fuse, Kit.painted("bomb_fuse", func(k: Kit):
		k.ink(Color("3a4054"), false, true); k.drum(Vector3(0, .1, 0), .1, .3, 6, Basis(Vector3.RIGHT, PI / 2)); for i in 3: var a := i * TAU / 3; k.blade([Vector3(cos(a) * .2, 0, sin(a) * .2), Vector3(cos(a) * .3, .28, sin(a) * .3), Vector3(cos(a) * .1, .62, sin(a) * .1)], .07, .5, Vector3(-sin(a), 0, cos(a)), 1.0)
		k.ink(Color(1, .65, .1), false, false, 1.0); k.gem(Vector3(0, .42, 0), Vector3(.13, .24, .13))))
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
