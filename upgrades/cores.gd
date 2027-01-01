class_name Cores
## Characters: each has a passive (core_<id> in mods/core_mods.gd), its own numbers, and a twist.
const LIST := {
	"vanguard": {"title": "VANGUARD", "text": "Keep killing, keep climbing.", "unlock": 0, "color": Color(0, 1, 1), "icon": "star",
		"perks": ["Each kill: +2.5% damage and +1.5% speed, 10 times. Fades after 4 s.", "+1 reroll per run", "No weakness. No excuse."]},
	"berserk": {"title": "BERSERK", "text": "The closer to death, the better it gets.", "unlock": 80, "color": Color(1, 0.1, 0.2), "icon": "fist",
		"perks": ["Under half health: x1.5 damage", "Melee and slam kills heal 8 and explode", "+40% melee and slam damage", "Guns overheat 30% faster"]},
	"chrono": {"title": "CHRONO", "text": "Time is a weapon. Yours.", "unlock": 140, "color": Color(0.4, 0.7, 1), "icon": "clock",
		"perks": ["Starts with NOT TODAY: Focus turns bullets around", "+80% Focus, kills refill it, x1.3 damage in Focus", "One dash less"]},
	"graviton": {"title": "GRAVITON", "text": "Everything falls. Toward you.", "unlock": 200, "color": Color(0.65, 0.2, 1), "icon": "hole",
		"perks": ["Every 10th kill opens a black hole. Slams pull.", "Starts with a LITTLE MOON", "+1 air jump", "-10% speed"]},
	"oracle": {"title": "ORACLE", "text": "One of them is already dead. It just doesn't know.", "unlock": 260, "color": Color(1, 0.85, 0.2), "icon": "eye",
		"perks": ["One enemy is chosen: every hit on it is critical", "Each chosen kill: +3% critical damage for the whole run", "+10% critical chance", "-20% normal damage"]},
	"glitch": {"title": "GL1TCH", "text": "Nobody tested this.", "unlock": 320, "color": Color(0.3, 1, 0.5), "icon": "dice",
		"perks": ["Every 2nd room: a free random upgrade", "Each room: +60% of one thing, -20% of another", "Starts with a random epic upgrade", "-25 max health"]},
}
static func apply(id: String, p: Player) -> void:
	if not LIST.has(id): id = "vanguard"
	var fx := Effects.of(p); var s := p.stats
	p.add_child(Achievements.new())
	Meta.apply(p)
	fx.activate("core_" + id)
	match id:
		"vanguard": Game.run.rerolls += 1
		"berserk": s.pct("melee_damage", 0.4); s.pct("slam_damage", 0.4); s.mul("heat", 1.3)
		"chrono": s.pct("focus_max", 0.8); s.add("dashes", -1.0); UpgradeDB.take("nottoday")
		"graviton": s.add("air_jumps", 1.0); s.mul("speed", 0.9); UpgradeDB.take("moon")
		"oracle": s.add("crit_chance", 0.1); s.mul("damage", 0.8); s.add("crit_mult", 0.5)
		"glitch": s.add("max_hp", -25.0); UpgradeDB.take(UpgradeDB._pick("upgrade", 2, UpgradeDB.LIST.keys().filter(func(k): return UpgradeDB.LIST[k].rarity != 2), [], {}))
	p.hp = s.v("max_hp")
