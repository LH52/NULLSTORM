class_name WeaponDB
const LIST := {
	"pulse": {"path": "res://weapons/types/pulse.gd", "title": "TWIN PULSARS", "text": "Fast bolts from both hands.", "color": Color(0, 1, 1), "unlock": 0},
}
static func make(id: String) -> Weapon:
	var w: Weapon = load(LIST[id].path).new(); w.id = id; w.title = LIST[id].title; w.color = LIST[id].color; return w
