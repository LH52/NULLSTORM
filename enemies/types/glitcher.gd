extends Foe
## SHADOW: a ninja in black with a red scarf and two swords. Throws a bubble in which everything of yours is slow, disappears in smoke and comes out behind you. You hear it: turn around and punch. Kill it: you get the stolen time.
const SUIT := Color("23243a"); const SASH := Color("e0263c"); const STEEL := Color("ff5a6a")
var _cool := 2.0
var _hopt := 2.0
var _zone := 0.0
func _init() -> void: title = "SHADOW"; max_hp = 85.0; radius = .95; height = 1.25; speed = 11.0; touch_damage = 0.0; credits = 9; color = Color(1, .25, .35); second = Color(.5, .85, 1); poise = .3; climbs = 12.0
static func blade() -> Mesh: return Kit.painted("katana", func(k: Kit): k.ink(SASH); k.drum(Vector3(0, 0, .12), .04, .34, 8); k.ink(Color("e0b040"), false, true); k.drum(Vector3(0, 0, -.07), .1, .04, 10); k.ink(Color("2a3044"), false, true); k.blade([Vector3(0, -.03, -.1), Vector3(0, -.01, -.7), Vector3(0, .1, -1.4)], .03, 2.6, Vector3.UP, 1.0); k.neon(); k.blade([Vector3(0, .05, -.1), Vector3(0, .07, -.7), Vector3(0, .17, -1.5)], .018, 2.2, Vector3.UP, 1.0))
func build() -> void:
	var m := {"weapon": blade(), "left": blade(), "uarm": Rig.uarm(.46, .09, SUIT), "farm": Rig.farm(.46, .085, SUIT, SASH), "thigh": Rig.thigh(.56, .13, SUIT), "shin": Rig.shin(.6, .1, SUIT, SASH),
	"pelvis": Kit.painted("ninja_pelvis", func(k: Kit): k.ink(SUIT, true); k.orb(Vector3.ZERO, Vector3(.24, .2, .19)); k.ink(SASH, true); k.arc(.235, .045, .08, 0, TAU, 14, Transform3D(Basis().scaled(Vector3(1, 1, .82)), Vector3(0, .12, 0))); k.ink(SASH); k.blade([Vector3(.16, .08, -.17), Vector3(.22, -.25, -.22), Vector3(.2, -.6, -.15)], .08, .15, Vector3.BACK, 1.0)),
	"chest": Kit.painted("ninja_chest", func(k: Kit): k.ink(SUIT, true); k.loft([[Vector3(0, -.05, 0), .18, .14], [Vector3(0, .25, 0), .25, .18], [Vector3(0, .52, 0), .33, .2], [Vector3(0, .68, 0), .18, .14], [Vector3(0, .78, 0), .09, .09]], 12, 0, Vector3.BACK); k.ink(SUIT.lightened(.22), false, true); k.loft([[Vector3(0, .2, -.05), .2, .14], [Vector3(0, .42, -.06), .31, .18], [Vector3(0, .62, -.03), .24, .14]], 6, .5, Vector3.BACK); k.neon(); k.box(Vector3(.0, .4, -.225), Vector3(.03, .36, .03), .2, Basis(Vector3.BACK, .6)); k.box(Vector3(.0, .4, -.225), Vector3(.03, .36, .03), .2, Basis(Vector3.BACK, -.6)); k.ink(SASH, true); k.arc(.15, .07, .08, 0, TAU, 12, Transform3D(Basis(), Vector3(0, .72, 0))); k.ink(Color("40302a")); k.mirror = true; k.drum(Vector3(.14, .55, .2), .05, .9, 8, Basis(Vector3.BACK, -.6) * Basis(Vector3.RIGHT, PI / 2))),
	"head": Kit.painted("ninja_head", func(k: Kit):
		k.ink(SUIT, true); k.loft([[Vector3(0, -.1, .02), .1, .1], [Vector3(0, .05, 0), .17, .17], [Vector3(0, .24, .02), .18, .19], [Vector3(0, .36, .06), .08, .1]], 8, .5, Vector3.BACK); k.ink(Color("c9cede"), false, true); k.loft([[Vector3(0, .3, -.13), .1, .03], [Vector3(0, .15, -.19), .14, .05], [Vector3(0, .0, -.18), .09, .04], [Vector3(0, -.1, -.14), .02, .02]], 6, .5, Vector3.BACK)
		k.neon(); k.box(Vector3(.0, .2, -.245), Vector3(.025, .18, .03), .2); k.eyes(Vector3(.07, .14, -.235), Vector3(.1, .03, .04), .45, Color("c9cede")); k.ink(SASH, false, true); k.horns([Vector3(.1, .32, -.08), Vector3(.2, .46, -.08), Vector3(.18, .64, -.16)], .04))}
	Rig.make(self, {"s": 1.08, "hip": 1.1, "leg": [.56, .6], "stride": .7, "time": .1, "lift": .35}, m)
	for i in 2: var c := Cord.make(self, Vector3(.06 - .12 * i, 2.0, .15), Vector3(.1 - .2 * i, .1, 1), 1.9, .09, .0, 0.0); c.wave = .3; c.node.set_instance_shader_parameter("tint", SASH)
