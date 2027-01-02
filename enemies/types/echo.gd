extends Foe
## RIVAL: another runner like you, white suit, jet pack, two pistols in the color of your weapon. Moves as you move and returns each shot half a second later. Stop shooting, or outmove yourself.
const SUIT := Color("e8ecf4"); const DARK := Color("2a2f3e")
var _due: Array = []
var _rate := 0.0
var _own := 2.0
var _kick := 0.0
var _at := Vector3.ZERO
func _init() -> void: title = "RIVAL"; max_hp = 95.0; radius = 1.05; flying = true; speed = 24.0; touch_damage = 0.0; credits = 9; color = Color(0.2, 1.0, 1.0); second = Color(1, 1, 1); poise = .35
func build() -> void:
	if is_instance_valid(Game.player) and Game.player.weapon: color = Game.player.weapon.color
	var c := color; var key := c.to_html(); var pistol := Kit.painted("rival_gun" + key, func(k: Kit): k.ink(DARK, false, true); k.box(Vector3(0, .07, -.22), Vector3(.11, .16, .62), .15); k.box(Vector3(0, -.09, .02), Vector3(.08, .22, .12), .15); k.ink(c, false, false, 1.0); k.box(Vector3(0, .17, -.22), Vector3(.05, .04, .5), .2); k.drum(Vector3(0, .07, -.545), .05, .04, 10))
	Rig.make(self, {"s": 1.2, "hip": -.1, "arm": [.46, .48]}, {"weapon": pistol, "left": pistol, "uarm": Rig.uarm(.46, .1, DARK, SUIT), "farm": Rig.farm(.46, .09, DARK, SUIT, true),
	"pelvis": Kit.painted("rival_pelvis" + key, func(k: Kit):
		k.ink(DARK, true); k.orb(Vector3.ZERO, Vector3(.25, .2, .19)); k.ink(c, false, false, .8); k.arc(.25, .03, .03, 0, TAU, 14, Transform3D(Basis().scaled(Vector3(1, 1, .8)), Vector3(0, .11, 0))); k.ink(SUIT, false, true); k.box(Vector3(.3, -.08, 0), Vector3(.1, .28, .2), .2); k.box(Vector3(-.3, -.08, 0), Vector3(.1, .28, .2), .2)
		for q in [[-1.0, -.5, .2, -.95, .45], [1.0, -.42, -.35, -.9, .1]]: var x: float = q[0] * .15; var kn := Vector3(x * 1.2, q[1], q[2]); var an := Vector3(x * 1.3, q[3], q[4]); k.ink(DARK, true); k.tube_(Vector3(x, -.08, 0), kn, .14, .1); k.ink(SUIT, true, true); k.tube_(kn, an, .11, .09); k.orb(kn + Vector3(0, .02, -.06), Vector3(.1, .1, .08), 5, 7); k.box(an + Vector3(0, -.05, -.07), Vector3(.15, .13, .32), .3); k.ink(c, false, false, 1.0); k.spike(an + Vector3(0, -.1, .05), an + Vector3(0, -.45, .12), .07, 6)),
	"chest": Kit.painted("rival_chest" + key, func(k: Kit): k.ink(DARK, true); k.loft([[Vector3(0, -.05, 0), .18, .14], [Vector3(0, .25, 0), .24, .17], [Vector3(0, .55, 0), .3, .19], [Vector3(0, .76, 0), .09, .09]], 12, 0, Vector3.BACK); k.ink(SUIT, false, true); k.loft([[Vector3(0, .2, -.04), .24, .17], [Vector3(0, .4, -.05), .35, .22], [Vector3(0, .62, -.02), .28, .18]], 9, .5, Vector3.BACK); k.ink(c, false, false, 1.0); k.plate([Vector2(0, .5), Vector2(.09, .36), Vector2(0, .3), Vector2(-.09, .36)], .04, .2, Transform3D(Basis(), Vector3(0, 0, -.285))); k.mirror = true; k.ink(SUIT, true, true); k.orb(Vector3(.4, .6, 0), Vector3(.16, .14, .17), 6, 9); k.ink(DARK, false, true); k.drum(Vector3(.15, .42, .28), .12, .5, 10, Basis(Vector3.RIGHT, PI / 2)); k.ink(c, false, false, 1.0); k.spike(Vector3(.15, .17, .28), Vector3(.15, -.25, .34), .09, 7)),
	"head": Kit.painted("rival_head" + key, func(k: Kit): k.ink(SUIT, true, true); k.orb(Vector3(0, .14, .02), Vector3(.2, .22, .23), 9, 13); k.ink(Color("10131a"), true); k.orb(Vector3(0, .13, -.07), Vector3(.17, .15, .17), 8, 12); k.ink(c, true, false, .9); k.box(Vector3(0, .15, -.225), Vector3(.25, .05, .05), .3); k.ink(SUIT, false, true); k.mirror = true; k.blade([Vector3(.17, .2, .0), Vector3(.27, .36, .16), Vector3(.24, .5, .46)], .08, .3, Vector3.BACK); k.mirror = false; k.neon(); k.blade([Vector3(0, .33, -.1), Vector3(0, .46, .12), Vector3(0, .44, .48)], .08, .3, Vector3.RIGHT))})
	Events.weapon_fired.connect(_copied)
