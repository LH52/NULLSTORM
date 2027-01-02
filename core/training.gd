class_name Training extends Node
## The tutorial: small lessons in one practice place, and a range with every weapon. Nothing here is saved, nobody dies, and it can be left at any moment.
const CHAPTERS := {
	"move": {"title": "MOVEMENT", "text": "Run, jump, dash, slide, grapple and run along walls.", "time": "ABOUT 4 MINUTES", "icon": "speed"},
	"fight": {"title": "FIGHTING", "text": "Shooting, heat, punches, parries, slow time and Overdrive. Ends with a small real fight.", "time": "ABOUT 5 MINUTES", "icon": "fight"},
	"range": {"title": "WEAPON RANGE", "text": "Try all ten weapons, also the locked ones, in their normal and their final form. Stay as long as you like.", "time": "NO LIMIT", "icon": "weapon"},
}
## id, title, keys, text, how often, where (a mark in the world, or null)
const LESSONS := {
	"move": [
		["walk", "MOVE", ["forward", "left", "back", "right"], "Look around with the mouse and go to the mark.", 1, Vector3(0, 0, 44)],
		["double", "JUMP TWICE", ["jump"], "Jump, then press again in the air. You can do that each time you leave the ground.", 2, null],
		["climb", "GET UP THERE", ["jump"], "A jump and a second jump bring you onto the platform.", 1, Vector3(-17, 3.6, 38)],
		["dash", "DASH", ["dash"], "A short burst in the direction you move, also in the air. Nothing can hit you while you dash. You have two, and they refill.", 2, null],
		["slide", "SLIDE", ["slide"], "Press while you run: you slide low and fast. Jump out of a slide to keep the speed.", 2, null],
		["slam", "SLAM", ["slide"], "The same key in the air: you crash down and hurt everything around you. Jump high first.", 2, null],
		["grapple", "GRAPPLE", ["grapple"], "Hold it and aim at a pillar, a wall, a mark or an enemy. Dash on the cable for a boost. From below, it pulls you onto the platform.", 2, null],
		["wall", "RUN ALONG A WALL", ["jump"], "Jump at one of the two long walls over the gap and keep running. Jump again to push yourself off.", 1, Vector3(-4.2, 4, 12)],
		["cross", "CROSS THE GAP", ["jump", "dash", "grapple"], "Any way you like: along the wall, with dashes or with the cable. If you fall, you are put back.", 1, Vector3(0, 0, -30)],
	],
	"fight": [
		["shoot", "SHOOT", ["fire"], "Hold to fire. Destroy three targets.", 3, null],
		["heat", "WATCH THE HEAT", ["fire"], "There is no ammunition, but weapons get hot. Keep firing until the bar at the bottom right is full and the weapon overheats.", 1, null],
		["swap", "CHANGE WEAPON", ["next_weapon", "weapon1", "weapon2"], "Do not wait for a hot weapon: take the other one. Weapons cool faster when you do not hold them.", 2, null],
		["alt", "SECOND FIRE", ["alt"], "Every weapon can do something else too. Use it twice.", 2, null],
		["punch", "PUNCH", ["melee"], "Go close and punch a target. You jump at it by yourself when you are near.", 2, null],
		["heal", "HEAL YOURSELF", ["fire", "melee"], "You are hurt. Shoot a target a little, then finish it with a punch: that heals you, and it leaves green orbs. Collect them.", 2, null],
		["parry", "PARRY", ["melee"], "The orange target shoots slowly at you. Punch right before the shot arrives, and it flies back. A parry heals you too.", 2, null],
		["focus", "SLOW TIME", ["focus"], "Everything slows down except your eyes. The energy comes back with kills.", 1, null],
		["overdrive", "OVERDRIVE", ["overdrive"], "Fight fast and in different ways to fill your style. When it is charged: no heat and more damage for 8 seconds. It is ready now.", 1, null],
		["battle", "NOW FOR REAL", ["fire", "dash", "melee"], "Real enemies. You can't die here. Keep moving, and use what you learned.", 8, null],
	],
	"range": [],
}
const NUMBERS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]
signal finished
var main
var chapter := "move"
var i := 0
var n := 0                            ## how often done
var ok := 0.0                         ## > 0: this lesson is done, the next one comes
var over := false                     ## the chapter is finished
var age := 0.0
var full := false                     ## the range shows the final form of the weapons
var _spots: Array = []                ## {pos, mode, e, wait}
var _hot := false
var _queue: Array = []

