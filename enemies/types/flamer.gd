extends Foe
## PYRO: a yellow fire suit with two tanks. His flame reaches ten meters and follows you slowly: run sideways or get behind him. Shoot the tanks on his back.
const SUIT := Color("8a6a1c"); const DARK := Color("2e2c34"); const TANK := Color("c0401e")
var _cool := 1.0
var _dir := Vector3.FORWARD
var _next := 0.0
func _init() -> void: title = "PYRO"; max_hp = 90.0; radius = 1.0; height = 1.35; speed = 7.5; touch_damage = 0.0; credits = 6; color = Color(1, .7, .1); poise = .4; knock_resist = .3
func build() -> void:
	var thrower := Kit.painted("flamethrower", func(k: Kit):
		k.ink(Color("4a4f58"), false, true); k.box(Vector3(0, 0, -.1), Vector3(.13, .17, .5), .2); k.drum(Vector3(0, .02, -.7), .05, .8, 9); k.loft([[Vector3(0, .02, -1.05), .06, .06], [Vector3(0, .02, -1.3), .14, .14]], 10); k.ink(TANK, false, true); k.drum(Vector3(0, -.13, -.5), .08, .42, 9); k.ink(Color(1, .5, .05), true, false, 1.0); k.orb(Vector3(0, .02, -1.32), Vector3(.07, .07, .07), 5, 7))
	var m := {"uarm": Rig.uarm(.46, .13, SUIT), "farm": Rig.farm(.46, .12, SUIT, DARK), "thigh": Rig.thigh(.5, .16, SUIT), "shin": Rig.shin(.54, .14, SUIT, DARK), "weapon": thrower,
	"pelvis": Kit.painted("pyro_pelvis", func(k: Kit): k.ink(SUIT, true); k.orb(Vector3.ZERO, Vector3(.31, .22, .26)); k.ink(DARK); k.arc(.3, .05, .05, 0, TAU, 12, Transform3D(Basis().scaled(Vector3(1, 1, .85)), Vector3(0, .12, 0)))),
	"chest": Kit.painted("pyro_chest", func(k: Kit):
		k.ink(SUIT, true); k.loft([[Vector3(0, -.05, 0), .28, .24], [Vector3(0, .25, 0), .34, .28], [Vector3(0, .55, 0), .36, .26], [Vector3(0, .72, 0), .2, .18]], 12, 0, Vector3.BACK); k.ink(DARK, false, true); k.loft([[Vector3(0, .12, -.08), .28, .2], [Vector3(0, .4, -.1), .36, .24], [Vector3(0, .64, -.04), .24, .18]], 6, .5, Vector3.BACK); k.core(Vector3(0, .38, -.33), .11); k.mirror = true; k.ink(TANK, true, true); k.tube_(Vector3(.19, .05, .42), Vector3(.19, .78, .42), .18, .18, 0, 11, Vector3.BACK)
		k.smooth = false; k.neon(); for i in 3: k.arc(.185, .02, .03, 0, TAU, 10, Transform3D(Basis(), Vector3(.19, .22 + i * .2, .42)))
		k.ink(SUIT, false, true); k.loft([[Vector3(.3, .74, 0), .1, .18], [Vector3(.46, .7, 0), .18, .26], [Vector3(.56, .46, 0), .08, .16]], 6, .5, Vector3.BACK); k.ink(Color("4a4f58"), false, true); k.drum(Vector3(.19, .98, .42), .06, .1, 8, Basis(Vector3.RIGHT, PI / 2))),
	"head": Kit.painted("pyro_head", func(k: Kit):
		k.ink(DARK, true); k.loft([[Vector3(0, -.14, .03), .17, .17], [Vector3(0, .05, .02), .23, .23], [Vector3(0, .26, .03), .2, .22], [Vector3(0, .38, .08), .09, .1]], 8, .5, Vector3.BACK); k.ink(SUIT, false, true); k.loft([[Vector3(0, .42, .18), .03, .04], [Vector3(0, .38, .0), .14, .08], [Vector3(0, .26, -.17), .18, .06], [Vector3(0, .2, -.24), .13, .03]], 6, .5)
		k.ink(Color("3a4054"), false, true); k.loft([[Vector3(0, .0, -.14), .13, .12], [Vector3(0, -.04, -.26), .1, .1]], 6, .5); k.drum(Vector3(0, -.06, -.32), .085, .12, 8); k.neon(); k.drum(Vector3(0, -.06, -.385), .05, .02, 8); k.ink(Color("3a4054"), false, true); k.mirror = true; k.drum(Vector3(.16, -.08, -.2), .07, .2, 8, Basis(Vector3.UP, -.8)); k.drum(Vector3(.1, .12, -.2), .085, .1, 8, Basis(Vector3.UP, -.25))
		k.neon(); k.drum(Vector3(.11, .12, -.255), .06, .03, 8, Basis(Vector3.UP, -.25)))}
	Rig.make(self, {"s": 1.12, "hip": .98, "gap": .2, "stance": .14, "wide": .4, "arm": [.46, .48], "leg": [.5, .54]}, m)
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			walk(flat(d).normalized() * speed * (1.0 if l > 6.5 else 0.0), delta); look(d, delta, 6.0)
			if _cool <= 0.0 and l < 9.5 and is_on_floor() and can_attack(1.5): wind("light", DODGE, .65, 1.1)
		"light":
			steer(Vector3.ZERO, delta, 50.0); look(d, delta, 6.0); _dir = -model.global_basis.z.normalized()
			if tick % 4 == 0: FX.trail_puff(rig.muzzle(1.45), Color(1, .5, .1), .4)
			if st > due: go("burn"); heat(.3); _next = 0.0
		"burn":
			walk(flat(d).normalized() * 3.0, delta); var want := d.normalized(); _dir = _dir.slerp(want, minf(1.0, 1.5 * delta / maxf(_dir.angle_to(want), .01))).normalized() if _dir.dot(want) > -.95 else _dir; look(_dir, delta, 20.0); _next -= delta
			if _next <= 0.0:
				_next = .055; var m := rig.muzzle(1.45); var s := shoot_at(m + _dir * 10.0 + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * .9, 21.0, 4.0, m); s.look = "orb"; s.trail = false; s.life = .5 / Game.pace.shot; s.size = .9; s.radius = .5; s.color = Color(1, randf_range(.25, .6), .04); s.parryable = false; s.on_tick = func(x: Shot, _q: float): x.size = .9 + x.age * 6.5
				if tick % 3 == 0: Audio.play("enemy_shoot", m, .45, -7.0)
			if st > 2.0: go("rest"); heat(0.0)
		"rest":
			steer(Vector3.ZERO, delta, 30.0)
			if st > .8: _cool = randf_range(1.2, 2.2); go("move")
