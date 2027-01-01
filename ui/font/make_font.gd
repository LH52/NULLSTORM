extends SceneTree
## Tool, not used by the game: draws the three NULLSTORM fonts from stroke skeletons and writes them as real TrueType data in ui/font/*.res
## godot --headless --path . -s res://ui/font/make_font.gd
## A glyph: "width|stroke;stroke" with points "x,y". x and y are 0..1 between the centers of the outer strokes.
## y letters: b baseline, x height of x, m middle of x, d descender. Flags: r round corner, > runs on and is cut flat by the glyph box. @ = closed
const CAP := 700.0
const XH := 515.0
const DESC := -165.0
const G := {
	"A": ".94|0,0> .5,1 1,0>;.16,.3 .84,.3", "B": ".88|0,0 0,1 .9,1r .9,.53r 0,.53;0,.53 1,.53r 1,0r 0,0", "C": ".86|1,.74 1,1r 0,1r 0,0r 1,0r 1,.26", "D": ".9|@0,0 0,1 1,1r 1,0r",
	"E": ".76|1,1 0,1 0,0 1,0;0,.52 .88,.52", "F": ".74|1,1 0,1 0,0;0,.49 .86,.49", "G": ".9|1,.76 1,1r 0,1r 0,0r 1,0r 1,.47 .55,.47", "H": ".9|0,0 0,1;1,0 1,1;0,.5 1,.5", "I": "0|0,0 0,1",
	"J": ".76|1,1 1,0r 0,0r 0,.28", "K": ".88|0,0 0,1;1,1> 0,.36>;.34,.58 1,0>", "L": ".74|0,1 0,0 1,0", "M": "1.1|0,0 0,1;1,0 1,1;0,1> .5,.25 1,1>", "N": ".92|0,0 0,1;1,0 1,1;0,1> 1,0>",
	"O": ".92|@0,0r 0,1r 1,1r 1,0r", "P": ".86|0,0 0,1 1,1r 1,.43r 0,.43", "Q": ".92|@0,0r 0,1r 1,1r 1,0r;.58,.3 1.02,-.1", "R": ".88|0,0 0,1 1,1r 1,.45r 0,.45;.5,.45 1,0>",
	"S": ".86|1,.75 1,1r 0,1r 0,.52r 1,.52r 1,0r 0,0r 0,.25", "T": ".86|0,1 1,1;.5,1 .5,0", "U": ".9|0,1 0,0r 1,0r 1,1", "V": ".94|0,1> .5,0 1,1>", "W": "1.34|0,1> .25,0 .5,.86 .75,0 1,1>",
	"X": ".9|0,0> 1,1>;0,1> 1,0>", "Y": ".9|0,1> .5,.44 1,1>;.5,.44 .5,0", "Z": ".84|0,1 1,1;0,0 1,0;1,1> 0,0>",
	"a": ".72|.06,x 1,xr 1,b 0,br 0,mr 1,m", "b": ".74|0,1 0,b 1,br 1,xr 0,x", "c": ".68|1,x 0,xr 0,br 1,b", "d": ".74|1,1 1,b 0,br 0,xr 1,x", "e": ".74|.95,b 0,br 0,xr 1,xr 1,m 0,m",
	"f": ".46|1,1 .32,1r .32,b;0,x .95,x", "g": ".74|1,x 0,xr 0,br 1,b;1,x 1,dr .06,d", "h": ".73|0,1 0,b;0,x 1,xr 1,b", "i": "0|0,b 0,x;0,1 0,1.01", "j": ".26|1,x 1,dr 0,d;1,1 1,1.01",
	"k": ".7|0,1 0,b;1,x> 0,.2>;.36,.38 1,b>", "l": ".24|0,1 0,br 1,b", "m": "1.18|0,x 0,b;0,x 1,xr 1,b;.5,x .5,b", "n": ".73|0,x 0,b;0,x 1,xr 1,b", "o": ".75|@0,br 0,xr 1,xr 1,br",
	"p": ".74|0,d 0,x 1,xr 1,br 0,b", "q": ".74|1,d 1,x 0,xr 0,br 1,b", "r": ".46|0,b 0,xr 1,x", "s": ".68|.96,x 0,xr 0,mr 1,mr 1,br .04,b", "t": ".46|.32,.95 .32,br 1,b;0,x 1,x",
	"u": ".73|0,x 0,br 1,b;1,x 1,b", "v": ".76|0,x> .5,b 1,x>", "w": "1.12|0,x> .25,b .5,x .75,b 1,x>", "x": ".74|0,b> 1,x>;0,x> 1,b>", "y": ".73|0,x 0,br 1,b;1,x 1,dr .06,d", "z": ".68|0,x 1,x;0,b 1,b;1,x> 0,b>",
	"0": ".84|@0,0r 0,1r 1,1r 1,0r", "1": ".84|.12,.78 .56,1 .56,0;.16,0 .96,0", "2": ".84|0,.74 0,1r 1,1r 1,.58r 0,0>;0,0 1,0", "3": ".84|0,.76 0,1r .95,1r .95,.53r .3,.53;.3,.53 1,.53r 1,0r 0,0r 0,.24",
	"4": ".84|.52,1> 0,.24 1,.24;.78,.62 .78,0", "5": ".84|.95,1 0,1 0,.58 1,.58r 1,0r 0,0r 0,.2", "6": ".84|.96,.82 .96,1r 0,1r 0,0r 1,0r 1,.57r 0,.57", "7": ".84|0,1 1,1;1,1> .3,0>", "8": ".84|@.04,.53r .04,1r .96,1r .96,.53r;@0,0r 0,.53r 1,.53r 1,0r", "9": ".84|.04,.18 .04,0r 1,0r 1,1r 0,1r 0,.43r 1,.43",
	".": "0|0,0 0,.01", ",": "0|0,.02 0,-.16", ":": "0|0,.1 0,.11;0,.62 0,.63", ";": "0|0,.1 0,-.08;0,.62 0,.63", "!": "0|0,1 0,.34;0,0 0,.01", "?": ".76|0,.76 0,1r 1,1r 1,.52r .5,.52 .5,.32;.5,0 .5,.01",
	"'": "0|0,1 0,.8", "\"": ".26|0,1 0,.8;1,1 1,.8", "-": ".42|0,.42 1,.42", "–": ".7|0,.42 1,.42", "—": "1.1|0,.42 1,.42", "_": ".8|0,-.15 1,-.15", "+": ".7|0,.45 1,.45;.5,.06 .5,.84", "=": ".7|0,.28 1,.28;0,.62 1,.62",
	"/": ".62|0,0> 1,1>", "\\": ".62|0,1> 1,0>", "|": "0|0,1.1 0,-.15", "(": ".22|1,1.1 0,1.1r 0,-.14r 1,-.14", ")": ".22|0,1.1 1,1.1r 1,-.14r 0,-.14", "[": ".22|1,1.1 0,1.1 0,-.14 1,-.14", "]": ".22|0,1.1 1,1.1 1,-.14 0,-.14",
	"<": ".6|1,.86> 0,.45 1,.04>", ">": ".6|0,.86> 1,.45 0,.04>", "%": "1.16|@0,.64 0,1 .32,1 .32,.64;@.68,0 .68,.36 1,.36 1,0;.18,0> .82,1>", "&": ".94|.86,1 .1,1r .1,.53 0,.53r 0,0r .84,0 .84,.53;.1,.53 1,.53",
	"#": ".96|.06,.3 1,.3;0,.7 .94,.7;.28,0 .28,1;.72,0 .72,1", "*": ".6|.5,.5 .5,1;.02,.63 .98,.87;.02,.87 .98,.63", "@": "1.1|1,0 0,0r 0,1r 1,1r 1,.3 .42,.3r .42,.7r 1,.7", "$": ".86|1,.78 1,.95r 0,.95r 0,.52r 1,.52r 1,.05r 0,.05r 0,.22;.5,1.12 .5,-.12",
	"~": ".76|0,.34 0,.56r .5,.56 .5,.34 1,.34r 1,.56", "^": ".6|0,.66> .5,1 1,.66>", "×": ".6|0,.12> 1,.76>;0,.76> 1,.12>", "·": "0|0,.42 0,.43", "•": "0|0,.4 0,.46", "°": ".26|@0,.7 0,1 1,1 1,.7", "…": ".76|0,0 0,.01;.5,0 .5,.01;1,0 1,.01",
	"→": ".96|0,.45 .95,.45;.5,.86> 1,.45 .5,.04>", "←": ".96|.05,.45 1,.45;.5,.86> 0,.45 .5,.04>", "↑": ".8|.5,0 .5,.95;0,.5> .5,1 1,.5>", "↓": ".8|.5,1 .5,.05;0,.5> .5,0 1,.5>", "∞": "1.3|@0,.18r 0,.74r .5,.74r .5,.18r;@.5,.18r .5,.74r 1,.74r 1,.18r",
}
## square and brutal versions for the display font
const D := {
	"A": ".92|0,0 0,1r 1,1r 1,0;0,.38 1,.38", "K": ".88|0,0 0,1;1,1> .1,.38>;.36,.5 1,0>", "M": "1.2|0,0 0,1r 1,1r 1,0;.5,1 .5,.28", "N": ".92|0,0 0,1r 1,1r 1,0", "V": ".92|0,1 0,.42 .5,0 1,.42 1,1", "W": "1.2|0,1 0,0r 1,0r 1,1;.5,0 .5,.72",
	"2": ".84|0,.74 0,1r 1,1r 1,.52r 0,.52r 0,0 1,0", "4": ".84|0,1 0,.36 1,.36;.8,1 .8,0", "Y": ".9|0,1 0,.46r 1,.46r 1,1;.5,.46 .5,0", "R": ".88|0,0 0,1 1,1r 1,.43r 0,.43;.45,.43 1,0>", "Q": ".92|@0,0r 0,1r 1,1r 1,0r;.5,.34 .5,-.12",
	"S": ".86|1,1 0,1r 0,.52r 1,.52r 1,0r 0,0", "C": ".84|1,1 0,1r 0,0r 1,0", "G": ".88|1,1 0,1r 0,0r 1,0 1,.46 .5,.46", "J": ".76|1,1 1,0r 0,0", "5": ".84|1,1 0,1 0,.54 1,.54r 1,0r 0,0", "6": ".84|.95,1 0,1r 0,0r 1,0r 1,.54r 0,.54", "9": ".84|.05,0 1,0r 1,1r 0,1r 0,.46r 1,.46", "3": ".84|0,1 1,1r 1,0r 0,0;.25,.52 1,.52", "1": ".84|.1,1 .56,1 .56,0;.12,0 1,0",
	"?": ".76|0,1 1,1r 1,.5r .5,.5 .5,.32;.5,0 .5,.01",
}
var w := 80.0        ## stroke
var wide := 1.0
var chamfer := false
var radius := 150.0
var side := 50.0

