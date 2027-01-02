extends Foe
## NECROMANCER: a floating skeleton in a violet hood with a staff. Lifts the staff and ghouls climb out of the floor. A strong hit breaks the spell. Blinks away when you come close.
const ROBE := Color("46286e"); const TRIM := Color("8e7ab8"); const BONE := Color("c9cede"); const SOUL := Color(.35, 1, .35)
var orb: Node3D
var _cool := 1.5
var _blink := 3.0
var _brood: Array = []
var _spots: Array = []
func _init() -> void: title = "NECROMANCER"; max_hp = 120.0; radius = 1.3; flying = true; speed = 7.0; touch_damage = 0.0; credits = 9; color = Color(.65, .3, 1); second = SOUL; poise = .16
func build() -> void:
	var staff := Kit.painted("necro_staff", func(k: Kit): k.ink(Color("6b4a2c"), true); k.loft([[Vector3(0, 0, .95), .03, .03], [Vector3(.02, 0, .2), .045, .045], [Vector3(-.02, 0, -.6), .045, .045], [Vector3(0, 0, -1.1), .07, .07]], 7); k.ink(BONE); for i in 4: var a := i * PI / 2 + .4; var q := Vector3(cos(a), sin(a), 0); k.blade([Vector3(0, 0, -1.05), Vector3(0, 0, -1.25) + q * .26, Vector3(0, 0, -1.6) + q * .2], .06, .6); k.ink(SOUL, true, false, 1.0); k.orb(Vector3(0, 0, -1.36), Vector3(.17, .17, .17), 8, 11))
	var m := {"weapon": staff, "uarm": Kit.painted("necro_uarm", func(k: Kit): k.ink(ROBE, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -.48), .13, .13)), "farm": Kit.painted("necro_farm", func(k: Kit): k.ink(ROBE, true); k.loft([[Vector3(0, 0, .1), 0, 0], [Vector3(0, 0, 0), .13, .13], [Vector3(0, -.08, -.38), .2, .28]], 11); k.ink(TRIM, false, true); k.arc(.24, .025, .03, 0, TAU, 12, Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(.85, 1, 1)), Vector3(0, -.08, -.38))); k.ink(BONE, true); k.tube_(Vector3(0, 0, -.35), Vector3(0, 0, -.5), .05, .05); for i in 4: k.tube_(Vector3((i - 1.5) * .05, 0, -.5), Vector3((i - 1.5) * .08, -.03, -.68), .022, .016, 0, 6)),
	"pelvis": Kit.painted("necro_pelvis", func(k: Kit):
		k.ink(ROBE, true); k.loft([[Vector3(0, .15, 0), .25, .2], [Vector3(0, -.2, 0), .34, .3], [Vector3(0, -.8, .08), .5, .46], [Vector3(0, -1.35, .2), .62, .58]], 16, 0, Vector3.BACK); k.ink(ROBE.darkened(.3)); for i in 12: var a := i * TAU / 12; var q := Vector3(cos(a) * .6, -1.3, .2 + sin(a) * .56); k.blade([q, q + Vector3(cos(a) * .06, -.3, sin(a) * .06), q + Vector3(cos(a) * .02, -.6 - .25 * (i % 2), sin(a) * .02 + .1)], .17, .15, Vector3(-sin(a), 0, cos(a)).cross(Vector3.UP), 1.0)
		k.ink(TRIM, false, true); k.arc(.28, .04, .05, 0, TAU, 14, Transform3D(Basis().scaled(Vector3(1, 1, .85)), Vector3(0, .08, 0))); k.ink(BONE, true); k.orb(Vector3(0, .05, -.28), Vector3(.1, .11, .07), 6, 8)),
	"chest": Kit.painted("necro_chest", func(k: Kit):
		k.ink(ROBE, true); k.loft([[Vector3(0, -.05, 0), .25, .2], [Vector3(0, .3, 0), .3, .22], [Vector3(0, .55, .02), .36, .25], [Vector3(0, .72, .03), .25, .22]], 12, 0, Vector3.BACK); k.ink(BONE); for i in 4: k.arc(.25 + .02 * i, .02, .025, -PI * .78, -PI * .22, 8, Transform3D(Basis().scaled(Vector3(1, 1, .9)), Vector3(0, .15 + i * .1, 0)))
		k.mirror = true; k.ink(TRIM, false, true); for i in 3: k.blade([Vector3(.24, .7 - i * .1, 0), Vector3(.55, .86 - i * .16, .02), Vector3(.9 - i * .06, 1.1 - i * .36, .1)], .15, .35, Vector3.BACK, 1.0)
		k.mirror = false; k.ink(SOUL, false, false, 1.0); k.gem(Vector3(0, .32, -.18), Vector3(.09, .16, .08))),
	"head": Kit.painted("necro_head", func(k: Kit):
		k.ink(ROBE, true); k.loft([[Vector3(0, -.12, .12), .2, .16], [Vector3(0, .12, .12), .3, .3], [Vector3(0, .34, .14), .22, .26], [Vector3(0, .52, .3), .08, .12], [Vector3(0, .6, .55), 0, 0]], 8, .5, Vector3.BACK)
		k.ink(BONE, false, true); k.loft([[Vector3(0, .34, -.02), .1, .1], [Vector3(0, .24, -.1), .17, .15], [Vector3(0, .1, -.12), .15, .14], [Vector3(0, .0, -.15), .09, .1], [Vector3(0, -.24, -.2), .03, .03]], 8, .5, Vector3.BACK); k.ink(Color("120c1c")); k.mirror = true; k.box(Vector3(.075, .16, -.25), Vector3(.1, .08, .06), .3, Basis(Vector3.BACK, .35)); k.ink(SOUL, false, false, 1.0); k.box(Vector3(.075, .16, -.285), Vector3(.065, .03, .03), .3, Basis(Vector3.BACK, .35))
		k.ink(BONE, false, true); k.horns([Vector3(.15, .3, .0), Vector3(.4, .36, .06), Vector3(.5, .62, .0), Vector3(.38, .9, -.14)], .07); k.mirror = false; for i in 5: var a := (i - 2) * .5; k.blade([Vector3(sin(a) * .17, .32, -cos(a) * .14), Vector3(sin(a) * .25, .52, -cos(a) * .17), Vector3(sin(a) * .24, .82 - absf(a) * .15, -cos(a) * .08)], .05, .4, Vector3.BACK, .9)
		k.ink(SOUL, false, false, 1.0); k.gem(Vector3(0, .36, -.2), Vector3(.04, .07, .03), 4))}
	Rig.make(self, {"s": 1.35, "hip": -.2, "wide": .36}, m); orb = rig.grip
