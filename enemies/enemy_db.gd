class_name EnemyDB
## Every enemy. kind: where it spawns. cost: what the director pays. from: first depth (rooms, 4 per sector). weight: how often
const LIST := {
	"husk": {"path": "res://enemies/types/husk.gd", "title": "GHOUL", "kind": "ground", "cost": 2, "from": 0, "weight": 10.0},
	"lancer": {"path": "res://enemies/types/lancer.gd", "title": "RIFLEMAN", "kind": "ground", "cost": 3, "from": 0, "weight": 7.0},
	"knight": {"path": "res://enemies/types/knight.gd", "title": "KNIGHT", "kind": "ground", "cost": 5, "from": 1, "weight": 6.0},
	"bumper": {"path": "res://enemies/types/bumper.gd", "title": "BOXER", "kind": "ground", "cost": 2, "from": 1, "weight": 4.0},
	"bomber": {"path": "res://enemies/types/bomber.gd", "title": "BOMB", "kind": "ground", "cost": 3, "from": 1, "weight": 6.0},
	"skitter": {"path": "res://enemies/types/skitter.gd", "title": "SPIDER", "kind": "ground", "cost": 4, "from": 2, "weight": 6.0},
	"bulwark": {"path": "res://enemies/types/bulwark.gd", "title": "GUARD", "kind": "ground", "cost": 6, "from": 4, "weight": 5.0},
	"splitter": {"path": "res://enemies/types/splitter.gd", "title": "SLIME", "kind": "ground", "cost": 5, "from": 4, "weight": 5.0},
	"seraph": {"path": "res://enemies/types/seraph.gd", "title": "ARCHANGEL", "kind": "air", "cost": 5, "from": 5, "weight": 4.5},
	"juggernaut": {"path": "res://enemies/types/juggernaut.gd", "title": "GORILLA", "kind": "ground", "cost": 12, "from": 6, "weight": 3.0},
	"weaver": {"path": "res://enemies/types/weaver.gd", "title": "MEDUSA", "kind": "air", "cost": 6, "from": 8, "weight": 3.0},
	"eel": {"path": "res://enemies/types/eel.gd", "title": "DRAGON", "kind": "air", "cost": 9, "from": 8, "weight": 3.5},
	"herald": {"path": "res://enemies/types/herald.gd", "title": "NECROMANCER", "kind": "air", "cost": 8, "from": 9, "weight": 3.0},
	"obelisk": {"path": "res://enemies/types/obelisk.gd", "title": "TOTEM", "kind": "air", "cost": 10, "from": 10, "weight": 2.5},
	"echo": {"path": "res://enemies/types/echo.gd", "title": "RIVAL", "kind": "air", "cost": 8, "from": 12, "weight": 3.0},
	"glitcher": {"path": "res://enemies/types/glitcher.gd", "title": "SHADOW", "kind": "ground", "cost": 8, "from": 12, "weight": 3.5},
	"titan": {"path": "res://enemies/types/titan.gd", "title": "MECH", "kind": "ground", "cost": 30, "from": 13, "weight": 1.2},
	"razor": {"path": "res://enemies/types/razor.gd", "title": "MANTIS", "kind": "air", "cost": 7, "from": 16, "weight": 4.0},
	"maw": {"path": "res://enemies/types/maw.gd", "title": "GLUTTON", "kind": "air", "cost": 13, "from": 16, "weight": 2.5},
	"grenadier": {"path": "res://enemies/types/grenadier.gd", "title": "GRENADIER", "kind": "ground", "cost": 4, "from": 2, "weight": 6.0},
	"gunner": {"path": "res://enemies/types/gunner.gd", "title": "BREACHER", "kind": "ground", "cost": 5, "from": 3, "weight": 6.0},
	"flamer": {"path": "res://enemies/types/flamer.gd", "title": "PYRO", "kind": "ground", "cost": 5, "from": 5, "weight": 5.0},
	"harpooner": {"path": "res://enemies/types/harpooner.gd", "title": "DIVER", "kind": "ground", "cost": 7, "from": 6, "weight": 4.5},
	"gargoyle": {"path": "res://enemies/types/gargoyle.gd", "title": "GARGOYLE", "kind": "air", "cost": 4, "from": 1, "weight": 6.0},
	"hound": {"path": "res://enemies/types/hound.gd", "title": "DIRE WOLF", "kind": "ground", "cost": 3, "from": 0, "weight": 7.0},
	"charger": {"path": "res://enemies/types/charger.gd", "title": "RHINO", "kind": "ground", "cost": 9, "from": 4, "weight": 4.0},
	"cyclops": {"path": "res://enemies/types/cyclops.gd", "title": "OGRE", "kind": "ground", "cost": 16, "from": 7, "weight": 2.5},
}
static func make(id: String) -> Enemy:
	var e: Enemy = load(LIST[id].path).new(); e.id = id; e.speed *= Game.pace.enemy; return e