func _copied(w, _alt: bool) -> void:
	if not active or dead or _due.size() > 5 or _rate > 0.0: return
	_rate = .24; _due.append([age + .5, P.center() if P else center(), w.color])
func ai(delta: float) -> void:
	_rate -= delta; _own -= delta; var d := to_player(); var l := d.length(); var n := d / maxf(l, .1); var f := flat(d).normalized(); var side := f.cross(Game.up)
	# your velocity in the mirror between you two
	var v := pv - 2.0 * f * pv.dot(f); var fix := Vector3.ZERO
	if l < 11.0: fix -= f * (11.0 - l) * 2.5
	elif l > 30.0: fix += f * (l - 30.0) * 1.5
	fix += Game.up * ((d.dot(Game.up) + sin(age * .9 + _slot) * 2.0) * 1.2); if pv.length() < 3.0: fix += side * sin(age * 1.4 + _slot) * 9.0
	var goal := center() + (v + fix).limit_length(speed * 1.5) * .5; fly(goal, (v + fix).length(), delta, 90.0); look(n, delta, 14.0)
	if state != "shoot": heat(.6 if _due else 0.0)
	_at = pc
	while _due and _due[0][0] <= age:
		var q: Array = _due.pop_front()
		if sees(): _fire(q[1], q[2], 1); _own = 2.2
	if state == "shoot":
		if st > due: go("move"); _own = 2.6; _fire(lead(30.0, .5), color, 3)
	elif _own <= 0.0 and sees() and l < 60.0 and can_attack(1.0): wind("shoot", SHOT, .6, 1.3)
func _fire(at: Vector3, c: Color, n: int) -> void:
	var from := rig.muzzle(.6); _kick = 1.0
	for s in fan((at - from).normalized(), n, .09, 30.0, 8.0, from): s.look = "bolt"; s.color = c; s.size = 1.3
	FX.muzzle(from, c, (at - from).normalized()); Audio.play("enemy_shoot", from, 1.5)
func pose(delta: float) -> void:
	_kick = maxf(0.0, _kick - delta * 7.0); var b := model.global_basis.orthonormalized(); var v := (b.inverse() * (_at - center())).normalized(); var side := velocity.dot(b.x); var fw := velocity.dot(-b.z)
	var p := {"lean": clampf(fw * .03, -.3, .6), "roll": clampf(-side * .03, -.5, .5), "r": Vector3(.25, -.05, -.05) + v * (.75 - _kick * .2), "w": v, "l": Vector3(-.25, -.05, -.05) + v * .75, "ow": v}; var r := 14.0
	if state != "shoot" and _due.is_empty() and _kick <= 0.0: p.r = Vector3(.5, -.5, -.3); p.w = Vector3(.1, -.3, -1); p.l = Vector3(-.5, -.5, -.3); p.ow = Vector3(-.1, -.3, -1)
	if stun > 0.0: p = {"lean": -.5, "roll": .4, "r": Vector3(.8, .2, 0), "w": Vector3(.5, .8, 0), "l": Vector3(-.8, 0, 0), "ow": Vector3(-.6, .6, 0)}
	rig.pose(p, delta, r); model.position.y = sin(age * 2.0) * .1