func _init() -> void:
	_make("body", 82, 1.0, false, 165, 52)
	_make("bold", 122, 1.06, false, 170, 46)
	_make("display", 158, 1.3, true, 120, 40)
	quit()
func _make(name_: String, w_: float, wide_: float, chamfer_: bool, r_: float, side_: float) -> void:
	w = w_; wide = wide_; chamfer = chamfer_; radius = r_; side = side_
	var glyphs := [[[], 600.0, 0], [[], 200.0 * wide + 30.0, 32], [[], 200.0 * wide + 30.0, 160]]
	for c: String in G:
		var src: String = D[c] if chamfer and D.has(c) else G[c]
		glyphs.append(_glyph(src) + [c.unicode_at(0)])
		if chamfer and c >= "A" and c <= "Z": glyphs.append(_glyph(src) + [c.unicode_at(0) + 32])     # capitals only
	if chamfer: glyphs = glyphs.filter(func(g): return g[2] < 97 or g[2] > 122 or D.has(char(g[2] - 32)) or true)
	var seen := {}; var uniq := []
	for g in glyphs:
		if not seen.has(g[2]): seen[g[2]] = true; uniq.append(g)
	uniq.sort_custom(func(a, b): return a[2] < b[2])
	var f := FontFile.new(); f.data = _ttf(uniq, "NULLSTORM " + name_); f.multichannel_signed_distance_field = true; f.msdf_size = 80; f.msdf_pixel_range = 6; f.generate_mipmaps = false
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER; f.hinting = TextServer.HINTING_NONE; f.allow_system_fallback = true
	print(name_, " ", uniq.size(), " glyphs, ", f.data.size(), " bytes ", ResourceSaver.save(f, "res://ui/font/%s.res" % name_, ResourceSaver.FLAG_COMPRESS), " width ", f.get_string_size("NULLSTORM", 0, -1, 100))

