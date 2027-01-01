class_name Elites
## Makes an enemy elite before it enters the scene: more health, a twist, a crown, a name.
const KINDS := {
	"volatile": {"title": "VOLATILE", "color": Color(1.0, 0.45, 0.05), "text": "Bursts into rings of fire"},
	"vampiric": {"title": "VAMPIRIC", "color": Color(1.0, 0.02, 0.15), "text": "Your wounds heal it. Stay out of its tether"},
	"hasted": {"title": "HASTED", "color": Color(1.0, 0.95, 0.2), "text": "Lives in fast forward"},
	"mirrored": {"title": "MIRRORED", "color": Color(0.75, 0.95, 1.0), "text": "Returns bullets. Punch the mirror"},
	"gravity": {"title": "COLLAPSING", "color": Color(0.5, 0.15, 1.0), "text": "Pulls you in"},
	"splitting": {"title": "SPLITTING", "color": Color(0.3, 1.0, 0.25), "text": "Kill one, get two"},
	"storm": {"title": "STORMBOUND", "color": Color(0.2, 0.55, 1.0), "text": "Lightning runs between it and its friends"},
	"phantom": {"title": "PHANTOM", "color": Color(0.35, 1.0, 0.85), "text": "Fades out of sight"},
	"colossal": {"title": "COLOSSAL", "color": Color(1.0, 0.25, 0.65), "text": "Too big. Shakes the floor"},
}
static func apply(e: Enemy, which := "") -> void:
	var k: String = which if KINDS.has(which) else KINDS.keys().pick_random()
	if k == "splitting" and not ResourceLoader.exists(EnemyDB.LIST.get(e.id, {}).get("path", "")): k = "volatile"
	if k == "colossal" and e.radius > 1.7: k = "hasted"
	e.elite = k; e.max_hp *= 2.3; e.credits = e.credits * 3 + 6
	if k == "colossal": e.max_hp *= 1.7; _grow(e, 1.75); e.speed *= .85; e.knock_resist = maxf(e.knock_resist, .8)
	else: _grow(e, 1.2)
	if e is Foe:
		var f := e as Foe; var a := EliteAura.new(); a.foe = f; a.kind = k; f.aura = a; f.poise *= 1.3; f.title = KINDS[k].title + " " + f.title
		if k == "hasted": f.haste = 1.55
static func _grow(e: Enemy, s: float) -> void: e.full_scale *= s; e.radius *= lerpf(1.0, s, .8); e.height *= s
