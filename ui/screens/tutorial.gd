class_name UiTutorial extends UiScreen
## The tutorial page: play a chapter, or read how everything works
const PAGES := [["move", "MOVEMENT"], ["fight", "FIGHTING"], ["range", "WEAPON RANGE"], ["signs", "ENEMIES"], ["heal", "HEALING"], ["run", "HOW A RUN WORKS"], ["keys", "ALL KEYS"]]
const RUN := [
	["depth", "THE WAY", "Five worlds. In each one you clear three rooms, then a Warden waits. Beat the last Warden and you win. When you die, the run is over."],
	["fight", "ROOMS", "After each room you fly through a portal. The portal says what comes next: a normal fight, stronger enemies, a flood, a market, a weapon or a cursed upgrade."],
	["evolve", "CARDS", "After a fight you choose one of three. They last for this run and add up, so choose cards that fit together. Red cards are strong but have a price."],
	["weapon", "WEAPONS", "You carry up to four. A weapon gets stronger the more you use it. At level 5 a card can turn it into its final form."],
	["style", "STYLE", "Kill fast and in different ways: your rank climbs, and Overdrive charges. Getting hit costs rank."],
	["heal", "HEALTH", "Punch kills, parries and green orbs heal you, and a cleared room too. See HEALING. Fallen off the edge? You are put back for a little health."],
	["dust", "STARDUST", "You keep it after every run, also when you lose. Spend it in the loadout on weapons, cores and permanent power."],
	["boss", "WARDENS", "A Warden attacks in a fixed order; the marks under its health bar show where it is. After the last one it is SPENT: then your hits count almost three times. You may jump on it, but not stay: when they roar GET OFF, leave, or they throw you off and it hurts."],
	["clock", "TOO FAST?", "Settings, Game, Pace. Calm is slower and has fewer enemies. Insane is everything at once."],
]
## The four signs over an enemy that winds up (Foe.PARRY, DODGE, SHOT, HELP), and who uses which
const SIGNS := [["PUNCH", "fist", "He strikes. Punch when the ring closes: he is stunned and you are healed."], ["DODGE", "!", "Too heavy to block. Jump, dash or walk away from him."], ["SHOT", "damage", "He aims and fires. Move sideways, or punch the shot back."], ["HELPER", "stardust", "He heals, shields or raises others. Kill him first."]]
const WHO := {"husk": [0], "hound": [0], "lancer": [2], "knight": [0], "gargoyle": [0, 2], "bumper": [0], "bomber": [1], "grenadier": [2], "skitter": [2], "gunner": [2], "charger": [1], "bulwark": [0], "splitter": [1], "flamer": [1], "seraph": [2], "harpooner": [0, 2], "juggernaut": [1], "cyclops": [1, 2], "weaver": [2, 3], "eel": [0, 2], "herald": [2, 3], "obelisk": [2], "glitcher": [0, 2], "echo": [2], "titan": [1, 2], "razor": [0], "maw": [0, 1]}
static var _faces := {}
## Icon, title, health, text. The numbers come from player.gd (_killed, _parried), main.gd (room, Warden, market), boss.gd and upgrade_db.gd
const HEAL := [
	["IN A FIGHT", [
		["fist", "PUNCH KILL", "+20", "Finish an enemy with a punch: 10 at once and two green orbs with 5 each. The surest way when you are low."],
		["shield", "PARRY", "+12 TO +24", "Punch a shot right before it hits you. The more shots at once, the more health."],
		["elite", "ELITE ENEMIES", "+18", "The ones with a crown and a name. They leave three green orbs."],
		["heart", "WHEN YOU ARE LOW", "+8", "Under 40% health, one kill in three leaves a green orb."],
		["boss", "WARDENS", "+9 PER ORB", "Green orbs appear during the fight, and three more each time a new phase begins."],
		["ice", "NULL RAIN", "+3 A SECOND", "Stand in a green light when the red rain falls. It protects you and heals you."],
	]],
	["BETWEEN FIGHTS", [
		["check", "ROOM CLEARED", "+12", ""],
		["crown", "WARDEN BEATEN", "+50", ""],
		["shop", "REPAIR, AT THE MARKET", "+60", "From 25 credits. The price grows on the way."],
	]],
	["UPGRADES", [
		["heart", "NANO BLOOD", "+1.2 A SECOND", "All the time. You can take it more than once."],
		["heart", "VAMPIRE ROUNDS", "1% OF DAMAGE", "A little of the damage you do comes back as health."],
		["heart", "THICK SOUL", "+25", "And 25 more maximum health."],
		["stardust", "SELF REPAIR", "+10% HEALING", "Bought with stardust in the loadout. You keep it forever."],
	]],
]
var items: Array[UiButton] = []
var look := 0
func build() -> void:
	dark = 0.8
	for i in PAGES.size():
		var b := UiButton.new(PAGES[i][1], "menu", Vector2(470, 70)); b.font_size = 36; b.focused.connect(func(): look = i); b.pressed.connect(_go.bind(i)); add_child(b); items.append(b)
	first = items[0]; ring(items)
