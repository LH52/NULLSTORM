class_name UiIcons
## Vector icons on a 24 x 24 grid. Commands, separated by ";":
##  l open line, p closed shape (tinted inside), f solid shape, c circle "x,y,r", d solid dot "x,y,r", a arc "x,y,r,from,to" in degrees. l2 etc: thin line
const LIST := {
	"bolt": "p 13.5,2 5,13.5 11,13.5 9.5,22 19,9.5 12.5,9.5",
	"bomb": "c 10.5,14,7.5;l 15.8,8.7 18,6.5;l 18,6.5 20.5,7.2;l 19,2.5 19,4;l 22.5,5 21.2,5.5;a 10.5,14,4,180,260",
	"boot": "p 7,3 13,3 13,11 20,14.5 21.5,19 7,19;l 7,8 13,8;l 2,8 4.5,8;l 1.5,12.5 4.5,12.5;l 2,17 4.5,17",
	"bug": "p 12,7 16,10 16,16 12,21 8,16 8,10;c 12,5,2.4;l 8,11 3.5,8;l 16,11 20.5,8;l 8,14 3,14.5;l 16,14 21,14.5;l 8.5,17 5,20.5;l 15.5,17 19,20.5;l 12,10 12,18",
	"bullet": "p 15,3 21,3 21,9 12.5,17.5 6.5,11.5;l 6.5,11.5 12.5,17.5;l 3,15 6,18;l 2.5,19.5 4.5,21.5;l 9.5,8.5 15.5,14.5",
	"clock": "c 12,12,9.2;l 12,6.5 12,12 16,14.5;d 12,12,1.2;l 12,2.8 12,4.4;l 21.2,12 19.6,12;l 12,21.2 12,19.6;l 2.8,12 4.4,12",
	"coin": "p 8,3 16,3 21,8 21,16 16,21 8,21 3,16 3,8;f 12,7 16,12 12,17 8,12",
	"crown": "p 3,7 7.8,12 12,4 16.2,12 21,7 19,19 5,19;l 5,22 19,22;d 12,15.5,1.5",
	"dice": "p 12,2 21,7 21,17 12,22 3,17 3,7;l 3,7 12,12 21,7;l 12,12 12,22;d 12,7,1.3;d 7.5,14,1.3;d 16.5,12.5,1.2;d 16.5,17,1.2",
	"eye": "p 1.5,12 7,6 12,4.5 17,6 22.5,12 17,18 12,19.5 7,18;c 12,12,4;d 12,12,1.8",
	"fist": "p 5,9 8,5.5 18,5.5 20.5,8 20.5,14 17,18.5 17,21.5 8,21.5 8,18 5,15;l 9,5.5 9,10.5;l 12.8,5.5 12.8,10.5;l 16.6,5.5 16.6,10.5;l 5,12.5 13,12.5 13,15.5",
	"flame": "p 12.5,1.5 13.5,7 18,10 19,15 16.5,20 12,22.5 7.5,20 5,15.5 6.5,10.5 8.5,13 11,8;p 12,13 14.5,16.5 12,20 9.5,16.5",
	"ghost": "p 4,21.5 4,10 7,4.5 12,2.5 17,4.5 20,10 20,21.5 17,18.5 14.5,21.5 12,18.5 9.5,21.5 7,18.5;d 9,10.5,1.6;d 15,10.5,1.6",
	"heart": "p 12,21 3,12 2.5,7.5 5.5,4 9,4 12,7 15,4 18.5,4 21.5,7.5 21,12;l 6,12 9,12 10.5,9 13,15 14.5,12 18,12",
	"hole": "c 12,12,4.2;d 12,12,2.8;a 12,12,7.6,20,150;a 12,12,7.6,200,330;a 12,12,10.6,70,190;a 12,12,10.6,250,370",
	"hook": "l 12,1.5 12,8;c 12,9.5,1.8;l 12,11.5 12,21.5;l 3.5,13 5,18.5 12,21.5 19,18.5 20.5,13;l 1.5,16 3.5,13 6.5,14.5;l 17.5,14.5 20.5,13 22.5,16",
	"ice": "l 12,1.5 12,22.5;l 2.9,6.7 21.1,17.3;l 2.9,17.3 21.1,6.7;l 9,3.5 12,6.5 15,3.5;l 9,20.5 12,17.5 15,20.5;l 2.5,10.5 6.6,9.4 5.5,5.2;l 21.5,13.5 17.4,14.6 18.5,18.8;l 5.5,18.8 6.6,14.6 2.5,13.5;l 18.5,5.2 17.4,9.4 21.5,10.5",
	"moon": "p 15,2.5 9,4 5,8.5 4.5,14 7.5,19 12.5,21.5 18,20.5 20.5,18 15.5,17 12,13 12,7.5;d 19,6,1.3;d 21.5,11,0.9",
	"note": "l 9,18 9,4 20,2 20,15.5;l 9,8 20,6;d 6.2,18.5,3.3;d 17.2,16,3.3",
	"shield": "p 12,1.5 21,5 20,14 12,22.5 4,14 3,5;p 12,6 16.5,8 16,13 12,17.5",
	"skull": "p 5,15 3,11 4,6 8,2.5 16,2.5 20,6 21,11 19,15 16.5,16.5 16.5,21 7.5,21 7.5,16.5;f 6.5,9.5 10.5,10.5 9.5,13.5 7,13;f 17.5,9.5 13.5,10.5 14.5,13.5 17,13;l 10.5,18 10.5,21;l 13.5,18 13.5,21",
	"star": "p 12,1.5 14.8,8.8 22.5,9.2 16.5,14 18.6,21.5 12,17.3 5.4,21.5 7.5,14 1.5,9.2 9.2,8.8",
	"sun": "c 12,12,4.8;d 12,12,2;l 12,1.5 12,4.2;l 12,19.8 12,22.5;l 1.5,12 4.2,12;l 19.8,12 22.5,12;l 4.6,4.6 6.5,6.5;l 17.5,17.5 19.4,19.4;l 4.6,19.4 6.5,17.5;l 17.5,6.5 19.4,4.6",
	"wave": "a 12,20,4.5,200,340;a 12,20,9.5,205,335;a 12,20,14.5,212,328;d 12,19.5,1.8",
	"wing": "p 2.5,4.5 21.5,7.5 15,11 18,12 11.5,14 14,15.5 8,16.5 8.5,20;l 2.5,4.5 10,10.5",
	"fight": "l 3,3 16.5,16.5;l 21,3 7.5,16.5;l 13.5,19.5 19.5,13.5;l 4.5,13.5 10.5,19.5;l 17.5,17.5 21,21;l 6.5,17.5 3,21",
	"elite": "p 3,7 7.8,12 12,4 16.2,12 21,7 19,16 5,16;f 8,18.5 16,18.5 12,22.5",
	"horde": "p 12,10 15,13 12,18 9,13;p 5,3 7.5,5.5 5,9.5 2.5,5.5;p 19,3 21.5,5.5 19,9.5 16.5,5.5;p 5,14.5 7.5,17 5,21 2.5,17;p 19,14.5 21.5,17 19,21 16.5,17;d 12,4.5,1.5",
	"trial": "p 12,2 21.5,20 2.5,20;l 12,8 12,14;d 12,17,1.2",
	"weapon": "p 2,8 20,8 22,10.5 20,13 12,13 10.5,16 7.5,16 6.5,21 3,21 4.5,13 2,13;l 12,10.5 18,10.5",
	"shop": "p 4,8 20,8 21,21.5 3,21.5;a 12,8,4.5,180,360;f 12,11.5 15,14.8 12,18 9,14.8",
	"boss": "p 12,2 16,6 21.5,4 19.5,11 21.5,16 15.5,17 12,22.5 8.5,17 2.5,16 4.5,11 2.5,4 8,6;p 7.5,11.5 12,9 16.5,11.5 12,14;d 12,11.5,1.1",
	"heal": "p 8.5,2.5 15.5,2.5 15.5,8.5 21.5,8.5 21.5,15.5 15.5,15.5 15.5,21.5 8.5,21.5 8.5,15.5 2.5,15.5 2.5,8.5 8.5,8.5",
	"reroll": "a 12,12,8.5,200,345;a 12,12,8.5,20,165;f 22.5,7 21.2,13 16.5,9.5;f 1.5,17 2.8,11 7.5,14.5",
	"stardust": "p 12,1 14.6,9.4 23,12 14.6,14.6 12,23 9.4,14.6 1,12 9.4,9.4",
	"lock": "p 4.5,10.5 19.5,10.5 19.5,21.5 4.5,21.5;a 12,9.5,5,180,360;l 7,9.5 7,10.5;l 17,9.5 17,10.5;d 12,15.5,1.8",
	"check": "l 3.5,12.5 9.5,18.5 20.5,5.5",
	"time": "l 5,2 19,2;l 5,22 19,22;p 6.5,2 17.5,2 17.5,6.5 12,12 6.5,6.5;p 6.5,22 17.5,22 17.5,17.5 12,12 6.5,17.5",
	"depth": "p 12,2 22,7.5 12,13 2,7.5;l 2,12 12,17.5 22,12;l 2,16.5 12,22 22,16.5",
	"core": "p 12,1.5 21,6.8 21,17.2 12,22.5 3,17.2 3,6.8;p 12,7 16.3,9.5 16.3,14.5 12,17 7.7,14.5 7.7,9.5;d 12,12,1.5",
	"vanguard": "p 12,1.5 20.5,7 18.5,17 12,22.5 5.5,17 3.5,7;l 7.5,10 12,13.5 16.5,10;l 12,13.5 12,18",
	"damage": "c 12,12,7;l 12,1.5 12,7;l 12,17 12,22.5;l 1.5,12 7,12;l 17,12 22.5,12;d 12,12,1.6",
	"summon": "p 12,7 16,9.5 16,14.5 12,17 8,14.5 8,9.5;l 8,9.5 2.5,6;l 16,9.5 21.5,6;l 8,14.5 2.5,18;l 16,14.5 21.5,18;l 1,8 2.5,6 5,5.5;l 23,8 21.5,6 19,5.5",
	"evolve": "p 12,1.5 20,10 15.5,10 15.5,15 8.5,15 8.5,10 4,10;l 8.5,18 15.5,18;l 8.5,21.5 15.5,21.5",
	"gem": "p 7,3.5 17,3.5 22,9.5 12,21.5 2,9.5;l 2,9.5 22,9.5;l 7,3.5 9,9.5 12,21.5 15,9.5 17,3.5",
	"weapon:pulse": "p 2,5.5 15,5.5 18,7.7 15,10 2,10;p 6,14 19,14 22,16.2 19,18.5 6,18.5;d 21.5,7.7,1.3;d 2.8,16.2,1.3;l 6,7.7 12,7.7;l 10,16.2 16,16.2",
	"weapon:shatter": "p 1.5,9 11,9 11,15 6.5,15 4.5,20 1.5,20;l 13.5,12 22.5,12;l 13.5,9 20.5,4;l 13.5,15 20.5,20;d 16.5,9.8,1;d 16.5,14.2,1;d 21.5,8,1;d 21.5,16,1",
	"weapon:rail": "l 1.5,12 22.5,12;p 2,8 15,10 15,14 2,16;l 18,8.5 18,15.5;l 20.7,10 20.7,14;l 6,5.5 9,6.2;l 6,18.5 9,17.8",
	"weapon:arc": "l 2,6 7,9 5.5,12 12,12.5 10.5,16 22,18.5;l 7,9 12,5 15,7.5 22,4;l 12,12.5 16,10.5 22,12;d 2.4,6,1.6",
	"weapon:saw": "c 12,12,5;d 12,12,1.5;f 12,1 15.5,5 11,6.2;f 23,12 19,15.5 17.8,11;f 12,23 8.5,19 13,17.8;f 1,12 5,8.5 6.2,13;a 12,12,8,290,350;a 12,12,8,20,80;a 12,12,8,110,170;a 12,12,8,200,260",
	"weapon:swarm": "p 15,2.5 20,2.5 20,7.5 13,14.5 8,9.5;l 9.5,13.5 6.5,16.5;p 21,12 22.5,13.5 22.5,16.5 17,21 15,19;l 14,20.5 12,22.5;p 7,1.5 9,3.5 4,8 2.5,7.5 1.5,6;l 3,10.5 1.5,12",
	"weapon:singularity": "d 12,12,3.6;c 12,12,6;p 1,14 8,10.2 16,8.6 23,10 16,13.8 8,15.4;a 12,12,10,215,325;a 12,12,10,35,145",
	"weapon:sun": "p 12,3 17,12 7,12;l 1,7.5 9.5,7.5;l 12,12 4.5,22;l 12,12 9.5,22.5;l 12,12 14.5,22.5;l 12,12 19.5,22",
	"weapon:blade": "p 21.5,1.5 22.5,2.5 20.5,8 10,16.5 7.5,14 16,3.5;l 5.5,12.5 11.5,18.5;l 8,16 3,21;a 12,12,10.3,20,75",
	"weapon:chaos": "p 2,4 22,4 22,18 2,18;l 8.7,4 8.7,18;l 15.3,4 15.3,18;l 4,8.5 6.8,8.5 5,13.5;d 12,11,1.7;l 17.3,8.5 20.3,13.5;l 20.3,8.5 17.3,13.5;l 7,21.5 17,21.5",
}
## tag or word in a name -> icon
const ALIAS := {"blood": "heart", "boom": "bomb", "bullets": "bullet", "clone": "ghost", "crit": "eye", "fire": "flame", "gravity": "hole", "guard": "shield", "heat": "flame", "luck": "dice", "melee": "fist", "money": "coin", "credits": "coin",
	"move": "boot", "speed": "boot", "music": "note", "parry": "shield", "shock": "bolt", "slam": "wave", "style": "crown", "void": "hole", "moons": "moon", "evolve": "evolve", "health": "heart", "hp": "heart", "dash": "wing", "jump": "wing", "focus": "clock", "kill": "skull",
	"reroll": "reroll", "start": "gem", "weapon": "weapon", "grapple": "hook", "freeze": "ice", "storm": "bolt", "dust": "stardust", "revive": "heart", "death": "skull"}
