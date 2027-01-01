class_name Enemy extends CharacterBody3D
## Base of every enemy. Subclasses set the numbers in _init, build their body in build(), and think in ai(delta).
signal died(enemy)
var id := ""
var max_hp := 40.0            ## before scaling
var hp := 40.0
var radius := 0.9             ## rough size, also the collision sphere
var height := 0.0             ## center offset above the origin along Game.up (ground enemies stand on their origin)
var speed := 8.0
var flying := false
var touch_damage := 10.0
var credits := 3
var color := Color(1, 0.2, 0.5)
var is_boss := false
var elite := ""               ## set by the director: "" or an elite kind, see enemies/elites.gd
var knock_resist := 0.0       ## 0..1
var dead := false
var active := false           ## false while the spawn animation plays
var age := 0.0
var spawn_time := 0.7
var status := {}              ## "burn" "freeze" "shock" "mark" "weaken" -> {time, power}
var push := Vector3.ZERO      ## knockback velocity
var model: Node3D             ## put all meshes under this
var full_scale := 1.0         ## size of the model after the spawn animation
var _touch := 0.0
var _flash := 0.0

func build() -> void: pass                                   ## create meshes under model
func ai(_delta: float) -> void: pass                         ## set velocity. Called only when active and not frozen
func on_death(_hit: Hit) -> void: pass
func on_hurt(_hit: Hit) -> void: pass

