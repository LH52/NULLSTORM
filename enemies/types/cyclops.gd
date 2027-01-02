extends Foe
## OGRE: five meters of one-eyed green anger with a tree trunk. Lifts the club, a red circle shows where it falls, the floor shakes. Far away he tears out a rock and throws it. The eye is soft.
const SKIN := Color("4a6a48"); const DARK := Color("2c4038"); const HIDE := Color("3a3040"); const WOOD := Color("4a4458")
var _cool := 1.5
var _at := Vector3.ZERO
var rock: MeshInstance3D
func _init() -> void: title = "OGRE"; max_hp = 420.0; radius = 1.9; height = 2.9; speed = 7.0; touch_damage = 0.0; credits = 18; color = Color(.6, 1, .35); second = Color(1, .9, .3); knock_resist = .92; poise = .5; climbs = 11.0; heavy = true; spawn_time = 1.0
func build() -> void:
	var club := Kit.painted("club", func(k: Kit):
		k.ink(WOOD); k.loft([[Vector3(0, 0, .35), .07, .07], [Vector3(0, 0, -.3), .08, .08], [Vector3(.02, 0, -1.0), .17, .17], [Vector3(0, .02, -1.55), .25, .24], [Vector3(0, 0, -1.8), .16, .16]], 8); k.neon(); k.arc(.235, .03, .06, 0, TAU, 10, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, .01, -1.3))); k.ink(Color("dfe3ea"), false, true); for i in 9: var a := i * 2.4; var q := Vector3(cos(a), sin(a), 0); var z := -1.1 - .07 * i; k.spike(Vector3(0, 0, z) + q * .18, Vector3(0, 0, z) + q * .42, .05, 4))
	var m := {"uarm": Rig.uarm(.62, .2, SKIN), "farm": Rig.farm(.62, .19, SKIN, DARK), "thigh": Rig.thigh(.5, .23, HIDE), "shin": Rig.shin(.52, .18, SKIN, DARK), "weapon": club,
	"pelvis": Kit.painted("ogre_pelvis", func(k: Kit): k.ink(HIDE, true); k.orb(Vector3.ZERO, Vector3(.48, .3, .4)); k.ink(HIDE.darkened(.3)); for i in 9: var a := i * TAU / 9; var q := Vector3(cos(a) * .42, -.05, sin(a) * .36); k.blade([q, q * 1.15 + Vector3.DOWN * .25, q * 1.1 + Vector3.DOWN * .5], .16, .15, Vector3(-sin(a), 0, cos(a)).cross(Vector3.UP), 1.0); k.ink(Color("e8dcb8"), true); k.orb(Vector3(0, .1, -.42), Vector3(.12, .13, .1), 6, 8)),
	"chest": Kit.painted("ogre_chest", func(k: Kit):
		k.ink(SKIN, true); k.loft([[Vector3(0, -.1, 0), .38, .34], [Vector3(0, .15, -.06), .52, .5], [Vector3(0, .5, 0), .62, .42], [Vector3(0, .78, .04), .5, .33], [Vector3(0, .95, .02), .2, .18]], 14, 0, Vector3.BACK); k.ink(DARK, false, true); k.loft([[Vector3(0, .0, -.18), .36, .3], [Vector3(0, .24, -.2), .5, .36], [Vector3(0, .44, -.14), .46, .3]], 6, .5, Vector3.BACK); k.core(Vector3(0, .24, -.56), .14); k.ink(DARK, false, true); k.fins(Vector3(0, .1, .42), Vector3(0, .95, .28), Vector3(0, .2, .5), 5, .16)
		k.mirror = true; k.ink(SKIN, true); k.orb(Vector3(.56, .72, 0), Vector3(.28, .25, .28), 6, 8); k.ink(DARK, false, true); k.loft([[Vector3(.36, 1.0, 0), .14, .24], [Vector3(.66, .98, 0), .24, .34], [Vector3(.88, .7, 0), .16, .26]], 6, .5, Vector3.BACK); for i in 2: k.blade([Vector3(.5 + i * .2, 1.1 - i * .1, 0), Vector3(.62 + i * .26, 1.34 - i * .14, .06), Vector3(.6 + i * .36, 1.62 - i * .24, .2)], .13, .4, Vector3.BACK, .9)),
	"head": Kit.painted("ogre_head", func(k: Kit):
		k.ink(SKIN, true); k.loft([[Vector3(0, .12, .24), .16, .16], [Vector3(0, .2, .0), .29, .27], [Vector3(0, .14, -.24), .25, .22]], 8, .5); k.ink(DARK, false, true); k.loft([[Vector3(0, -.04, -.04), .27, .12], [Vector3(0, -.08, -.28), .27, .12], [Vector3(0, -.06, -.44), .17, .07]], 6, .5); k.loft([[Vector3(0, .48, .2), .08, .05], [Vector3(0, .46, -.06), .22, .09], [Vector3(0, .37, -.34), .22, .06]], 6, .5)
		k.ink(Color("0e0c14")); k.drum(Vector3(0, .19, -.35), .17, .12, 8); k.ink(Color(1, .5, .08), false, false, 1.0); k.arc(.13, .018, .03, 0, TAU, 12, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, .19, -.42))); k.gem(Vector3(0, .19, -.43), Vector3(.075, .09, .04)); k.neon(.9); k.box(Vector3(0, .0, -.42), Vector3(.3, .03, .06), .2)
		k.mirror = true; k.ink(Color("c9cede"), false, true); k.spike(Vector3(.14, -.06, -.42), Vector3(.18, .2, -.52), .05, 4); k.spike(Vector3(.06, -.04, -.45), Vector3(.07, .07, -.5), .03, 4); k.ink(DARK, false, true); k.horns([Vector3(.2, .38, .0), Vector3(.48, .46, .02), Vector3(.62, .72, -.1), Vector3(.52, .96, -.3)], .11))}
	Rig.make(self, {"s": 1.9, "hip": .98, "torso": .78, "neck": .12, "head_z": -.14, "wide": .58, "arm": [.62, .64], "leg": [.5, .52], "gap": .26, "stance": .16, "stride": .6, "time": .26, "lift": .25}, m)
	rock = part(rig.chest, Kit.painted("ogre_rock", func(k: Kit): k.ink(Color("8d8794")); k.ball(Vector3.ZERO, .6, 5, 7); k.ink(Color("6d6776")); k.ball(Vector3(.25, .15, .1), .42, 4, 6)), Vector3.ZERO); rock.visible = false; rock.scale = Vector3.ONE * 1.5
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length(); var f := flat(d).normalized()
	match state:
		"move":
			walk(f * speed * (1.0 if l > 5.5 else 0.0), delta, 25.0); look(d, delta, 3.0)
			if _cool <= 0.0 and is_on_floor():
				if l < 9.5 and can_attack(2.5): wind("raise", DODGE, .95, .7); _at = global_position + f * clampf(flat(d).length(), 3.5, 6.5); _mark_(4.6)
				elif l > 15.0 and l < 70.0 and can_attack(2.0): wind("lift", SHOT, 1.1, .6)
		"raise":
			walk(Vector3.ZERO, delta, 60.0); look(_at - global_position, delta, 6.0)
			if st > due: go("smash"); heat(1.0)
		"smash":
			walk(Vector3.ZERO, delta, 60.0)
			if st > .1 and st - delta <= .1:
				FX.explosion(_at + Game.up * .5, color, 3.5); FX.ring(_at, color, 9.0, .4, Game.up); FX.shake(.9, _at); Audio.play("slam", _at, .8, 2.0); heat(0.0)
				if P and flat(pc - _at).length() < 4.8 and absf((pc - _at).dot(Game.up)) < 3.2 and harm(24.0, _at): P.launch((flat(pc - _at).normalized() + Game.up) * 13.0)
				Hazard.shock(_at, self, 16.0, 17.0, 12.0)
			if st > 1.5: _cool = randf_range(1.3, 2.3); go("move")
		"lift":
			walk(Vector3.ZERO, delta, 60.0); look(d, delta, 5.0)
			if st > due:
				go("hurl"); heat(0.0); var t: float = clampf(l / 26.0, .9, 1.8) * Game.pace.tell; var to := pc + flat(pv) * .5; var r := cast(to + Game.up, to - Game.up * 25.0); if r: to = r.position
				var s: Shot = load("res://enemies/types/grenadier.gd").lob(self, rock.global_position, to, t, 22.0, 5.5, Color(.8, .7, .9)); s.size = 4.5; s.radius = .9; s.look = "rocket"; Audio.play("enemy_leap", center(), .5)
		"hurl":
			walk(Vector3.ZERO, delta, 60.0)
			if st > .9: _cool = randf_range(1.8, 3.0); go("move")
