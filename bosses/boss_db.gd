class_name BossDB
## One boss per sector. Each is a Boss (an Enemy with is_boss = true) and scales its own health, see Boss.hp_for().
const LIST := [
	{"path": "res://bosses/ouroboros.gd", "title": "OUROBOROS", "sub": "THE NEON SERPENT"},
	{"path": "res://bosses/king.gd", "title": "THE SHATTERED KING", "sub": "HE WEARS THE MOON HE BROKE"},
	{"path": "res://bosses/choir.gd", "title": "THE CHOIR", "sub": "FOUR THOUSAND VOICES, ONE HUNGER"},
	{"path": "res://bosses/helios.gd", "title": "HELIOS", "sub": "THE DYING SUN"},
	{"path": "res://bosses/null.gd", "title": "THE NULL", "sub": "IT HAS BEEN WATCHING"},
]
static func make(sector: int) -> Enemy:
	var i := sector % LIST.size(); var e: Boss = load(LIST[i].path).new(); e.id = "boss%d" % i; e.is_boss = true; e.sector = i; e.title = LIST[i].title; e.sub = LIST[i].sub; return e
