class_name Beast extends RefCounted
## A body on four legs with a head, a jaw and a tail. Same idea as Rig: pose({...}) says everything.
var foe: Foe
var body: Node3D
var head: Node3D
var jaw: Node3D
var tail: Node3D
var y := 1.0
var _neck := Vector3.ZERO
var _c := {"pitch": 0.0, "roll": 0.0, "drop": 0.0, "push": 0.0, "nod": 0.0, "turn": 0.0, "jaw": 0.0, "wag": 0.0}
## o: y (height of the spine) front, back (z of the legs) gap leg [a, b] neck jaw tail (places) stride time lift. m: body head jaw thigh shin (tail, thigh_b, shin_b)
static func make(f: Foe, o: Dictionary, m: Dictionary) -> Beast:
	var b := Beast.new(); b.foe = f; b.y = o.y; b.body = f.pivot(f.model, Vector3(0, b.y, 0)); f.part(b.body, m.body); b._neck = o.neck; b.head = f.pivot(b.body, b._neck); f.part(b.head, m.head); b.jaw = f.pivot(b.head, o.get("jaw", Vector3.ZERO)); f.part(b.jaw, m.jaw)
	if m.has("tail"): b.tail = f.pivot(b.body, o.tail); f.part(b.tail, m.tail)
	for i in 4:
		var x := -1.0 if i % 2 == 0 else 1.0; var rear := i > 1; var z: float = o.back if rear else -o.front; var g: float = o.gap * x; var lg: Array = o.leg
		var l := Leg.own(f, Vector3(g, b.y + o.get("hip", -.05), z), Vector3(g * 1.1, 0, z), lg[0], lg[1], m.get("thigh_b", m.thigh) if rear else m.thigh, m.get("shin_b", m.shin) if rear else m.shin, Vector3(0, 0, -1 if rear else 1)); l.group = (i + (1 if rear else 0)) % 2; l.stride = o.get("stride", .7); l.time = o.get("time", .11); l.lift = o.get("lift", .3)
	return b
func pose(p: Dictionary, delta: float, rate := 10.0) -> void:
	var q := 1.0 - exp(-delta * rate); var run := clampf(foe.flat(foe.velocity).length() / maxf(foe.speed, 4.0), 0.0, 1.5); var gal := sin(foe.age * 11.0) * run
	for k in _c: _c[k] = lerpf(_c[k], p.get(k, 0.0), q)
	body.position = Vector3(0, y - _c.drop + gal * .06, -_c.push); body.rotation = Vector3(_c.pitch + gal * .05, 0, _c.roll); head.rotation = Vector3(-_c.pitch * .7 + _c.nod - gal * .06, _c.turn, 0); jaw.rotation.x = -_c.jaw
	if tail: tail.rotation = Vector3(.15 * gal + _c.wag, sin(foe.age * 4.0) * .3, 0)
	for l in foe.legs: l.hip.y = y - _c.drop - .05 + l.rest.z * -sin(_c.pitch)