func _mark_(r: float) -> void: FX.telegraph_circle(_at + Game.up * .1, r, due + .1, WARN[DODGE])
func take_hit(hit: Hit) -> float:
	if hit.pos.distance_to(rig.head.global_position) < 1.15 and hit.dir.dot(-model.global_basis.z.normalized()) < -.2: hit.damage *= 1.9; hit.weak = true
	return super(hit)
func pose(delta: float) -> void:
	var p := {"lean": .25, "r": Vector3(.75, -.85, -.2), "w": Vector3(.35, -.1, -1), "l": Vector3(-.75, -.9, -.25)}; var r := 6.0; rock.visible = state == "lift"
	match state:
		"raise": p = {"lean": -.35, "push": -.12, "r": Vector3(.3, .95, .1), "w": Vector3(0, .7, .9), "two": -.25}; r = 7.0
		"smash": p = {"lean": .95, "push": .2, "drop": .22, "r": Vector3(.12, -.75, -.85), "w": Vector3(0, -.35, -1), "two": -.25}; r = 24.0 if st < .6 else 6.0
		"lift": var k := clampf(st / due, 0, 1); p = {"lean": .8 - 1.15 * k, "drop": .25 * (1.0 - k), "r": Vector3(.45, -.7 + 1.5 * k, -.5), "l": Vector3(-.45, -.7 + 1.5 * k, -.5), "w": Vector3(.5, -.5, .6)}; r = 10.0
		"hurl": p = {"lean": .7, "push": .2, "r": Vector3(.35, -.2, -1.0), "l": Vector3(-.35, -.2, -1.0), "w": Vector3(.5, -.5, .6)}; r = 20.0
	rig.pose(p, delta, r); rock.position = rig.chest.transform.affine_inverse() * (rig.hips.transform.affine_inverse() * ((rig.hips.position + Vector3(0, rig.torso * .92, 0)) + (rig.hand[0] + rig.hand[1]) * .5 + Vector3(0, .35, -.1) * 1.9))
