extends Foe
## RHINO: a tank with a horn. Scrapes the floor, a red lane shows its way, then it runs and does not stop. Stand in front of a wall: it crashes and lies there. It tramples its own friends too.
const HIDE := Color("565a70"); const DARK := Color("34364a"); const ARMOR := Color("c65c1c"); const HORN := Color("c9cede")
var b: Beast
var _cool := 1.5
var _dir := Vector3.FORWARD
var _ran: Array = []
func _init() -> void: title = "RHINO"; max_hp = 190.0; radius = 1.6; height = 1.8; speed = 7.0; touch_damage = 0.0; credits = 9; color = Color(1, .5, .15); knock_resist = .85; poise = .6; heavy = true; climbs = 8.0
func build() -> void:
	b = Beast.make(self, {"y": 1.75, "front": .95, "back": 1.0, "gap": .55, "hip": -.2, "leg": [.8, .85], "neck": Vector3(0, .05, -1.5), "jaw": Vector3(0, -.3, -.2), "tail": Vector3(0, .2, 1.65), "stride": .8, "time": .17, "lift": .35}, {
	"body": Kit.painted("rhino_body", func(k: Kit):
		k.ink(HIDE, true); k.loft([[Vector3(0, .1, 1.75), 0, 0], [Vector3(0, .1, 1.55), .5, .55], [Vector3(0, 0, .9), .82, .82], [Vector3(0, -.05, .1), .88, .85], [Vector3(0, .1, -.8), .82, .88], [Vector3(0, .1, -1.35), .55, .62], [Vector3(0, .05, -1.6), 0, 0]], 14)
		k.ink(ARMOR, false, true); k.loft([[Vector3(0, .2, -.35), .9, .88], [Vector3(0, .25, -.7), .96, .95], [Vector3(0, .25, -1.15), .76, .8]], 10, .5); k.loft([[Vector3(0, .1, 1.35), .72, .74], [Vector3(0, .1, 1.05), .9, .9], [Vector3(0, .05, .7), .9, .88]], 10, .5); k.fins(Vector3(0, .9, -1.1), Vector3(0, .85, 1.2), Vector3(0, .62, .25), 6, .2); k.neon(); k.mirror = true; for i in 3: k.box(Vector3(.9, .15 - i * .22, .15), Vector3(.05, .08, .5 - i * .1), .2)
		k.ink(ARMOR, false, true); for i in 3: k.blade([Vector3(.7, .6 - i * .25, -.9), Vector3(1.05, .85 - i * .3, -.8), Vector3(1.25, 1.15 - i * .36, -.45)], .22, .35, Vector3.BACK, 1.0)),
	"head": Kit.painted("rhino_head", func(k: Kit):
		k.ink(HIDE, true); k.loft([[Vector3(0, 0, .25), .0, .0], [Vector3(0, 0, .1), .45, .48], [Vector3(0, -.08, -.4), .4, .42], [Vector3(0, -.22, -.85), .3, .28], [Vector3(0, -.26, -1.1), .2, .18], [Vector3(0, -.26, -1.18), 0, 0]], 12); k.ink(ARMOR, false, true); k.box(Vector3(0, .25, -.3), Vector3(.5, .18, .6), .25, Basis(Vector3.RIGHT, -.3)); k.ink(HORN, true); k.ink(HORN, false, true); k.spike(Vector3(0, -.1, -.9), Vector3(0, .75, -1.95), .22, 6, Vector3(0, .35, .0)); k.spike(Vector3(0, .08, -.55), Vector3(0, .8, -.95), .14, 6); k.neon(); k.box(Vector3(0, .02, -1.02), Vector3(.3, .05, .1), .2, Basis(Vector3.RIGHT, .6))
		k.mirror = true; k.ink(DARK); k.blade([Vector3(.3, .3, .1), Vector3(.5, .6, .1), Vector3(.52, .85, .05)], .14, .4, Vector3.BACK); k.ink(Color(1, .3, .05), false, false, 1.0); k.box(Vector3(.36, .06, -.5), Vector3(.07, .07, .24), .3, Basis(Vector3.RIGHT, .4)); k.ink(ARMOR, false, true); k.blade([Vector3(.3, -.2, -.3), Vector3(.52, -.3, -.7), Vector3(.45, -.1, -1.25)], .12, .4, Vector3.UP, 1.0); k.ink(DARK, true); k.orb(Vector3(.1, -.18, -1.12), Vector3(.05, .04, .05), 5, 6)),
	"jaw": Kit.painted("rhino_jaw", func(k: Kit): k.ink(DARK, true); k.loft([[Vector3.ZERO, .28, .12], [Vector3(0, -.05, -.5), .22, .1], [Vector3(0, -.05, -.8), .1, .06], [Vector3(0, -.05, -.85), 0, 0]], 9)),
	"tail": Kit.painted("rhino_tail", func(k: Kit): k.ink(DARK, true); k.tube_(Vector3.ZERO, Vector3(0, -.6, .25), .06, .04); k.orb(Vector3(0, -.68, .28), Vector3(.08, .08, .14), 5, 7)),
	"thigh": Kit.painted("rhino_thigh", func(k: Kit): k.ink(HIDE, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -.8), .36, .25, .05)), "shin": Kit.painted("rhino_shin", func(k: Kit): k.ink(HIDE, true); k.tube_(Vector3.ZERO, Vector3(0, 0, -.68), .25, .21, 0); k.ink(DARK); k.drum(Vector3(0, 0, -.76), .27, .2, 10); k.ink(HORN); for i in 3: k.orb(Vector3((i - 1) * .14, .22, -.79), Vector3(.07, .07, .06), 5, 7))})
