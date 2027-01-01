class_name Hit extends RefCounted
## One instance of damage. Build it, then give it to Combat.
var damage := 1.0
var crit := false
var can_crit := true
var source := ""              ## weapon id, "melee", "slam", "parry", "upgrade:xyz", "enemy"
var element := ""             ## "", "fire", "ice", "shock", "void"
var pos := Vector3.ZERO
var dir := Vector3.FORWARD
var knock := 0.0
var depth := 0                ## 0 = direct from the player. Effects that deal damage use depth+1, and nothing procs above 2
var proc := 1.0               ## chance multiplier for on-hit effects (fast weapons are lower)
var weak := false             ## hit a weak spot
var killed := false

static func make(dmg: float, src := "", p := Vector3.ZERO, d := Vector3.FORWARD) -> Hit:
	var h := Hit.new()
	h.damage = dmg; h.source = src; h.pos = p; h.dir = d
	return h

func child(dmg: float, src: String) -> Hit:
	var h := Hit.make(dmg, src, pos, dir)
	h.depth = depth + 1; h.element = element; h.proc = proc * 0.5
	return h