static var _cache := {}
static var _pics := {}

static func resolve(name: String, tags := []) -> String:
	if LIST.has(name): return name
	if ALIAS.has(name): return ALIAS[name]
	for t in tags:
		if LIST.has(t): return t
		if ALIAS.has(t): return ALIAS[t]
	for k in ALIAS: if name.contains(k): return ALIAS[k]
	for k in LIST: if name.contains(k): return k
	return "weapon" if name.begins_with("weapon:") else "core"
static func draw(ci: CanvasItem, name: String, r: Rect2, col: Color, tags := [], weight := 1.0) -> void:
	var id := resolve(name, tags)
	if not _cache.has(id): _cache[id] = _parse(LIST[id])
	if id.begins_with("weapon:"):          # the weapons are photographed (tools/icons.py), 16:10
		if not _pics.has(id): var f := "res://ui/weapons/%s.png" % id.trim_prefix("weapon:"); _pics[id] = load(f) if ResourceLoader.exists(f) else null
		if _pics[id]:
			var h := minf(r.size.y, r.size.x / 1.6); if r.size.x < r.size.y * 1.3: h = r.size.y * .86          # square places: a bit over the edge
			var z := Vector2(h * 1.6, h); ci.draw_texture_rect(_pics[id], Rect2(r.get_center() - z / 2, z), false, Color(1, 1, 1, col.a)); return
	var s := minf(r.size.x, r.size.y) / 24.0; var o := r.position + (r.size - Vector2.ONE * 24.0 * s) / 2; var w := maxf(1.2, 1.55 * s * weight); var big := s > 1.6; var top := col.lightened(.15); top.a *= .78 if big else .5; var low := col.darkened(.72); low.a *= .85 if big else .4; var dark := Color(0, 0, 0, col.a * .5)
	for c in _cache[id]:          # first a dark edge under everything: it stands off the card
		if c[0] in ["l", "p"]:
			var q := Transform2D(0, Vector2(s, s), 0, o + Vector2(0, s * .35)) * (c[1] as PackedVector2Array)
			if c[0] == "p": q.append(q[0]); q.append(q[1])
			ci.draw_polyline(q, dark, w + s * .9, true)
		elif c[0] == "c": ci.draw_arc(o + (c[1] + Vector2(0, .35)) * s, c[2] * s, 0, TAU, 40, dark, w + s * .9, true)
		elif c[0] == "a": ci.draw_arc(o + (c[1] + Vector2(0, .35)) * s, c[2] * s, deg_to_rad(c[3]), deg_to_rad(c[4]), 24, dark, w + s * .9, true)
	for c in _cache[id]:
		match c[0]:
			"l":
				var q := Transform2D(0, Vector2(s, s), 0, o) * (c[1] as PackedVector2Array); ci.draw_polyline(q, col, w, true)
				for e in [q[0], q[-1]]: ci.draw_circle(e, w * 0.5, col, true, -1, true)
			"p":
				var q := Transform2D(0, Vector2(s, s), 0, o) * (c[1] as PackedVector2Array); _shade(ci, q, top, low, big)
				q.append(q[0]); q.append(q[1]); ci.draw_polyline(q, col, w, true)
			"f": _shade(ci, Transform2D(0, Vector2(s, s), 0, o) * (c[1] as PackedVector2Array), col.lightened(.3), col.darkened(.25), false)
			"c":
				var ring := PackedVector2Array()
				for i in 28: ring.append(o + (c[1] + Vector2.from_angle(i * TAU / 28) * c[2]) * s)
				_shade(ci, ring, top, low, big); ci.draw_arc(o + c[1] * s, c[2] * s, 0, TAU, 40, col, w, true)
			"d": ci.draw_circle(o + c[1] * s, c[2] * s, col, true, -1, true)
			"a": ci.draw_arc(o + c[1] * s, c[2] * s, deg_to_rad(c[3]), deg_to_rad(c[4]), 24, col, w, true)
