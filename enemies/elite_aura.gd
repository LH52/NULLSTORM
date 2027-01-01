class_name EliteAura extends Node3D
## The crown, the name and the powers of an elite. Child of its enemy, called by Foe: born, struck, fell.
var foe: Foe
var kind := ""
var color := Color.WHITE
var crown: Node3D
var label: Label3D
var pillar: MeshInstance3D
var bubble: MeshInstance3D
var tether: MeshInstance3D
var _bolts: Array = []
var _t := 0.0
var _next := 2.5
var _up := true                 ## mirror is whole
var _faded := 0.0
var _ready_bolt := 0.0
func born() -> void:
	foe.add_child(self); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; top_level = true
	color = Elites.KINDS[kind].color; _next = randf_range(2.0, 3.5); crown = Node3D.new(); add_child(crown); var r := foe.radius
	var m := _mesh(Kit.made("crown", func(k: Kit):
		k.paint(.6, 1.5)
		for i in 7: var b := Basis(Vector3.UP, i * TAU / 7); var h := .75 if i % 2 == 0 else .45; k.blade([b * Vector3(1, -.12, 0), b * Vector3(1.12, h * .5, 0), b * Vector3(1.05, h, 0)], .13, .35, b * Vector3.RIGHT, .9)
		k.paint(1, 0); k.arc(1.0, .03, .05, 0, TAU, 28)), "shell"); m.scale = Vector3.ONE * maxf(.55, r * .75); crown.add_child(m); m.set_instance_shader_parameter("tint", color)
	pillar = _mesh(Kit.beam_mesh(), "beam"); add_child(pillar); pillar.set_instance_shader_parameter("tint", color)
	label = Label3D.new(); label.text = foe.title; label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; label.font_size = 64; label.pixel_size = .008 + r * .0015; label.outline_size = 18; label.modulate = color.lerp(Color.WHITE, .35) * 1.4; label.outline_modulate = Color(0, 0, 0, .8); add_child(label)
	foe.mood({"tint": foe.color.lerp(color, .4), "tint2": color})
	if kind == "mirrored":
		bubble = _mesh(Kit.beam_mesh(), "bubble"); var s := SphereMesh.new(); s.radius = 1; s.height = 2; s.radial_segments = 24; s.rings = 12; bubble.mesh = s; bubble.scale = Vector3.ONE * (r + .9); add_child(bubble); bubble.set_instance_shader_parameter("tint", color)
	if kind in ["vampiric", "gravity"]: tether = _mesh(Kit.beam_mesh(), "beam"); add_child(tether); tether.visible = false; tether.top_level = true; tether.set_instance_shader_parameter("tint", color); tether.set_instance_shader_parameter("dash", .5)
	if kind == "vampiric": Events.player_hurt.connect(_fed)
	if kind == "storm": for i in 3: var b := _mesh(Kit.beam_mesh(), "beam"); b.top_level = true; b.visible = false; add_child(b); b.set_instance_shader_parameter("tint", color); _bolts.append(b)
	if kind == "phantom": foe.mood({"fade": 0.0})
	FX.ring(foe.center(), color, 7.0, .6, Game.up)
func _mesh(mesh: Mesh, mat: String) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = Kit.material(mat); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m
func _process(delta: float) -> void:
	if foe.dead: return
	_t += delta; var up := Game.up; var c := foe.get_global_transform_interpolated().origin + (foe.center() - foe.global_position); var top := c + up * (foe.radius * 1.25 + .7)
	global_position = c; crown.global_position = top + up * sin(_t * 2.5) * .12; crown.rotation = Vector3(0 if up.y > 0 else PI, _t * 1.6, sin(_t * 1.3) * .12); label.global_position = top + up * (1.0 + foe.radius * .35)
	Foe.aim_beam(pillar, top + up, top + up * 16.0, .07, .5 + .2 * sin(_t * 5.0)); label.visible = c.distance_squared_to(Foe._cam) < 3000.0
	if bubble: bubble.visible = _up; bubble.global_position = c; bubble.rotation.y = _t; bubble.set_instance_shader_parameter("hit", maxf(0.0, float(bubble.get_instance_shader_parameter("hit") if bubble.get_instance_shader_parameter("hit") != null else 0.0) - delta * 4.0))
	if kind == "phantom":
		var want := .0 if fmod(_t, 6.5) < 2.8 or foe.state != "move" or foe.stun > 0.0 else .93
		if absf(want - _faded) > .01: _faded = move_toward(_faded, want, delta * 2.2); foe.mood({"fade": _faded}); label.modulate.a = 1.0 - _faded; crown.visible = _faded < .5; pillar.visible = _faded < .5
