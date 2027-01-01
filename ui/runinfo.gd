class_name UiRunInfo
## Numbers and upgrades of the run, for the pause screen and the overlay
const SHOW := [["damage", "Damage", "x"], ["fire_rate", "Fire rate", "x"], ["crit_chance", "Critical chance", "%"], ["crit_mult", "Critical damage", "x"], ["area", "Blast size", "x"], ["shot_count", "Extra shots", "+"], ["pierce", "Pierce", "+"], ["bounce", "Bounce", "+"],
	["melee_damage", "Melee", "x"], ["speed", "Speed", "x"], ["dashes", "Dashes", ""], ["air_jumps", "Air jumps", ""], ["armor", "Armor", "+"], ["regen", "Regeneration", "/s"], ["luck", "Luck", "+"]]
static func _val(v: float, k: String) -> String:
	match k:
		"x": return "×%.2f" % v
		"%": return "%d%%" % roundi(v * 100)
		"+": return "+%d" % roundi(v)
		"/s": return "%.1f /s" % v
	return str(roundi(v))
static func draw(ci: CanvasItem, r: Rect2, run: Dictionary) -> void:
	if run.is_empty(): return
	var lw := 440.0; var p = Game.player if is_instance_valid(Game.player) else null; var l := Rect2(r.position, Vector2(lw, r.size.y)); UiKit.panel(ci, l, UiKit.CYAN, 0.95)
	var x := l.position.x + 30; var xr := l.end.x - 30; var y := l.position.y + 46; UiKit.label(ci, Vector2(x, y), "THIS RUN", 17, UiKit.CYAN); y += 14
	var rows := [["Time", UiKit.clock(run.time)], ["Kills", UiKit.num(run.kills)], ["Damage dealt", UiKit.num(run.damage)], ["Top speed", "%d m/s" % roundi(run.top_speed)], ["Seed", str(run.seed)]]
	var n := rows.size() + SHOW.size(); var lh := minf(33.0, (r.size.y - 150.0) / n); var fs := int(minf(21.0, lh * 0.64))
	for q in rows: y += lh; UiKit.text(ci, Vector2(x, y), q[0], fs, UiKit.DIM, UiKit.BODY); UiKit.text(ci, Vector2(xr, y), q[1], fs, UiKit.ICE, UiKit.BOLD, UiKit.R)
	y += 50; UiKit.label(ci, Vector2(x, y), "POWER", 17, UiKit.CYAN); y += 14
	if p:
		for s in SHOW:
			var v: float = p.stats.v(s[0]); var base: float = Stats.BASE[s[0]]; y += lh; var up := v > base + 0.001; var less := v < base - 0.001
			UiKit.text(ci, Vector2(x, y), s[1], fs, UiKit.DIM, UiKit.BODY); UiKit.text(ci, Vector2(xr, y), _val(v, s[2]), fs, UiKit.GREEN if up else UiKit.RED if less else UiKit.a(UiKit.ICE, 0.6), UiKit.BOLD, UiKit.R)
	# upgrades
	var m := Rect2(Vector2(l.end.x + 24, r.position.y), Vector2(r.end.x - l.end.x - 24, r.size.y)); UiKit.panel(ci, m, UiKit.MAGENTA, 0.95); var ids: Array = run.upgrades.keys()
	var total := 0; for id in ids: total += run.upgrades[id]
	UiKit.label(ci, m.position + Vector2(30, 46), "UPGRADES", 17, UiKit.MAGENTA); UiKit.label(ci, Vector2(m.end.x - 30, m.position.y + 46), str(total), 17, UiKit.DIM, UiKit.R)
	if ids.is_empty(): UiKit.text(ci, m.get_center(), "Nothing yet. Go and take something.", 24, UiKit.DIM, UiKit.BODY, UiKit.C); return
	ids.sort_custom(func(a, b): return UpgradeDB.LIST.get(a, {}).get("rarity", 3) > UpgradeDB.LIST.get(b, {}).get("rarity", 3))
	var found := _synergies(run); var all := found + ids; var cols := 2 if all.size() <= 18 and m.size.x > 800 else 3 if m.size.x > 900 else 2; var per := ceili(all.size() / float(cols)); var rh := clampf((m.size.y - 96) / per, 30.0, 84.0); var cw := (m.size.x - 44) / cols
	for i in all.size():
		var q := m.position + Vector2(22 + (i / per) * cw, 72 + (i % per) * rh); var id = all[i]; var syn: bool = id is Dictionary; var d: Dictionary = id if syn else UpgradeDB.LIST.get(id, {"title": str(id).to_upper().replace("EVOLVE:", "EVOLVED: "), "text": "", "rarity": 3, "icon": "evolve", "tags": []})
		var c: Color = d.get("color", UiKit.GOLD) if syn else UiKit.setting_color(d.get("rarity", 0)); var s := minf(rh - 8, 54.0); var b := Rect2(q + Vector2(4, 0), Vector2(s, s))
		UiKit.fill(ci, UiKit.shape(b, s * 0.2), UiKit.a(c, 0.16)); UiKit.outline(ci, UiKit.shape(b, s * 0.2), UiKit.a(c, 0.7), 1.5); UiIcons.draw(ci, "star" if syn else d.get("icon", id), b.grow(-s * 0.17), c.lightened(0.35), d.get("tags", []))
		var tx := b.end.x + 12; var tw := cw - s - 30; var big := rh >= 56.0; var ts := 18 if rh > 40 else 15; var ty := q.y + (19.0 if big else s * 0.5 + 6); var nm: String = d.title + ("" if syn or run.upgrades[id] < 2 else "  ×%d" % run.upgrades[id])
		UiKit.text(ci, Vector2(tx, ty), nm, UiKit.fit(nm, tw, ts), c.lightened(0.3)); if big: UiKit.para(ci, Vector2(tx, ty + 6), d.text, tw, 15, UiKit.DIM, UiKit.BODY, UiKit.L, 2)
static func _synergies(run: Dictionary) -> Array:
	var out := []; var s = (UpgradeDB as GDScript).get_script_constant_map().get("SYNERGIES", {})
	for k in s: if s[k].needs.all(func(n): return Array(n.split("|")).any(func(o): return run.upgrades.has(o))): out.append(s[k])
	return out
