class_name Meta
## Permanent upgrades, paid with stardust. cost: one price per level
const LIST := {
	"body": {"title": "STORM BODY", "text": "+8 max health per level.", "max": 5, "cost": [20, 35, 55, 80, 110], "icon": "heart"},
	"power": {"title": "OLD GRUDGE", "text": "+4% damage per level.", "max": 5, "cost": [25, 40, 60, 90, 120], "icon": "bullet"},
	"speed": {"title": "LIGHTER BONES", "text": "+3% speed per level.", "max": 3, "cost": [25, 50, 80], "icon": "boot"},
	"reroll": {"title": "SECOND OPINION", "text": "+1 reroll per run and level.", "max": 3, "cost": [30, 70, 130], "icon": "dice"},
	"luck": {"title": "BORN LUCKY", "text": "+0.4 luck per level.", "max": 3, "cost": [40, 80, 140], "icon": "dice"},
	"purse": {"title": "INHERITANCE", "text": "Start with 40 credits per level.", "max": 3, "cost": [20, 45, 80], "icon": "coin"},
	"headstart": {"title": "HEAD START", "text": "Start with 1 random upgrade per level.", "max": 2, "cost": [90, 200], "icon": "star"},
	"revive": {"title": "UNFINISHED BUSINESS", "text": "Once per run, death says no.", "max": 1, "cost": [220], "icon": "skull"},
	"dash": {"title": "RESTLESS", "text": "Dashes recharge 10% faster per level.", "max": 3, "cost": [20, 45, 75], "icon": "boot"},
	"drive": {"title": "HOT START", "text": "Start with 30% Overdrive per level.", "max": 3, "cost": [25, 50, 85], "icon": "crown"},
	"repair": {"title": "SELF REPAIR", "text": "+10% healing per level.", "max": 3, "cost": [25, 45, 70], "icon": "heart"},
	"trade": {"title": "FRIENDS IN DARK PLACES", "text": "+7% credits per level.", "max": 3, "cost": [30, 55, 90], "icon": "coin"},
}
static func level(id: String) -> int: return int(Save.meta.unlocks.get("meta:" + id, 0))
static func cost(id: String) -> int:            ## price of the next level, -1 when complete
	return LIST[id].cost[level(id)] if level(id) < LIST[id].max else -1
static func buy(id: String) -> bool:
	var c := cost(id)
	if c < 0 or Save.meta.stardust < c: return false
	Save.meta.stardust -= c; Save.meta.unlocks["meta:" + id] = level(id) + 1; Save.store(); return true
static func apply(p: Player) -> void:
	var s := p.stats
	s.add("max_hp", 8.0 * level("body")); s.pct("damage", 0.04 * level("power")); s.pct("speed", 0.03 * level("speed")); s.add("luck", 0.4 * level("luck")); s.pct("dash_recharge", 0.1 * level("dash"))
	s.pct("heal_mult", 0.1 * level("repair")); s.pct("credits", 0.07 * level("trade")); s.add("revives", float(level("revive")))
	Game.run.rerolls += level("reroll"); Game.run.credits += 40 * level("purse")
	if level("drive") > 0: _charge.call_deferred(0.3 * level("drive"))
	for i in level("headstart"):
		var l := UpgradeDB.roll(1, {}); if l: UpgradeDB.take(l[0])
static func _charge(x: float) -> void:            # Style resets itself at the start of the run
	await Engine.get_main_loop().process_frame
	Style.charge = maxf(Style.charge, x)