func _physics_process(delta: float) -> void:
	if foe.dead or not foe.active: return
	var p := Foe.P; _next -= delta; var c := foe.center(); var alive: bool = p != null and not p.dead; var l := c.distance_to(Foe.pc)
	match kind:
		"volatile":
			if _next <= .5 and _next + delta > .5: FX.ring(c, color, 3.0, .5, Game.up); foe.heat(.8)
			if _next <= 0.0 and alive and l < 60.0: _next = randf_range(3.5, 5.0); _ring(12, 17.0); if foe.state == "move": foe.heat(0.0)
		"vampiric":
			var on := alive and l < 13.0 and foe.sees(); tether.visible = on
			if on:
				Foe.aim_beam(tether, c, Foe.pc - Game.up * .3, .05 + .02 * sin(_t * 20.0), 1.3)
				if _next <= 0.0: _next = .8; if foe.harm(4.0): pass
		"hasted":
			if _next <= 0.0 and foe.velocity.length() > 5.0: _next = .14; Debris.ghost(foe, .3)
		"mirrored":
			if not _up and _next <= 0.0: _up = true; FX.sphere(c, color, foe.radius + 1.0, .3); Audio.play("shield_hit", c, 1.5)
		"gravity":
			if _next <= 0.0: _next = 5.5; FX.distort(c, 9.0, .8); FX.sphere(c, color, 7.0, .5); Audio.play("enemy_charge", c, .4)
			var strong := _next > 4.0; var on := alive and l < (32.0 if strong else 22.0) and l > 3.0; tether.visible = on and strong
			if on: var n := (c - Foe.pc) / l; p.impulse(n * (34.0 if strong else 11.0) * delta); if strong: Foe.aim_beam(tether, c, Foe.pc - Game.up * .3, .09, 1.0)
			for s in (Shots.list if foe.tick % 3 == 0 else []): if s.friendly and not s.dead and s.pos.distance_squared_to(c) < 100.0: s.vel = s.vel.lerp((c + Game.up * 6.0 - s.pos).normalized() * s.vel.length(), .05)
		"storm": _storm(delta, c, alive)
		"colossal":
			if _next <= 0.0 and alive and l < 30.0 and (foe.flying or foe.is_on_floor()):
				_next = randf_range(4.0, 6.0); var g := foe.cast(c, c - Game.up * 25.0)
				if g: Hazard.shock(g.position, foe, 20.0, 18.0, 12.0); FX.shake(.5, c); Audio.play("slam", c, .8)
func _storm(delta: float, c: Vector3, alive: bool) -> void:
	_ready_bolt += delta; var i := 0
	for e in Game.enemies:
		if i >= 3: break
		if e == foe or not is_instance_valid(e) or e.dead or e.center().distance_squared_to(c) > 625.0: continue
		var b: MeshInstance3D = _bolts[i]; var o: Vector3 = e.center(); var hot := _ready_bolt > 1.6; Foe.aim_beam(b, c, o, .14 if hot else .025 + _ready_bolt * .02, 2.0 if hot else .5); i += 1
		if hot:
			if foe.tick % 4 == 0: FX.lightning(c, o, color, .12)
			if alive and Geometry3D.get_closest_point_to_segment(Foe.pc, c, o).distance_to(Foe.pc) < 1.3: foe.harm(11.0, o)
	while i < 3: _bolts[i].visible = false; i += 1
	if _ready_bolt > 2.2: _ready_bolt = 0.0
func _ring(n: int, sp: float) -> void:
	var c := foe.center(); var b := Foe.pc - c; var h := foe.flat(b); var slope := clampf(b.dot(Game.up) / maxf(h.length(), 3.0), -1.0, 1.0); h = h.normalized()
	for i in n: var a := (i + .5) * TAU / n; var s := foe.shoot_at(c + h.rotated(Game.up, a) + Game.up * slope * cos(a), sp, 9.0, c); s.color = color; s.size = 1.5
	FX.explosion(c, color, 2.0); Audio.play("explode_small", c, 1.3)
func _fed(amount: float, _from: Vector3) -> void:
	if foe.dead or foe.center().distance_to(Foe.pc) > 45.0: return
	for e in Game.enemies:
		if is_instance_valid(e) and not e.dead and not e.is_boss and e.center().distance_to(foe.center()) < 22.0: e.hp = minf(e.max_hp, e.hp + amount * (.06 if e == foe else .03) * e.max_hp * .5); FX.lightning(Foe.pc, e.center(), color, .25)
func struck(hit: Hit) -> void:
	if kind != "mirrored" or not _up or foe.dead: return
	if hit.source in ["melee", "slam", "parry"]:
		_up = false; _next = 7.0; hit.damage *= 1.5; FX.sphere(foe.center(), color, foe.radius + 2.0, .4); Audio.play("shield_hit", foe.center(), .7); Style.add(25.0, "MIRROR BREAK"); foe.stagger(1.0); return
	bubble.set_instance_shader_parameter("hit", 1.0)
	if hit.depth == 0 and randf() < clampf(hit.damage / 12.0, .15, .6): var s := foe.shoot_at(hit.pos - hit.dir * 20.0, 30.0, 6.0, hit.pos - hit.dir * .6); s.color = color; s.look = "shard"
	hit.damage *= .12; Audio.play("shield_hit", hit.pos, 1.6, -8.0)
func fell(hit: Hit) -> void:
	var c := foe.center(); FX.ring(c, color, 12.0, .7, Game.up); FX.shake(.45, c); Game.hitstop(.06)
	for m in find_children("*", "VisualInstance3D", true, false): m.visible = false
	if kind == "volatile": _ring(18, 15.0); _ring.call_deferred(12, 23.0)
	if kind == "splitting" and foe.id != "" and not (foe.id == "splitter" and foe.get("level") > 0):
		for s in [-1.0, 1.0]:
			var e: Foe = EnemyDB.make(foe.id); e.max_hp *= .5; e.credits = 1; e.spawn_time = .3; Elites._grow(e, .75); e.color = e.color.lerp(color, .5); e.position = foe.global_position + Vector3(s * (foe.radius + .3), 0, 0) + Game.up * .4; foe.get_parent().add_child.call_deferred(e)
	var path := "res://player/pickup.gd"
	if randf() < .6 and ResourceLoader.exists(path):
		var k: Script = load(path)
		if k and k.has_method("drop"): var heal := randf() < .65; k.call("drop", "health" if heal else "focus", c, 15.0 if heal else .5)
	if hit and hit.source == "melee": Style.add(40.0, "CROWN BREAKER")