func ai(delta: float) -> void:
	_cool -= delta; var d := to_player(); var l := d.length()
	match state:
		"move":
			walk(flat(d).normalized() * speed * (1.0 if l > 14.0 else -.4 if l < 8.0 else .0), delta, 25.0); look(d, delta, 3.0)
			if _cool <= 0.0 and l < 42.0 and absf(d.dot(Game.up)) < 7.0 and is_on_floor() and can_attack(2.0): wind("paw", DODGE, 1.0, .6)
		"paw":
			walk(Vector3.ZERO, delta, 50.0)
			if st < due * .8: _dir = flat(d + pv * .15).normalized()
			look(_dir, delta, 8.0); if tick % 6 == 0: FX.telegraph_line(global_position + Game.up * .1, global_position + Game.up * .1 + _dir * 34.0, .22, 1.6, WARN[DODGE]); FX.impact(global_position - _dir * .2, Game.up, color)
			if st > due: go("run"); heat(1.0); _ran = []; Audio.play("enemy_leap", center(), .45)
		"run":
			var sp: float = 31.0 * Game.pace.enemy * minf(1.0, .4 + st * 2.0); velocity = _dir * sp + Game.up * velocity.dot(Game.up); moving = velocity; look(_dir, delta, 20.0)
			if st < .9 and P: _dir = _dir.slerp(flat(d).normalized(), minf(1.0, delta * .5)) if flat(d).normalized().dot(_dir) > .2 else _dir
			if strike(20.0, 3.0, center() + _dir * 1.0): P.launch(_dir * 22.0 + Game.up * 12.0); FX.shake(.7); Audio.play("slam", center(), 1.1)
			for e in Game.enemies:
				if e == self or e in _ran or not is_instance_valid(e) or e.dead or e.radius > 2.2 or e.center().distance_to(center() + _dir) > e.radius + 1.9: continue
				_ran.append(e); var h := Hit.make(45.0 * Game.enemy_hp_mult(), "world", e.center(), (_dir + Game.up * .6).normalized()); h.knock = 34.0; h.can_crit = false; Combat.damage(e, h); break
			var edge := global_position + _dir * 3.0 + Game.up
			if is_on_wall() and get_wall_normal().dot(_dir) < -.5:
				FX.shake(1.0, center()); FX.explosion(center() + _dir * 2.0, color, 2.5); Audio.play("slam", center(), .8, 2.0); velocity = -_dir * 6.0; go("crash"); heat(0.0)
			elif st > 1.7 or (is_on_floor() and cast(edge, edge - Game.up * 7.0).is_empty()): go("brake"); heat(0.0)
		"brake":
			steer(Vector3.ZERO, delta, 38.0)
			if st > .9: _cool = randf_range(1.6, 2.8); go("move")
		"crash":
			steer(Vector3.ZERO, delta, 25.0)
			if st > 2.4: _cool = randf_range(1.0, 2.0); go("move")
func take_hit(hit: Hit) -> float:
	if state == "crash": hit.damage *= 2.0; hit.weak = true
	elif hit.dir.dot(-model.global_basis.z.normalized()) < -.6: hit.damage *= .6       # the armored head
	return super(hit)
func pose(delta: float) -> void:
	var p := {}; var r := 8.0
	match state:
		"paw": p = {"nod": -.45, "drop": .15 + .06 * sin(st * 14.0), "push": -.3, "pitch": -.1}; var l := legs[1]; l.pinned = st < due * .85; if l.pinned: l.foot = model.to_global(l.rest + Vector3(0, .25 + .2 * sin(st * 14.0), .35 * cos(st * 14.0)))
		"run": p = {"nod": -.5, "pitch": -.08, "push": .2}; r = 14.0
		"crash": p = {"roll": .9, "drop": .8, "nod": .4 + .1 * sin(st * 5.0), "jaw": .6}; r = 7.0
		"brake": p = {"pitch": .15, "nod": .1}
	if state != "paw": legs[1].pinned = false
	b.pose(p, delta, r)