func ai(delta: float) -> void:
	_cool -= delta; _blink -= delta; var d := to_player(); var l := d.length()
	if l < 8.0 and _blink <= 0.0 and state == "move": _away()
	match state:
		"move":
			fly(orbit(26.0, 5.0, .35), speed, delta, 16.0); look(d, delta, 5.0)
			if _cool > 0.0 or l > 55.0: return
			_brood = _brood.filter(func(e): return is_instance_valid(e) and not e.dead)
			if _brood.size() < 3 and Game.enemies.size() < 30 and can_attack(1.0): _mark_graves()
			elif can_attack(1.3): wind("volley", SHOT, .7, .9)
			else: _cool = .3
		"raise":
			fly(center(), 1.0, delta, 30.0); look(d, delta, 5.0); if tick % 10 == 0: for p in _spots: FX.impact(p, Game.up, SOUL)
			if st > due:
				for p in _spots:
					var e: Foe = EnemyDB.make("husk"); e.max_hp *= .6; e.credits = 0; e.position = p; get_parent().add_child(e); e.reset_physics_interpolation(); _brood.append(e); FX.explosion(p, SOUL, 1.5)
				Audio.play("summon", center(), .7); _cool = randf_range(3.5, 5.0); go("move")
		"volley":
			fly(center(), 1.0, delta, 30.0); look(d, delta, 8.0)
			if st > due:          # three seeking skulls of light
				for i in 3: var s := shoot_at(center() + model.global_basis.x * (i - 1) * 4.0 + Game.up * 4.0, 14.0, 9.0, center() + Game.up * 1.6); s.look = "star"; s.size = 1.9; s.color = SOUL; s.homing = 1.5; s.life = 4.0; s.accel = 4.0
				Audio.play("enemy_shoot", center(), .7); _cool = randf_range(1.5, 2.5); go("move")
func _mark_graves() -> void:
	_spots = []; var base := pc + flat(center() - pc).normalized() * 11.0
	for i in 8:
		var q := base + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)); var r := cast(q + Game.up * 3.0, q - Game.up * 14.0)
		if r and r.normal.dot(Game.up) > .7: _spots.append(r.position + Game.up * .1)
		if _spots.size() >= 2: break
	if _spots.is_empty(): _cool = .8; _tokens.erase(self); return
	wind("raise", HELP, 1.5, .6)
	for p in _spots: FX.telegraph_circle(p, 1.8, due, SOUL)
func _away() -> void:
	_blink = 5.0; var from := center(); Debris.ghost(self, .5); Audio.play("teleport", from)
	for i in 6:
		var a := flat(from - pc).normalized().rotated(Game.up, randf_range(-1.6, 1.6)); var q := pc + a * 25.0 + Game.up * randf_range(4, 8)
		if _clear(pc + Game.up * 2.0, q): global_position = q; reset_physics_interpolation(); velocity = Vector3.ZERO; FX.sphere(q, color, 2.5, .3); FX.lightning(from, q, color, .2); return
func on_stagger() -> void: _cool = 2.5
func pose(delta: float) -> void:
	var p := {"r": Vector3(.5, -.3, -.4), "w": Vector3(.05, 1, -.1), "wu": Vector3.BACK, "l": Vector3(-.35, -.45, -.5), "lean": .15}; var r := 8.0
	match state:
		"raise": p = {"lean": -.25, "nod": .2, "r": Vector3(.45, .55, -.35), "w": Vector3(0, 1, -.15), "wu": Vector3.BACK, "l": Vector3(-.6, .6 + .1 * sin(age * 9.0), -.3)}
		"volley": p = {"lean": .1, "twist": -.3, "r": Vector3(.3, -.05, -.8), "w": Vector3(0, .5, -1), "l": Vector3(-.5, -.2, -.2)}; r = 11.0
	if stun > 0.0: p = {"lean": -.5, "roll": .3, "r": Vector3(.8, .1, 0), "w": Vector3(.7, .7, 0), "l": Vector3(-.8, .2, 0)}; r = 18.0
	rig.pose(p, delta, r); model.position.y = sin(age * 1.7) * .15