func _glyph(src: String) -> Array:      ## [contours, advance]
	var gw := float(src.get_slice("|", 0)) * 500.0 * wide * (1.0 if float(src.get_slice("|", 0)) > 0 else 0.0)
	var polys := []
	for s: String in src.get_slice("|", 1).split(";"):
		var closed := s.begins_with("@"); var pts := []; var flags := []
		for t: String in s.trim_prefix("@").split(" "):
			var fl := t.right(1) if t.right(1) in ["r", ">"] else ""; if fl != "": t = t.left(-1)
			var ys := t.get_slice(",", 1); var y: float
			match ys:
				"b": y = w / 2
				"x": y = XH - w / 2
				"m": y = XH * 0.52
				"d": y = DESC + w / 2
				_: y = lerpf(w / 2, CAP - w / 2, float(ys))
			pts.append(Vector2(w / 2 + float(t.get_slice(",", 0)) * gw, y)); flags.append(fl)
		var line := _round(pts, flags, closed)
		if closed:
			var n := line.size(); var h := n / 2; var m1: Vector2 = (line[0] + line[n - 1]) / 2; var m2: Vector2 = (line[h] + line[h - 1]) / 2
			polys.append_array(_stroke([m1 + (m1 - line[0]).normalized()] + line.slice(0, h) + [m2 + (m2 - line[h - 1]).normalized()], 0.0, 0.0))
			polys.append_array(_stroke([m2 + (m2 - line[h]).normalized()] + line.slice(h) + [m1 + (m1 - line[n - 1]).normalized()], 0.0, 0.0))
		else:
			var p := _stroke(line, w * 2 if flags[0] == ">" else w / 2, w * 2 if flags[-1] == ">" else w / 2)
			if ">" in flags:
				var r := Rect2(pts[0], Vector2.ZERO)
				for q in pts: r = r.expand(q)
				r = r.grow(w / 2); var box := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
				for u in p: for q in Geometry2D.intersect_polygons(u, box): polys.append(q)
			else: polys.append_array(p)
	var contours := _union(polys)
	for c in contours:
		for i in c.size(): c[i].x += side
	return [contours, gw + w + side * 2]