func take_hit(hit: Hit) -> float:
	if hit.dir.dot(-model.global_basis.z.normalized()) > .35: hit.damage *= 2.0; hit.weak = true
	return super(hit)
func on_death(hit: Hit) -> void:
	var at := center(); var boom := func() -> void:
		if not Game.playing(): return
		FX.explosion(at, Color(1, .5, .1), 5.0); Audio.play("explode_small", at); var h := Hit.make(60.0 * Game.enemy_hp_mult(), "world", at); h.knock = 24.0; h.depth = 1; h.element = "fire"; h.can_crit = false; Combat.blast(at, 5.5, h)
	if hit != null and hit.weak: boom.call_deferred()
func pose(delta: float) -> void:
	var p := {"r": Vector3(.34, -.5, -.3), "w": Vector3(-.15, -.3, -1), "two": .55}; var r := 8.0
	if state in ["light", "burn"]: p = {"lean": -.1, "drop": .15, "push": .05, "twist": .25, "r": Vector3(.3, -.42, -.35), "w": (model.global_basis.inverse() * _dir).normalized(), "two": .55}; r = 12.0
	elif state == "rest": p = {"lean": .35, "nod": .2, "r": Vector3(.3, -.75, -.3), "w": Vector3(0, -.8, -1), "two": .5}
	if stun > 0.0: p = {"lean": -.4, "roll": .2, "r": Vector3(.8, .1, 0), "w": Vector3(.2, .9, -.3), "l": Vector3(-.8, .1, 0)}; r = 18.0
	rig.pose(p, delta, r)