func lesson() -> Array: return LESSONS[chapter][i] if i < LESSONS[chapter].size() else []
func target():                         ## the marked place, or null
	if ok > 0.0 or over: return null
	var l := lesson(); return l[5] if l else null
static func start_point(c: String) -> Transform3D: return Transform3D(Basis.looking_at(Vector3.FORWARD), Vector3(0, 0.25, 56) if c == "move" else Vector3(0, 0.25, -26))
func _ready() -> void:
	process_mode = PROCESS_MODE_PAUSABLE
	Events.player_jumped.connect(func(k): if k == "double": did("double"))
	Events.player_dashed.connect(func(_p, _d): did("dash")); Events.player_slid.connect(func(s): if s: did("slide")); Events.player_slammed.connect(func(_p, _w): did("slam")); Events.player_grappled.connect(func(_p, _t): did("grapple"))
	Events.player_wallran.connect(func(s): if s: did("wall")); Events.player_parried.connect(func(_p, c): did("parry", c)); Events.focus_changed.connect(func(s): if s: did("focus")); Events.overdrive_started.connect(func(): did("overdrive"))
	Events.weapon_changed.connect(func(_w): if age > 0.3: did("swap")); Events.weapon_fired.connect(func(_w, a): if a: did("alt"))
	Events.hit_landed.connect(func(_t, h): if h.source == "melee": did("punch"))
	Events.enemy_killed.connect(func(e, h):
		did("shoot" if e.id == "dummy" else "battle")
		if h and h.source == "melee": did("heal"))
	var p := Game.player
	if chapter == "range":
		for id in WeaponDB.LIST: p.give_weapon(id)
		p.select(0)
		for s in [[-14, -52, "still"], [-7, -46, "still"], [0, -50, "still"], [7, -46, "still"], [14, -52, "still"], [-10, -64, "slide"], [10, -68, "slide"], [-12, -60, "air"], [12, -58, "air"]]: _spot(s)
	elif chapter == "fight":
		p.give_weapon("shatter"); p.select(0)
		for s in [[-9, -48, "still"], [0, -50, "still"], [9, -48, "still"], [0, -64, "slide"]]: _spot(s)
	_begin()
func _spot(s: Array) -> void: _spots.append({"pos": Vector3(s[0], 7.0 if s[2] == "air" else 0.1, s[1]), "mode": s[2], "e": null, "wait": 0.2 + _spots.size() * 0.12})
func _begin() -> void:
	n = 0; ok = 0.0; age = 0.0; _hot = false; var l := lesson(); if l.is_empty(): return
	var p := Game.player
	match l[0]:
		"cross": if p.global_position.z < -18.0: p.teleport(Transform3D(Basis.looking_at(Vector3.FORWARD), Vector3(0, 0.25, 26)))      # already there: do it once more
		"wall": if p.global_position.z < 18.0: p.teleport(Transform3D(Basis.looking_at(Vector3.FORWARD), Vector3(-2, 0.25, 30)))
		"heat": p.select(0)
		"heal": p.hp = p.stats.v("max_hp") * 0.5
		"parry": p.teleport(start_point("fight")); _clear_spots(); _spot([0, -46, "shooter"])
		"focus": _clear_spots(); for s in [[-9, -48, "slide"], [9, -52, "slide"], [0, -60, "air"]]: _spot(s)
		"battle":
			_clear_spots(); _queue = ["husk", "lancer", "hound", "gargoyle", "husk", "grenadier", "knight"]