func _round(pts: Array, flags: Array, closed: bool) -> Array:
	var out := []; var n := pts.size()
	for i in n:
		if flags[i] != "r": out.append(pts[i]); continue
		var p: Vector2 = pts[i]; var a: Vector2 = pts[(i - 1 + n) % n] - p; var b: Vector2 = pts[(i + 1) % n] - p
		var la := a.length() * (0.5 if closed or flags[(i - 1 + n) % n] == "r" else 0.96); var lb := b.length() * (0.5 if closed or flags[(i + 1) % n] == "r" else 0.96)
		var r := minf(radius, minf(la, lb) - 1.0)
		var s := p + a.normalized() * r; var e := p + b.normalized() * r
		if chamfer: out.append(s); out.append(e)
		else:
			for k in 9:      # a little squarer than a circle
				var t := k / 8.0; var c := 0.60; var p1 := s.lerp(p, c); var p2 := e.lerp(p, c)
				out.append(s.bezier_interpolate(p1, p2, e, t))
	return out
func _stroke(l: Array, ext0: float, ext1: float) -> Array:      ## convex pieces that overlap a little: the union never goes wrong
	var pts := [l[0]]
	for p in l: if p.distance_to(pts[-1]) > 0.5: pts.append(p)
	if pts.size() == 1: pts.append(pts[0] + Vector2(0, 1))
	var n := pts.size(); pts[0] += (pts[0] - pts[1]).normalized() * ext0; pts[n - 1] += (pts[n - 1] - pts[n - 2]).normalized() * ext1
	var out := []; var h := w / 2
	for i in n - 1:
		var s := ((pts[i + 1] - pts[i]) as Vector2).normalized().orthogonal() * h
		out.append(PackedVector2Array([pts[i] + s, pts[i + 1] + s, pts[i + 1] - s, pts[i] - s]))
		if i == 0: continue
		var p: Vector2 = pts[i]; var d0: Vector2 = (p - pts[i - 1]).normalized(); var d1: Vector2 = (pts[i + 1] - p).normalized()
		if absf(d0.cross(d1)) < 0.001: continue
		var g := 1.0 if d0.cross(d1) > 0 else -1.0; var n0 := d0.orthogonal() * h * g; var n1 := d1.orthogonal() * h * g; var m := (n0 + n1).normalized()
		out.append(Geometry2D.convex_hull(PackedVector2Array([p - d0 * 4, p - d0 * 4 + n0, p + n0, p + m * (h / maxf(m.dot(n0) / h, 0.2)), p + n1, p + d1 * 4 + n1, p + d1 * 4])))
	for i in out.size():
		if out[i][0] == out[i][-1]: out[i].remove_at(out[i].size() - 1)
		if Geometry2D.is_polygon_clockwise(out[i]): out[i].reverse()
	return out
