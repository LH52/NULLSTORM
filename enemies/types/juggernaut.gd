extends Foe
## GORILLA: iron and fire. Crouches, jumps on your head (red circle), and sends a shock ring over the floor: jump over it. The reactor on its back is soft.
const FUR := Color("463a50"); const SKIN := Color("5a4a58"); const IRON := Color("b43c22"); const HOT := Color(1, .55, .1)
var _cool := 1.5
var _spot := Vector3.ZERO
func _init() -> void: title = "GORILLA"; max_hp = 270.0; radius = 1.8; height = 2.2; speed = 9.5; touch_damage = 0.0; credits = 14; color = Color(1, .35, .12); second = Color(1, .8, .2); knock_resist = .88; poise = .5; climbs = 12.0; heavy = true; spawn_time = 1.0
func build() -> void:
	var m := {"uarm": Rig.uarm(.66, .22, FUR), "thigh": Rig.thigh(.42, .24, FUR), "shin": Rig.shin(.42, .18, FUR, SKIN),
	"farm": Kit.painted("gorilla_farm", func(k: Kit): k.ink(FUR, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -.62), .21, .2, .25); k.ink(IRON, false, true); k.loft([[Vector3(0, 0, -.18), .25, .25], [Vector3(0, 0, -.3), .31, .31], [Vector3(0, 0, -.58), .27, .27]], 8); k.ink(HOT, false, false, 1.0); k.arc(.3, .02, .03, 0, TAU, 12, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -.42))); k.ink(SKIN, false, true); k.box(Vector3(0, 0, -.8), Vector3(.54, .44, .46), .28); k.ink(IRON, false, true); k.neon(); k.box(Vector3(0, .23, -.8), Vector3(.3, .03, .2), .2); k.ink(IRON, false, true); for i in 4: k.box(Vector3(-.2 + i * .134, .06, -1.02), Vector3(.115, .2, .14), .3)),
	"pelvis": Kit.painted("gorilla_pelvis", func(k: Kit): k.ink(FUR, true); k.orb(Vector3.ZERO, Vector3(.42, .34, .38))),
	"chest": Kit.painted("gorilla_chest", func(k: Kit):
		k.ink(FUR, true); k.loft([[Vector3(0, -.1, 0), .36, .32], [Vector3(0, .25, 0), .54, .44], [Vector3(0, .62, .02), .74, .5], [Vector3(0, .9, .04), .52, .36], [Vector3(0, 1.05, 0), .22, .2]], 14, 0, Vector3.BACK); k.ink(SKIN, true); k.mirror = true; k.ink(IRON.darkened(.2), false, true); k.loft([[Vector3(.1, .78, -.3), .1, .1], [Vector3(.3, .62, -.36), .24, .2], [Vector3(.34, .36, -.34), .16, .14]], 6, .5); k.ink(FUR, true); k.orb(Vector3(.72, .82, 0), Vector3(.34, .3, .34), 8, 10); k.ink(IRON, false, true); k.smooth = false; k.loft([[Vector3(.45, 1.12, .02), .18, .28], [Vector3(.8, 1.1, 0), .3, .4], [Vector3(1.06, .82, 0), .2, .32], [Vector3(1.1, .56, 0), .05, .1]], 6, .5, Vector3.BACK); for i in 3: k.blade([Vector3(.6 + i * .17, 1.24 - i * .08, .02), Vector3(.7 + i * .22, 1.5 - i * .14, .06), Vector3(.72 + i * .3, 1.75 - i * .24, .2)], .12, .4, Vector3.BACK, .9)
		k.mirror = false
		k.ink(IRON, false, true); k.box(Vector3(0, .6, .52), Vector3(.72, .8, .34), .2); k.ink(HOT, false, false, 1.0); for i in 3: k.box(Vector3(0, .38 + i * .22, .7), Vector3(.5, .11, .05), .2)
		k.mirror = true; k.ink(Color("4a4f58"), false, true); k.drum(Vector3(.25, 1.14, .55), .11, .5, 8, Basis(Vector3.RIGHT, PI / 2)); k.neon(); k.drum(Vector3(.25, 1.39, .55), .08, .03, 8, Basis(Vector3.RIGHT, PI / 2))),
	"head": Kit.painted("gorilla_head", func(k: Kit):
		k.ink(FUR, true); k.loft([[Vector3(0, .14, .28), .14, .16], [Vector3(0, .2, .05), .25, .27], [Vector3(0, .14, -.16), .2, .2]], 8, .5); k.ink(IRON, false, true); k.loft([[Vector3(0, .5, .2), .04, .05], [Vector3(0, .42, 0), .15, .1], [Vector3(0, .31, -.16), .19, .06], [Vector3(0, .27, -.25), .13, .03]], 6, .5)
		k.ink(SKIN, false, true); k.loft([[Vector3(0, .0, -.12), .19, .15], [Vector3(0, -.02, -.28), .17, .13], [Vector3(0, -.04, -.38), .1, .08]], 6, .5); k.neon(.9); k.box(Vector3(0, -.05, -.37), Vector3(.2, .035, .06), .2); k.eyes(Vector3(.1, .16, -.37), Vector3(.15, .055, .06), .35, IRON)
		k.mirror = true; k.ink(Color("e6ecf5"), false, true); k.spike(Vector3(.1, -.08, -.37), Vector3(.13, .1, -.43), .035, 4))}
	Rig.make(self, {"s": 1.65, "hip": .8, "torso": .82, "neck": .42, "head_z": -.5, "wide": .7, "arm": [.66, .74], "leg": [.42, .42], "gap": .26, "stance": .14, "stride": .6, "time": .17, "sway": 1.3}, m); rig.head.scale = Vector3.ONE * 1.4; rig.head.get_child(0).rotation.x = .5
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length(); var f := flat(d).normalized()
	match state:
		"move":
			walk(f * speed * (1.0 if l > 5.0 else .0), delta, 30.0); look(d, delta, 3.5)
			if _cool <= 0.0 and is_on_floor() and can_attack(2.5):
				if l < 34.0: wind("crouch", DODGE, .75, .7)
				else: _cool = 1.0; _tokens.erase(self)
		"crouch":
			walk(Vector3.ZERO, delta, 60.0); look(d, delta, 8.0)
			if st > due:
				var g := player_ground(); _spot = (g if g != Vector3.INF and sees() else global_position + f * 12.0) + flat(pv) * .3; var r := cast(_spot + Game.up * 2.0, _spot - Game.up * 8.0); if r: _spot = r.position
				_hop = 0.0
				if leap(_spot, 7.0, 42.0): go("fly"); heat(.6); FX.telegraph_circle(_spot, 5.0, clampf(2.0 * velocity.dot(Game.up) / Game.GRAVITY, .5, 2.0), WARN[DODGE]); FX.ring(global_position, color, 5.0, .3, Game.up)
				else: _cool = .8; go("move")
		"fly":
			moving = Vector3.ZERO; look(d, delta, 4.0)
			if st > 4.0: go("move")
		"down":                                    # fists stuck in the floor: your moment
			walk(Vector3.ZERO, delta, 90.0)
			if st > 1.5: _cool = randf_range(1.4, 2.4); go("move")
