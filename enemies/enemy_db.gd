class_name EnemyDB
## Every enemy. kind: where it spawns. cost: what the director pays. from: first depth (rooms, 4 per sector). weight: how often
const LIST := {
	"grunt": {"path": "res://enemies/types/grunt.gd", "kind": "ground", "cost": 2, "from": 0, "weight": 10.0},
}
static func make(id: String) -> Enemy:
	var e: Enemy = load(LIST[id].path).new(); e.id = id; return e
