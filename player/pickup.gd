class_name Pickup extends Node3D
## Glowing orbs. Pickup.drop("health" | "focus" | "credits", position, amount). One node moves and draws them all.
const MAX := 300
const KINDS := {"health": {"color": Color(0.15, 1.0, 0.45), "size": 0.34, "life": 16.0}, "focus": {"color": Color(0.6, 0.35, 1.0), "size": 0.3, "life": 16.0}, "credits": {"color": Color(1.0, 0.75, 0.15), "size": 0.24, "life": 40.0}}
class Orb:
	var kind := ""; var pos := Vector3.ZERO; var vel := Vector3.ZERO; var amount := 1.0; var age := 0.0; var floor_h := -INF; var check := 0.0; var pulled := false; var spin := 0.0; var gone := false
static var _me: Pickup
var _orbs: Array[Orb] = []
var _mm := {}
var _halo: MultiMesh
var _all := false                 ## the fight is over: everything flies to the player
const SOLID := "shader_type spatial; render_mode unshaded, shadows_disabled; global uniform float beat; varying vec4 c; void vertex(){ c = COLOR; } void fragment(){ float f = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6); ALBEDO = mix(c.rgb * 0.9, c.rgb * 2.6 + vec3(0.15), f) * (1.0 + beat * 0.5); }"
const HALO := "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled; global uniform float beat; global uniform float world_time; varying vec4 c; void vertex(){ c = COLOR; MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); } void fragment(){ vec2 p = UV * 2.0 - 1.0; float r = length(p); float g = pow(max(0.0, 1.0 - r), 2.4); float ring = smoothstep(0.05, 0.0, abs(r - 0.72 - beat * 0.1)) * (0.35 + 0.35 * sin(atan(p.y, p.x) * 3.0 + world_time * 5.0)); ALBEDO = c.rgb * 1.5; ALPHA = (g * 0.5 + max(ring, 0.0)) * c.a; }"

static func drop(kind: String, pos: Vector3, amount := 1.0) -> void:
	if not KINDS.has(kind) or not is_instance_valid(Game.player): return
	if not is_instance_valid(_me) or _me.is_queued_for_deletion():
		var at: Node = Game.arena if is_instance_valid(Game.arena) else Game.player.get_parent()
		if at == null: return
		_me = Pickup.new(); at.add_child(_me)
	_me._add(kind, pos, amount)
static func count(kind := "") -> int:
	return 0 if not is_instance_valid(_me) else _me._orbs.reduce(func(n, o): return n + (1 if kind == "" or o.kind == kind else 0), 0)
func _add(kind: String, pos: Vector3, amount: float) -> void:
	if _orbs.size() >= MAX: _orbs.pop_front()
	var o := Orb.new(); o.kind = kind; o.pos = pos; o.amount = amount; o.spin = randf() * TAU; o.pulled = _all
	var a := randf() * TAU; o.vel = Vector3(cos(a), 0, sin(a)) * randf_range(2.0, 7.0) + Game.up * randf_range(6.0, 11.0); _orbs.append(o)
func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF; process_mode = PROCESS_MODE_PAUSABLE; top_level = true
	_mm.health = _make(_plus(), SOLID); var s := SphereMesh.new(); s.radius = 0.5; s.height = 1.2; s.radial_segments = 4; s.rings = 1; _mm.focus = _make(s, SOLID)
	var c := CylinderMesh.new(); c.top_radius = 0.5; c.bottom_radius = 0.5; c.height = 0.22; c.radial_segments = 6; c.rings = 0; _mm.credits = _make(c, SOLID)
	var q := QuadMesh.new(); q.size = Vector2.ONE; _halo = _make(q, HALO)
	Events.room_cleared.connect(_collect)
func _collect() -> void:
	_all = true
	for o in _orbs: o.pulled = true
func _make(mesh: Mesh, code: String) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = mesh; mm.instance_count = MAX; mm.visible_instance_count = 0
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000)
	var sh := Shader.new(); sh.code = code; var m := ShaderMaterial.new(); m.shader = sh; i.material_override = m; add_child(i); return mm