func _union(polys: Array) -> Array:
	var outs := []; var holes := []
	for p in polys:
		var n: PackedVector2Array = p; var rest := []
		for o in outs:
			var r := Geometry2D.merge_polygons(n, o); var solid := r.filter(func(q): return not Geometry2D.is_polygon_clockwise(q))
			if solid.size() == 1:
				n = solid[0]; holes += r.filter(func(q): return Geometry2D.is_polygon_clockwise(q))
			else: rest.append(o)
		rest.append(n); outs = rest
	for p in polys:
		var nh := []
		for h in holes:
			var hh: PackedVector2Array = h.duplicate(); hh.reverse(); nh += Geometry2D.clip_polygons(hh, p)
		holes = nh
	var res := []
	for o in outs: res.append(_wind(o, true))
	for o in holes:
		var a := 0.0
		for i in o.size(): a += o[i].cross(o[(i + 1) % o.size()])
		if absf(a) > 20.0: res.append(_wind(o, false))
	return res
func _wind(src: PackedVector2Array, clockwise: bool) -> PackedVector2Array:
	# remove points that do nothing: they confuse the distance field
	var c := src.duplicate(); var i0 := 0
	while i0 < c.size() and c.size() > 3:
		var p := c[(i0 - 1 + c.size()) % c.size()]; var q := c[i0]; var n := c[(i0 + 1) % c.size()]
		if q.distance_to(n) < 2.0 or absf((n - p).normalized().cross(q - p)) < 0.6: c.remove_at(i0); i0 = maxi(0, i0 - 1)
		else: i0 += 1
	var a := 0.0
	for i in c.size(): a += c[i].cross(c[(i + 1) % c.size()])
	if (a < 0.0) != clockwise: c.reverse()
	return c