func layout() -> void:
	for i in items.size(): items[i].position = Vector2(margin() - 14, 232 + i * 74)
func set_active(x: bool) -> void:
	super(x)
	if x and ui.back: ui.back.goal = Vector2(1.5, 0.35); ui.back.near = 1.4
func _go(i: int) -> void:
	if i > 2: return
	for b in items: b.disabled = true
	Audio.play("portal_enter"); ui.get_parent().start_training(PAGES[i][0])
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0, 0.03, 0.55)); head("TUTORIAL", "NOTHING HERE COUNTS. YOU CAN LEAVE AT ANY MOMENT WITH %s" % Controls.label("pause"), UiKit.GREEN)
	var x := margin() + 510; var r := Rect2(x, 232, size.x - margin() - x, size.y - 340); var id: String = PAGES[look][0]; var c: Color = [UiKit.CYAN, UiKit.MAGENTA, UiKit.GOLD, UiKit.RED, UiKit.GREEN, UiKit.VIOLET, UiKit.CYAN][look]; UiKit.panel(self, r, c, 0.95)
	var p := r.position + Vector2(36, 0); var w := r.size.x - 72
	if id in ["move", "fight", "range"]:
		var d: Dictionary = Training.CHAPTERS[id]; UiIcons.draw(self, d.icon, Rect2(p + Vector2(0, 30), Vector2(56, 56)), c); UiKit.text(self, p + Vector2(76, 72), d.title, 40, UiKit.ICE, UiKit.ITALIC); UiKit.label(self, p + Vector2(w, 68), d.time, 15, UiKit.DIM, UiKit.R)
		UiKit.para(self, p + Vector2(0, 104), d.text, w, 22, UiKit.DIM, UiKit.BODY)
		if id == "range": _weapons(Rect2(p + Vector2(0, 176), Vector2(w, r.size.y - 196)))
		else: _lessons(id, Rect2(p + Vector2(0, 176), Vector2(w, r.size.y - 196)), c)
	elif id == "signs": _signs(Rect2(p + Vector2(0, 24), Vector2(w, r.size.y - 36)))
	elif id == "heal": _heal(Rect2(p + Vector2(0, 24), Vector2(w, r.size.y - 40)), c)
	elif id == "run": _run(Rect2(p + Vector2(0, 26), Vector2(w, r.size.y - 46)), c)
	else: _keys(Rect2(p + Vector2(0, 30), Vector2(w, r.size.y - 50)), c)
	UiKit.foot(self, size, margin(), ([["ENTER", "Start"]] if look < 3 else []) + [["ESC", "Back"]])
func _lessons(id: String, r: Rect2, c: Color) -> void:
	var l: Array = Training.LESSONS[id]; var h := minf(58.0, r.size.y / l.size())
	for i in l.size():
		var y := r.position.y + i * h; UiKit.label(self, Vector2(r.position.x, y + h * 0.62), str(i + 1), 16, c); UiKit.text(self, Vector2(r.position.x + 44, y + h * 0.66), l[i][1], 24, UiKit.ICE)
		var kx := r.end.x; for k in range(l[i][2].size() - 1, -1, -1): var s := Controls.label(l[i][2][k]); kx -= maxf(32.0, UiKit.width(s, 16) + 22.4); UiKit.key(self, Vector2(kx, y + h * 0.5 - 16), s, 32, c); kx -= 8
func _weapons(r: Rect2) -> void:
	var h := r.size.y / 5.0; var w := (r.size.x - 30) / 2; var i := 0
	for id in WeaponDB.LIST:
		var d: Dictionary = WeaponDB.LIST[id]; var p := r.position + Vector2((i % 2) * (w + 30), (i / 2) * h); UiIcons.draw(self, "weapon:" + id, Rect2(p + Vector2(-8, 0), Vector2(96, 60)), d.color.lightened(0.2)); UiKit.text(self, p + Vector2(98, 24), d.title, UiKit.fit(d.title, w - 102, 22), UiKit.ICE)
		UiKit.para(self, p + Vector2(98, 34), d.text, w - 102, 17, UiKit.DIM, UiKit.BODY, UiKit.L, 2); i += 1