func _clear_spots() -> void:
	for s in _spots: if is_instance_valid(s.e): s.e.queue_free()
	_spots.clear(); Shots.clear_enemy()
func did(id: String, times := 1) -> void:
	var l := lesson()
	if over or ok > 0.0 or l.is_empty() or l[0] != id: return
	n += times
	if n >= l[4]: done()
	else: Audio.play("ui_click")
func done() -> void:
	if ok <= 0.0 and not over: ok = 0.001; n = lesson()[4]; Audio.play("ui_buy")
func skip() -> void:
	if chapter == "range": _toggle(); return
	if over: return
	Audio.play("ui_click"); _next()
func _next() -> void:
	if lesson() and lesson()[0] == "battle":
		_queue.clear(); Shots.clear_enemy(); for e in Game.enemies.duplicate(): if is_instance_valid(e): e.queue_free()
	i += 1
	if i < LESSONS[chapter].size(): _begin(); return
	over = true; Audio.play("evolve"); _clear_spots()
	if chapter == "fight" and not Save.meta.tutorial: Save.meta.tutorial = true; Save.store()      # no more hints in the real game
	finished.emit()
func _toggle() -> void:                ## the range: normal or final form of every weapon
	full = not full; var p := Game.player; var k := p.slot; Style.reset()
	for w in p.weapons: w.unequipped(); w.queue_free()
	p.weapons.clear()
	for id in WeaponDB.LIST:
		var w := p.give_weapon(id)
		if full: w.evolved = true; w.level = 5; w.title = WeaponDB.LIST[id].evolve_title; w.on_evolve(); w._rebuild()
	p.select(k); Audio.play("evolve"); FX.ring(p.center(), p.weapon.color, 9.0, 0.5, Game.up)
func _unhandled_input(e: InputEvent) -> void:
	if not Game.playing(): return
	if e.is_action_pressed("interact"): skip()
	elif over and e.is_action_pressed("jump"): main.next_chapter(chapter)
	elif chapter == "range" and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in NUMBERS: Game.player.select(NUMBERS.find(e.physical_keycode))
func _physics_process(delta: float) -> void:
	var p := Game.player
	if not is_instance_valid(p) or not Game.playing(): return
	age += delta; p.hp = maxf(p.hp, p.stats.v("max_hp") * 0.5)
	if ok > 0.0:
		ok += delta
		if ok > 1.1: _next()
	for s in _spots:
		if is_instance_valid(s.e) and not s.e.dead: continue
		s.wait -= delta
		if s.wait <= 0.0:
			s.wait = 1.6; var d: Enemy = load("res://enemies/types/dummy.gd").new(); d.mode = s.mode; d.home = s.pos; d.position = s.pos
			if chapter == "range": d.max_hp = 160.0
			Game.arena.add_child(d); d.reset_physics_interpolation(); s.e = d
	if over or ok > 0.0: return
	var l := lesson(); if l.is_empty(): return
	match l[0]:
		"walk", "cross": if p.global_position.distance_to(l[5]) < 5.0 and p.on_ground(): did(l[0])
		"climb": if p.on_ground() and p.global_position.y > 3.0: did("climb")
		"heat":
			if p.weapon and p.weapon.overheated: did("heat")
			elif p.weapon and p.weapon._idle < 0.9 and p.weapon.heat > 0.0: p.weapon.add_heat(delta * 0.3)      # a little faster than in the real game, with every weapon
		"focus": if not p.focusing: p.focus = 1.0
		"overdrive": if not Style.active: Style.charge = 1.0
		"battle":
			if _queue and Game.enemies.size() < 4 and fmod(age, 1.2) < delta: main.director.spawn(_queue.pop_back(), Vector3(randf_range(-20, 20), 0.2, -70.0))
			elif _queue.is_empty() and Game.enemies.is_empty() and age > 3.0: done()