func _plus() -> Mesh:
	var st := SurfaceTool.new()
	for s in [Vector3(1, 0.34, 0.34), Vector3(0.34, 1, 0.34)]:
		var b := BoxMesh.new(); b.size = s; st.append_from(b, 0, Transform3D())
	return st.commit()
func _process(delta: float) -> void:
	var p := Game.player; var ok := is_instance_valid(p) and not p.dead; var up := Game.up; var n := {"health": 0, "focus": 0, "credits": 0}; var hn := 0; var space := get_world_3d().direct_space_state
	var c := p.center() if ok else Vector3.ZERO; var reach: float = 6.0 * p.stats.v("pickup_range") if ok else 0.0; var need: bool = ok and p.hp < p.stats.v("max_hp") - 0.5
	for o in _orbs:
		o.age += delta; var k: Dictionary = KINDS[o.kind]
		if o.age > k.life and not o.pulled: o.gone = true; continue
		var d := c - o.pos; var l := d.length(); var wanted := ok and (o.kind != "health" or need)
		if wanted and o.age > 0.25 and (l < reach or o.pulled): o.pulled = true
		if o.pulled and wanted:
			o.vel = o.vel.lerp(d / maxf(l, 0.01) * (26.0 + p.velocity.length() + o.age * 4.0), 1.0 - exp(-delta * 9.0)); o.pos += o.vel * delta
			if l < 1.3 + o.vel.length() * delta: _take(o, p); continue
		else:
			if o.pulled and not _all: o.pulled = false
			o.check -= delta
			if o.check <= 0.0:
				o.check = 0.3; var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(o.pos + up * 0.3, o.pos - up * 30.0, 1)); o.floor_h = r.position.dot(up) if r else -INF
			o.vel -= up * 24.0 * delta; o.pos += o.vel * delta; var h := o.pos.dot(up)
			if h < o.floor_h + 0.7:
				o.pos += up * (o.floor_h + 0.7 - h); var v := o.vel.dot(up); o.vel = (o.vel - up * v) * 0.6 + up * (-v * 0.45 if v < -3.0 else 0.0)
			elif absf(h) > 400.0: o.gone = true; continue
		var fade := clampf((k.life - o.age) / 2.5, 0.0, 1.0) if not o.pulled else 1.0; var blink := 1.0 if fade >= 1.0 else 0.6 + 0.4 * signf(sin(o.age * 22.0))
		var size: float = k.size * (0.8 + 0.25 * minf(2.0, sqrt(o.amount / (1.0 if o.kind == "credits" else 5.0)))) * minf(1.0, o.age * 6.0); var b := Basis(up, o.spin + o.age * 3.0)
		if o.kind == "credits": b = b * Basis(Vector3.RIGHT, PI / 2)
		var at := o.pos + up * sin(o.age * 3.0 + o.spin) * 0.12; var mm: MultiMesh = _mm[o.kind]; var i: int = n[o.kind]
		mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * size * blink), at)); mm.set_instance_color(i, k.color); n[o.kind] = i + 1
		_halo.set_instance_transform(hn, Transform3D(Basis().scaled(Vector3.ONE * size * 3.4), at)); _halo.set_instance_color(hn, Color(k.color, blink)); hn += 1
	for k in n: _mm[k].visible_instance_count = n[k]
	_halo.visible_instance_count = hn
	_orbs = _orbs.filter(func(o): return not o.gone)
func _take(o: Orb, p: Player) -> void:
	o.gone = true
	match o.kind:
		"health": p.heal(o.amount)
		"focus": p.gain_focus(o.amount)
		"credits": Game.add_credits(int(ceilf(o.amount * p.stats.v("credits"))))
	p.view.pulse(0.35); Audio.play("pickup", null, randf_range(0.95, 1.1), -6.0); FX.hit_spark(o.pos, Game.up, null); Events.pickup_taken.emit(o.kind, o.amount)
