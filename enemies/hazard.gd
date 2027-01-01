class_name Hazard extends Node3D
## Dangerous things enemies leave behind: "shock" ring, frozen "time", "rift" that lets mites in.
var kind := "shock"
var color := Color.RED
var damage := 16.0
var reach := 20.0
var speed := 20.0
var life := 4.0
var delay := 0.0
var who := "THE NULL"
var maker: Foe = null
var up := Vector3.UP
var _r := 0.0
var _t := 0.0
var _hit := false
var _m: MeshInstance3D
var _next := 0.0
static func _wall() -> Mesh:
	var c := CylinderMesh.new(); c.top_radius = 1.0; c.bottom_radius = 1.0; c.height = 1.0; c.radial_segments = 64; c.rings = 0; c.cap_top = false; c.cap_bottom = false; return c
static var _ring_mesh: Mesh
static var _ball_mesh: Mesh
static func make(kind_: String, at: Vector3, foe: Foe, set_ := {}) -> Hazard:
	var h := Hazard.new(); h.kind = kind_; h.maker = foe; h.color = foe.color; h.who = foe.title; h.up = Game.up; h.damage *= foe.hurt_mult()
	for k in set_: h.set(k, set_[k])
	var home: Node = Game.arena if is_instance_valid(Game.arena) else foe.get_parent()
	h.position = at; h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; home.add_child(h); return h
## Shock ring on the floor: jump over it
static func shock(at: Vector3, foe: Foe, reach_ := 20.0, speed_ := 20.0, dmg := 15.0) -> Hazard:
	return make("shock", at, foe, {"reach": reach_, "speed": speed_, "damage": dmg * foe.hurt_mult()})
func _ready() -> void:
	if _ring_mesh == null:
		_ring_mesh = _wall(); var s := SphereMesh.new(); s.radius = 1.0; s.height = 2.0; s.radial_segments = 40; s.rings = 20; _ball_mesh = s
	_m = MeshInstance3D.new(); _m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_m)
	match kind:
		"shock": _m.mesh = _ring_mesh; _m.material_override = Kit.material("wave"); _r = 1.0; if up.y < 0.0: rotation.x = PI
		"time": _m.mesh = _ball_mesh; _m.material_override = Kit.material("bubble"); _m.set_instance_shader_parameter("kind", 1)
		"rift": _m.mesh = Kit.quad_mesh(); _m.material_override = Kit.material("rift"); _m.scale = Vector3.ONE * 0.01
	_m.set_instance_shader_parameter("tint", color); _draw(0.0)
func _draw(d: float) -> void:
	match kind:
		"shock":
			_m.scale = Vector3(_r, 1.5, _r); _m.position.y = 0.75; _m.set_instance_shader_parameter("fade", clampf((_r / reach - 0.75) * 4.0, 0.0, 1.0))
		"time":
			var k := clampf(_t / maxf(delay, 0.01), 0.0, 1.0) if _t < delay else 1.0; _m.scale = Vector3.ONE * reach * (ease(k, 0.3)); _m.set_instance_shader_parameter("power", 0.35 if _t < delay else 1.0); _m.set_instance_shader_parameter("fade", clampf(_t - delay - life + 0.5, 0.0, 0.5) * 2.0); _m.rotate_y(d * 0.3)
		"rift":
			var cam := get_viewport().get_camera_3d(); var k := minf(_t / 0.5, 1.0) * clampf((life - _t) / 0.4, 0.01, 1.0); _m.scale = Vector3.ONE * maxf(0.01, reach * 2.0 * k)
			if cam and cam.global_position.distance_to(global_position) > 0.5: _m.look_at(cam.global_position, up if absf((cam.global_position - global_position).normalized().dot(up)) < 0.98 else Vector3.RIGHT)
func _process(d: float) -> void: _draw(d)
func _physics_process(delta: float) -> void:
	_t += delta; var p: Player = Game.player if is_instance_valid(Game.player) and not Game.player.dead else null
	match kind:
		"shock":
			_r += speed * delta
			if _r > reach: queue_free(); return
			if p and not _hit:
				var d := p.global_position - global_position; var h := d.dot(up); var f := (d - up * h).length()
				if h < 1.25 and h > -1.5 and absf(f - _r) < 0.6 + speed * delta * 0.5 and p.can_be_hit(): _hit = true; p.hurt(damage, global_position, who); p.impulse(up * 9.0)
		"time":
			if _t > delay + life: queue_free(); return
			if _t < delay or p == null: return
			if p.center().distance_to(global_position) < reach:      # your time belongs to it: everything of yours crawls
				var v := p.velocity; var l := v.length()
				if l > 9.0: p.velocity = v * (1.0 - minf(0.5, delta * 7.0) * (l - 9.0) / l)
				if not p.focusing: p.focus = maxf(0.0, p.focus - delta * 0.12)
			if Engine.get_physics_frames() % 2 == 0:
				for s: Shot in Shots.list:
					if s.friendly and not s.dead and s.pos.distance_squared_to(global_position) < reach * reach and s.vel.length_squared() > 200.0: s.vel *= 0.8
		"rift":
			if _t > life or (maker != null and not is_instance_valid(maker)) or (is_instance_valid(maker) and maker.dead): _close(); return
			_next -= delta
			if _t > 0.5 and _next <= 0.0:
				_next = 0.45
				if Swarm.count() < 420: Swarm.spawn(global_position, 4, 1.0)
func _close() -> void:
	if kind != "done": kind = "done"; FX.sphere(global_position, color, reach * 1.4, 0.3); queue_free()