func landed(fall: float) -> void:
	if state != "fly" or fall < 6.0: return
	go("down"); heat(0.0); var p := global_position; FX.shake(.9, p); FX.explosion(p + Game.up * .5, color, 4.0); FX.ring(p, color, 9.0, .4, Game.up); FX.distort(p, 7.0, .4); Audio.play("slam", p)
	if P and pc.distance_to(p + Game.up) < 5.0 and harm(22.0): pass
	Hazard.shock(p, self, 24.0, 19.0, 15.0)
	if Game.depth() > 9.0 or elite != "": _second.call_deferred(p)
func _second(p: Vector3) -> void:
	await get_tree().create_timer(.55, false).timeout
	if is_instance_valid(self) and not dead: Hazard.shock(p, self, 24.0, 19.0, 15.0)
func take_hit(hit: Hit) -> float:
	if hit.dir.dot(-model.global_basis.z.normalized()) > .35: hit.damage *= 2.0; hit.weak = true
	return super(hit)
func pose(delta: float) -> void:
	var run := clampf(flat(velocity).length() / 9.0, 0, 1); var g := sin(age * 7.0) * .35 * run; var p := {"lean": .75, "nod": -.25, "l": Vector3(-.75, -1.05, -.25 + g), "r": Vector3(.75, -1.05, -.25 - g)}; var r := 9.0
	match state:
		"crouch": p = {"lean": .35, "drop": .3, "nod": -.3, "l": Vector3(-1.0, .35, .25), "r": Vector3(1.0, .35, .25)}; r = 9.0
		"fly": p = {"lean": -.2 if velocity.dot(Game.up) > 0 else .5, "l": Vector3(-.4, 1.1, .1), "r": Vector3(.4, 1.1, .1)}; r = 9.0
		"down": p = {"lean": 1.15, "drop": .35, "l": Vector3(-.35, -.9, -.9), "r": Vector3(.35, -.9, -.9), "nod": .1 * sin(st * 8.0)}; r = 24.0 if st < .4 else 5.0
	rig.pose(p, delta, r)