func _run(r: Rect2, c: Color) -> void:
	var h := r.size.y / 5.0; var w := (r.size.x - 40) / 2
	for i in RUN.size():
		var p := r.position + Vector2((i % 2) * (w + 40), (i / 2) * h); UiIcons.draw(self, RUN[i][0], Rect2(p + Vector2(0, 2), Vector2(38, 38)), c.lightened(0.3)); UiKit.text(self, p + Vector2(54, 31), RUN[i][1], 26, UiKit.ICE, UiKit.ITALIC)
		UiKit.para(self, p + Vector2(54, 44), RUN[i][2], w - 54, 18, UiKit.DIM, UiKit.BODY)
func _sign(at: Vector2, s: float, k: int) -> void:
	var col: Color = Foe.WARN[k]; draw_circle(at, s, Color(.02, .01, .05, .9), true, -1, true); draw_arc(at, s, 0, TAU, 40, col, maxf(1.5, s * .11), true)
	if SIGNS[k][1] == "!": UiKit.text(self, at + Vector2(0, s * .56), "!", s * 1.55, col, UiKit.DISP, UiKit.C)
	else: UiIcons.draw(self, SIGNS[k][1], Rect2(at - Vector2.ONE * s * .62, Vector2.ONE * s * 1.24), col)
func _signs(r: Rect2) -> void:
	UiKit.label(self, r.position + Vector2(0, 14), "THE SIGN OVER AN ENEMY SAYS WHAT COMES NEXT. WHEN THE RING HAS CLOSED, IT HAPPENS", 15, UiKit.ICE, UiKit.L, 0.04); var w := (r.size.x - 60) / 4
	for i in 4: var p := r.position + Vector2(i * (w + 20), 36); _sign(p + Vector2(28, 30), 26, i); UiKit.text(self, p + Vector2(66, 40), SIGNS[i][0], 27, Foe.WARN[i], UiKit.ITALIC); UiKit.para(self, p + Vector2(0, 66), SIGNS[i][2], w, 17, UiKit.DIM, UiKit.BODY)
	var top := r.position.y + 172; var n := 9; var cw := r.size.x / n; var ch := (r.end.y - top) / 3.0; var k := 0
	for id in WHO:
		if not _faces.has(id): _faces[id] = load("res://ui/enemies/%s.png" % id)
		var q := Vector2(r.position.x + (k % n) * cw, top + (k / n) * ch); var b := Rect2(q + Vector2(4, 4), Vector2(cw - 8, ch - 8)); var h := minf(b.size.y - 34, b.size.x - 8); UiKit.fill(self, UiKit.shape(b, 10), Color(.09, .08, .17, .75), Color(.03, .02, .07, .75))
		draw_texture_rect(_faces[id], Rect2(b.get_center().x - h / 2, b.position.y + 3, h, h), false); var ti: String = EnemyDB.LIST[id].title; UiKit.text(self, Vector2(b.get_center().x, b.end.y - 9), ti, UiKit.fit(ti, b.size.x - 10, 16), UiKit.ICE, UiKit.BOLD, UiKit.C)
		for j in WHO[id].size(): _sign(b.position + Vector2(14, 14 + j * 24), 10.5, WHO[id][j])
		k += 1
func _heal(r: Rect2, c: Color) -> void:
	var w := (r.size.x - 48) / 2; var y := r.position.y
	for i in HEAL.size():
		var x := r.position.x + (0.0 if i == 0 else w + 48); var l: Array = HEAL[i][1]
		if i == 1: y = r.position.y
		UiKit.label(self, Vector2(x, y + 18), HEAL[i][0], 16, c); y += 30
		for e in l:
			var h := r.size.y * (0.155 if i == 0 else 0.125) if e[3] else r.size.y * 0.085
			UiIcons.draw(self, e[0], Rect2(Vector2(x, y + 4), Vector2(34, 34)), c.lightened(0.3)); UiKit.text(self, Vector2(x + 50, y + 29), e[1], 23, UiKit.ICE, UiKit.ITALIC); UiKit.text(self, Vector2(x + w, y + 29), e[2], 21, c, UiKit.ITALIC, UiKit.R)
			if e[3]: UiKit.para(self, Vector2(x + 50, y + 39), e[3], w - 50, 17, UiKit.DIM, UiKit.BODY)
			y += h
func _keys(r: Rect2, c: Color) -> void:
	var l := Controls.NAMES.keys() + ["pause"]; var half := ceili(l.size() / 2.0); var h := minf(50.0, r.size.y / half); var w := (r.size.x - 60) / 2
	for i in l.size():
		var p := r.position + Vector2((i / half) * (w + 60), (i % half) * h); var s := Controls.label(l[i]); var kw := maxf(32.0, UiKit.width(s, 16) + 22.4)
		UiKit.text(self, p + Vector2(0, h * 0.5 + 7), Controls.NAMES.get(l[i], "Pause"), 21, UiKit.ICE, UiKit.BODY); UiKit.key(self, p + Vector2(w - kw, h * 0.5 - 16), s, 32, c)
