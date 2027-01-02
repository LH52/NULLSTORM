class_name EnemyDB
## Every enemy. kind: where it spawns. cost: what the director pays. from: first depth (rooms, 4 per sector). weight: how often
const LIST := {
	"husk": {"path": "res://enemies/types/husk.gd", "title": "HUSK", "kind": "ground", "cost": 2, "from": 0, "weight": 10.0},
	"lancer": {"path": "res://enemies/types/lancer.gd", "title": "LANCER", "kind": "ground", "cost": 3, "from": 0, "weight": 7.0},
	"wisp": {"path": "res://enemies/types/wisp.gd", "title": "WISP", "kind": "air", "cost": 2, "from": 0, "weight": 8.0},
	"bumper": {"path": "res://enemies/types/bumper.gd", "title": "BUMPER", "kind": "ground", "cost": 2, "from": 1, "weight": 4.0},
	"bomber": {"path": "res://enemies/types/bomber.gd", "title": "BOMBER", "kind": "ground", "cost": 3, "from": 1, "weight": 6.0},
	"skitter": {"path": "res://enemies/types/skitter.gd", "title": "SKITTER", "kind": "ground", "cost": 4, "from": 2, "weight": 6.0},
	"bulwark": {"path": "res://enemies/types/bulwark.gd", "title": "BULWARK", "kind": "ground", "cost": 6, "from": 4, "weight": 5.0},
	"splitter": {"path": "res://enemies/types/splitter.gd", "title": "FRACTURE", "kind": "ground", "cost": 5, "from": 4, "weight": 5.0},
	"seraph": {"path": "res://enemies/types/seraph.gd", "title": "SERAPH", "kind": "air", "cost": 5, "from": 5, "weight": 4.5},
	"juggernaut": {"path": "res://enemies/types/juggernaut.gd", "title": "JUGGERNAUT", "kind": "ground", "cost": 12, "from": 6, "weight": 3.0},
	"weaver": {"path": "res://enemies/types/weaver.gd", "title": "WEAVER", "kind": "air", "cost": 6, "from": 8, "weight": 3.0},
	"eel": {"path": "res://enemies/types/eel.gd", "title": "RIFT EEL", "kind": "air", "cost": 9, "from": 8, "weight": 3.5},
	"herald": {"path": "res://enemies/types/herald.gd", "title": "HERALD", "kind": "air", "cost": 8, "from": 9, "weight": 3.0},
	"obelisk": {"path": "res://enemies/types/obelisk.gd", "title": "OBELISK", "kind": "air", "cost": 10, "from": 10, "weight": 2.5},
	"echo": {"path": "res://enemies/types/echo.gd", "title": "ECHO", "kind": "air", "cost": 8, "from": 12, "weight": 3.0},
	"glitcher": {"path": "res://enemies/types/glitcher.gd", "title": "GLITCH", "kind": "air", "cost": 8, "from": 12, "weight": 3.5},
	"titan": {"path": "res://enemies/types/titan.gd", "title": "TITAN", "kind": "ground", "cost": 30, "from": 13, "weight": 1.2},
	"razor": {"path": "res://enemies/types/razor.gd", "title": "RAZOR", "kind": "air", "cost": 7, "from": 16, "weight": 4.0},
	"maw": {"path": "res://enemies/types/maw.gd", "title": "MAW", "kind": "air", "cost": 13, "from": 16, "weight": 2.5},
}
static func make(id: String) -> Enemy:
	var e: Enemy = load(LIST[id].path).new(); e.id = id; e.speed *= Game.pace.enemy; return e
