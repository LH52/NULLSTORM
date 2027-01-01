class_name UpgradeDB
## STUB, the upgrades agent fills this. Each entry: {title, text, rarity 0..4, tags, max, icon}
const LIST := {
	"damage": {"title": "RAW POWER", "text": "+20% damage", "rarity": 0, "tags": ["damage"], "max": 99},
	"speed": {"title": "AFTERBURN", "text": "+12% speed", "rarity": 0, "tags": ["move"], "max": 99},
	"firerate": {"title": "TRIGGER STORM", "text": "+15% fire rate", "rarity": 0, "tags": ["damage"], "max": 99},
}
static func roll(count: int, _opts := {}) -> Array:       ## ids for a choice. opts: {min_rarity, tags, kind: "upgrade"|"corrupted"|"weapon"}
	var k := LIST.keys(); k.shuffle(); return k.slice(0, count)
static func card(id: String) -> Dictionary:               ## what the UI shows: {id,title,text,rarity,tags,stacks,max,icon,color}
	var c: Dictionary = LIST[id].duplicate(); c.id = id; c.stacks = Game.run.upgrades.get(id, 0); return c
static func take(id: String) -> void:
	Game.run.upgrades[id] = Game.run.upgrades.get(id, 0) + 1
	match id:
		"damage": Game.player.stats.pct("damage", 0.2)
		"speed": Game.player.stats.pct("speed", 0.12)
		"firerate": Game.player.stats.pct("fire_rate", 0.15)
	Events.upgrade_taken.emit(id, Game.run.upgrades[id])
