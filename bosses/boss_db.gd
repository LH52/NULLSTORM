class_name BossDB
## One boss per sector. Each is an Enemy subclass with is_boss = true (so hp is not scaled automatically; use Game.enemy_hp_mult() yourself).
const LIST := [
	{"path": "res://enemies/types/grunt.gd", "title": "TEST BOSS", "sub": "STUB"},
]
static func make(sector: int) -> Enemy:
	var e: Enemy = load(LIST[sector % LIST.size()].path).new(); e.id = "boss%d" % sector; e.is_boss = true; return e