func ai(delta: float) -> void:
	_cool -= delta; _hopt -= delta; _zone -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			walk((flat(d).cross(Game.up).normalized() * _side + flat(d).normalized() * clampf((l - 15.0) / 6.0, -1.0, 1.0)).limit_length(1.0) * speed, delta); look(d, delta, 12.0)
			if _hopt <= 0.0 and is_on_floor(): _hopt = randf_range(2.0, 3.5); _side = -_side; _jump(global_position + flat(d).cross(Game.up).normalized() * _side * 7.0)
			if _cool <= 0.0 and l < 45.0 and is_on_floor() and can_attack(1.5):
				if _zone <= 0.0: wind("freeze", SHOT, .6, 1.5)
				else: wind("vanish", PARRY, .4, 1.6); parry_open = false
		"freeze":
			walk(Vector3.ZERO, delta); look(d, delta, 12.0)
			if st > due:
				var at := pc + pv * .5; _zone = 7.0; Hazard.make("time", at, self, {"reach": 7.0, "delay": .8, "life": 4.0, "color": Color(.55, .8, 1)}); FX.lightning(center(), at, second, .3); Audio.play("teleport", at, .5); _cool = 1.0; go("move")
		"vanish":                         # away, smoke behind you, then the cut
			walk(Vector3.ZERO, delta)
			if st > due: var back := -flat(P.aim_dir()).normalized() if P else Vector3.BACK; _jump(pc + back * 5.0 - Game.up * .9, true); look(to_player(), 1.0, 99.0); wind("ready", PARRY, .55, 2.0)
		"ready":
			velocity = Vector3.ZERO if not is_on_floor() else velocity * .8; look(d, delta, 20.0)
			if st > due: go("slash"); parry_open = true; heat(1.0); velocity = d.normalized() * 28.0; Audio.play("blade", center(), 1.3)
		"slash":
			moving = velocity
			if strike(16.0, 2.6): parry_open = false
			if st > .25: parry_open = false; heat(0.0); steer(Vector3.ZERO, delta, 60.0)
			if st > 1.0: _cool = randf_range(1.6, 2.6); go("move")
func _jump(to: Vector3, close := false) -> void:
	var r := cast(pc if close else center(), to + Game.up); if r: to = r.position + r.normal * 1.2 - Game.up
	var g := cast(to + Game.up * 2.0, to - Game.up * (3.0 if close else 9.0))
	if g: to = g.position + Game.up * .05
	elif not close: return
	_smoke(); global_position = to; reset_physics_interpolation(); velocity = Vector3.ZERO; _smoke(); for l in legs: l._set = false
	Audio.play("teleport", to, randf_range(1.2, 1.6), 0.0 if close else -6.0)
func _smoke() -> void: FX.sphere(center(), Color(.35, .3, .5), 2.0, .3); Debris.ghost(self, .25); for i in 4: FX.trail_puff(center() + Vector3(randf() - .5, randf() - .5, randf() - .5) * 1.5, Color(.5, .45, .7), .9)
func on_death(_h: Hit) -> void:
	if P: P.focus = minf(P.stats.v("focus_max"), P.focus + .4); Style.add(15.0, "TIME RECLAIMED")
func pose(delta: float) -> void:
	var p := {"lean": .35, "drop": .12, "r": Vector3(.5, -.6, .3), "w": Vector3(.3, -.1, .9), "l": Vector3(-.5, -.6, .3), "ow": Vector3(-.3, -.1, .9)}; var r := 11.0
	match state:
		"freeze": p = {"twist": .5, "lean": -.1, "r": Vector3(.6, .1, .3), "w": Vector3(.2, .9, .3), "l": Vector3(-.1, .1, -.9), "ow": Vector3(0, 1, 0)}
		"vanish": p = {"drop": .3, "lean": .2, "r": Vector3(-.15, .05, -.45), "w": Vector3(-.5, 1, 0), "l": Vector3(.15, .05, -.45), "ow": Vector3(.5, 1, 0)}
		"ready": p = {"drop": .2, "lean": .1, "r": Vector3(.6, .5, .3), "w": Vector3(.3, .8, .7), "l": Vector3(-.6, .5, .3), "ow": Vector3(-.3, .8, .7)}; r = 20.0
		"slash": p = {"lean": .6, "push": .2, "r": Vector3(-.3, -.5, -.7), "w": Vector3(-.8, -.3, -.5), "l": Vector3(.3, -.5, -.7), "ow": Vector3(.8, -.3, -.5)}; r = 30.0
	if stun > 0.0: p = {"lean": -.5, "roll": .25, "r": Vector3(.8, .1, 0), "w": Vector3(.6, .5, .3), "l": Vector3(-.8, -.1, 0), "ow": Vector3(-.6, -.5, 0)}; r = 18.0
	rig.pose(p, delta, r)