## a body lit from above: light at the top, dark below, with a soft shine in the upper left
static func _shade(ci: CanvasItem, q: PackedVector2Array, top: Color, low: Color, shine: bool) -> void:
	var a := INF; var b := -INF; var m := Vector2.ZERO; var cs := PackedColorArray(); for v in q: a = minf(a, v.y); b = maxf(b, v.y); m += v / q.size()
	for v in q: cs.append(top.lerp(low, pow((v.y - a) / maxf(b - a, .01), .8)))
	ci.draw_polygon(q, cs)
	if not shine: return
	var hi := PackedVector2Array(); for v in q: hi.append(m + (v - m) * .62 - Vector2(.05, .1) * (b - a))
	var hc := PackedColorArray(); for v in hi: hc.append(Color(1, 1, 1, top.a * .32 * clampf(1.0 - (v.y - a) / maxf(b - a, .01) * 1.7, 0.0, 1.0)))
	if Geometry2D.triangulate_polygon(hi): ci.draw_polygon(hi, hc)
static func _parse(src: String) -> Array:
	var out := []
	for part in src.split(";"):
		var t := part.split(" "); var n := []
		if t[0] in ["l", "p", "f"]:
			var pts := PackedVector2Array()
			for i in range(1, t.size()): pts.append(Vector2(float(t[i].get_slice(",", 0)), float(t[i].get_slice(",", 1))))
			out.append([t[0], pts])
		else:
			for x in t[1].split(","): n.append(float(x))
			out.append([t[0], Vector2(n[0], n[1])] + n.slice(2))
	return out