# ---- TrueType ----
func _ttf(glyphs: Array, name_: String) -> PackedByteArray:
	var glyf := _buf(); var loca := _buf(); var hmtx := _buf(); var maxpts := 0; var maxc := 0; var maxadv := 0
	for g in glyphs:
		loca.put_u32(glyf.get_position()); var adv := int(round(g[1])); maxadv = maxi(maxadv, adv); var box := Rect2i(); var ends := []; var all := []
		for c in g[0]:
			for p in c:
				var q := Vector2i(roundi(p.x), roundi(p.y)); if all.is_empty(): box = Rect2i(q, Vector2i.ZERO)
				box = box.expand(q); all.append(q)
			ends.append(all.size() - 1)
		hmtx.put_u16(adv); hmtx.put_16(box.position.x)
		if all.is_empty(): continue
		maxpts = maxi(maxpts, all.size()); maxc = maxi(maxc, ends.size())
		for v in [ends.size(), box.position.x, box.position.y, box.end.x, box.end.y]: glyf.put_16(v)
		for e in ends: glyf.put_u16(e)
		glyf.put_u16(0)
		for p in all: glyf.put_u8(1)
		var last := Vector2i.ZERO
		for p in all: glyf.put_16(p.x - last.x); last = p
		last = Vector2i.ZERO
		for p in all: glyf.put_16(p.y - last.y); last = p
		while glyf.get_position() % 4: glyf.put_u8(0)
	loca.put_u32(glyf.get_position())
	var head := _buf(); head.put_u32(0x10000); head.put_u32(0x10000); head.put_u32(0); head.put_u32(0x5F0F3CF5); head.put_u16(3); head.put_u16(1000); head.put_64(0); head.put_64(0)
	for v in [-100, -250, 1400, 900]: head.put_16(v)
	head.put_u16(0); head.put_u16(8); head.put_16(2); head.put_16(1); head.put_16(0)
	var hhea := _buf(); hhea.put_u32(0x10000); hhea.put_16(880); hhea.put_16(-220); hhea.put_16(0); hhea.put_u16(maxadv)
	for v in [0, 0, maxadv, 1, 0, 0, 0, 0, 0, 0, 0]: hhea.put_16(v)
	hhea.put_u16(glyphs.size())
	var maxp := _buf(); maxp.put_u32(0x10000)
	for v in [glyphs.size(), maxpts, maxc, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0]: maxp.put_u16(v)
	var cmap := _buf(); var segs := []
	for i in glyphs.size():
		if glyphs[i][2] > 0: segs.append([glyphs[i][2], i])
	segs.append([0xFFFF, 0]); var sc := segs.size(); var log2 := int(floor(log(sc) / log(2)))
	for v in [0, 1, 3, 1]: cmap.put_u16(v)
	cmap.put_u32(12)
	for v in [4, 16 + sc * 8, 0, sc * 2, 2 * (1 << log2), log2, sc * 2 - 2 * (1 << log2)]: cmap.put_u16(v)
	for s in segs: cmap.put_u16(s[0])
	cmap.put_u16(0)
	for s in segs: cmap.put_u16(s[0])
	for s in segs: cmap.put_u16((s[1] - s[0]) & 0xFFFF if s[0] != 0xFFFF else 1)
	for s in segs: cmap.put_u16(0)
	var nm := _buf(); var strs := [[1, name_], [2, "Regular"], [4, name_], [6, name_.replace(" ", "-")]]; var data := _buf()
	nm.put_u16(0); nm.put_u16(strs.size()); nm.put_u16(6 + strs.size() * 12)
	for s in strs:
		for v in [3, 1, 0x409, s[0], s[1].length() * 2, data.get_position()]: nm.put_u16(v)
		for ch in s[1]: data.put_u16(ch.unicode_at(0))
	nm.put_data(data.data_array)
	var post := _buf(); post.put_u32(0x30000); post.put_u32(0); post.put_16(-100); post.put_16(50)
	for i in 5: post.put_u32(0)
	var os2 := _buf()
	for v in [3, 500, 400, 5, 0, 650, 600, 0, 75, 650, 600, 0, 350, 50, 300, 0]: os2.put_16(v)
	for i in 10: os2.put_u8(0)
	for i in 4: os2.put_u32(1 if i == 0 else 0)
	os2.put_data("NULL".to_ascii_buffer())
	for v in [64, 32, 0xFFFF, 880, 0xFF24, 0, 880, 220]: os2.put_u16(v)
	os2.put_u32(1); os2.put_u32(0)
	for v in [int(XH), int(CAP), 0, 32, 1]: os2.put_u16(v)
	var tabs := {"OS/2": os2, "cmap": cmap, "glyf": glyf, "head": head, "hhea": hhea, "hmtx": hmtx, "loca": loca, "maxp": maxp, "name": nm, "post": post}
	var out := _buf(); out.put_u32(0x10000); out.put_u16(tabs.size()); out.put_u16(128); out.put_u16(3); out.put_u16(tabs.size() * 16 - 128); var off := 12 + tabs.size() * 16
	for k in tabs:
		var b: PackedByteArray = tabs[k].data_array; var sum := 0; var pad := b.duplicate(); while pad.size() % 4: pad.append(0)
		for i in range(0, pad.size(), 4): sum = (sum + (pad[i] << 24 | pad[i + 1] << 16 | pad[i + 2] << 8 | pad[i + 3])) & 0xFFFFFFFF
		out.put_data(k.to_ascii_buffer()); out.put_u32(sum); out.put_u32(off); out.put_u32(b.size()); off += pad.size()
	for k in tabs:
		var b: PackedByteArray = tabs[k].data_array; while b.size() % 4: b.append(0)
		out.put_data(b)
	return out.data_array
func _buf() -> StreamPeerBuffer: var b := StreamPeerBuffer.new(); b.big_endian = true; return b