func _ready() -> void:
	collision_layer = 4; collision_mask = 1; motion_mode = MOTION_MODE_FLOATING if flying else MOTION_MODE_GROUNDED
	model = Node3D.new(); add_child(model)
	var c := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = radius; c.shape = s; c.position = Vector3.UP * height; add_child(c)
	if not is_boss: max_hp *= Game.enemy_hp_mult()
	hp = max_hp; touch_damage *= Game.enemy_damage_mult()
	Game.enemies.append(self)
	build()
	model.scale = Vector3.ONE * 0.01
	var tw := create_tween(); tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS); tw.tween_property(model, "scale", Vector3.ONE * full_scale, spawn_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	FX.spawn_in(global_position, color, radius)
	Events.enemy_spawned.emit(self)
func _exit_tree() -> void: Game.enemies.erase(self)
func center() -> Vector3: return global_position + Game.up * height

func _physics_process(delta: float) -> void:
	if dead: return
	age += delta
	if not active:
		if age >= spawn_time: active = true
		else: return
	_statuses(delta)
	if dead: return
	var slow := 1.0
	if status.has("freeze"): slow = maxf(0.0, 1.0 - status.freeze.power)
	up_direction = Game.up
	if slow > 0.05: ai(delta * slow)
	if not flying and not is_on_floor(): velocity -= Game.up * Game.GRAVITY * delta
	push = push.lerp(Vector3.ZERO, 1.0 - exp(-delta * 5.0))
	var keep := velocity
	velocity = velocity * slow + push
	move_and_slide()
	velocity = keep if slow < 1.0 or push.length() > 0.5 else velocity
	if is_instance_valid(Game.arena) and Game.arena.is_out(global_position):
		global_position = Game.arena.spawn_point("air" if flying else "ground"); reset_physics_interpolation(); velocity = Vector3.ZERO
	_touch -= delta
	var p = Game.player
	if touch_damage > 0.0 and _touch <= 0.0 and is_instance_valid(p) and p.can_be_hit() and p.center().distance_to(center()) < radius + 1.0:
		_touch = 0.8; p.hurt(touch_damage, center())
func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta * 8.0
		set_flash(maxf(_flash, 0.0))
func set_flash(x: float) -> void:            ## white hit flash. Materials made with FX.enemy_material read this instance uniform
	for m in _meshes(): m.set_instance_shader_parameter("flash", x)
var _mesh_cache: Array = []
func _meshes() -> Array:
	if _mesh_cache.is_empty(): _mesh_cache = model.find_children("*", "GeometryInstance3D", true, false)
	return _mesh_cache

func take_hit(hit: Hit) -> float:
	if dead: return 0.0
	var d := hit.damage
	if status.has("mark"): d *= 1.0 + status.mark.power
	hp -= d; _flash = 1.0
	if hit.knock != 0.0: push += hit.dir * hit.knock * (1.0 - knock_resist) * (Game.player.stats.v("knock") if is_instance_valid(Game.player) else 1.0) / maxf(0.5, radius)
	on_hurt(hit)
	FX.damage_number(hit.pos, d, hit.crit, hit.element)
	if hp <= 0.0: die(hit)
	return d
func die(hit: Hit = null) -> void:
	if dead: return
	dead = true; collision_layer = 0
	if Game.run: Game.run.kills += 1
	on_death(hit)
	FX.enemy_death(self, hit)
	died.emit(self); Events.enemy_killed.emit(self, hit if hit else Hit.make(0, "world"))
	queue_free()

func add_status(kind: String, time: float, power: float) -> void:   ## burn: damage per second. freeze: slow 0..1. mark: extra damage taken. weaken: less damage dealt
	if is_boss and kind == "freeze": power *= 0.3
	var d: float = Game.player.stats.v("duration") if is_instance_valid(Game.player) else 1.0
	var s: Dictionary = status.get(kind, {"time": 0.0, "power": 0.0, "tick": 0.0})
	s.time = maxf(s.time, time * d); s.power = maxf(s.power, power) if kind != "burn" else s.power + power
	status[kind] = s
func _statuses(delta: float) -> void:
	for k in status.keys():
		var s: Dictionary = status[k]; s.time -= delta
		if k == "burn":
			s.tick = s.get("tick", 0.0) + delta
			if s.tick >= 0.5:
				s.tick = 0.0
				var h := Hit.make(s.power * 0.5, "upgrade:burn", center(), Vector3.UP); h.element = "fire"; h.depth = 2; h.can_crit = false
				Combat.damage(self, h)
				if dead: return
		if s.time <= 0.0: status.erase(k)

# ---- helpers for ai() ----
func to_player() -> Vector3: return (Game.player.center() - center()) if is_instance_valid(Game.player) else Vector3.FORWARD
func face(dir: Vector3, delta: float, turn := 8.0) -> void:       ## turns the model toward dir
	if dir.length() < 0.01: return
	var u := Game.up if absf(dir.normalized().dot(Game.up)) < 0.98 else Vector3.RIGHT
	model.global_basis = Basis(model.global_basis.get_rotation_quaternion().slerp(Basis.looking_at(dir, u).get_rotation_quaternion(), 1.0 - exp(-delta * turn))).scaled(model.scale)
func steer(want: Vector3, delta: float, accel := 30.0) -> void:   ## moves velocity toward want. Ground enemies keep their fall speed
	if flying: velocity = velocity.move_toward(want, accel * delta)
	else:
		var v := velocity.dot(Game.up); velocity = (velocity - Game.up * v).move_toward(want - Game.up * want.dot(Game.up), accel * delta) + Game.up * v
func avoid(want: Vector3, ahead := 5.0) -> Vector3:               ## bends a wanted velocity around walls
	if want.length() < 0.1: return want
	var c := center(); var d := want.normalized(); var sp := get_world_3d().direct_space_state
	if sp.intersect_ray(PhysicsRayQueryParameters3D.create(c, c + d * ahead, 1)).is_empty(): return want
	for a in [0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
		var t := d.rotated(Game.up, a)
		if sp.intersect_ray(PhysicsRayQueryParameters3D.create(c, c + t * ahead, 1)).is_empty(): return t * want.length()
	return Game.up * want.length() if flying else -want
func separation(dist := 3.0) -> Vector3:                          ## away from nearby friends
	var out := Vector3.ZERO; var c := global_position
	for e in Game.enemies:
		if e == self or not is_instance_valid(e): continue
		var d: Vector3 = c - e.global_position; var l := d.length_squared()
		if l < dist * dist and l > 0.001: out += d / l
	return out
func shoot_at(pos: Vector3, speed_ := 26.0, damage := 10.0, from := Vector3.INF) -> Shot:    ## returns the shot so it can be changed
	var s := Shot.new(); s.pos = center() if from == Vector3.INF else from; s.vel = (pos - s.pos).normalized() * speed_; s.damage = damage * (1.0 - status.weaken.power if status.has("weaken") else 1.0); s.color = color; s.radius = 0.35; s.size = 1.3; s.owner_node = self
	return Shots.fire(s)
func lead(speed_: float, amount := 1.0) -> Vector3:               ## where to aim to hit a moving player
	var p = Game.player
	return p.center() + p.velocity * amount * (p.center().distance_to(center()) / speed_)
