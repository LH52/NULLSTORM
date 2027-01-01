class_name Player extends CharacterBody3D
## STUB with the public functions every other part uses. The player agent replaces the inside and keeps them.
## The origin is at the feet. Camera at eye height 1.65 along Game.up.
var stats := Stats.new()
var hp := 100.0
var shield := 0.0
var dead := false
var invuln := 0.0             ## seconds
var god := false
var camera: Camera3D
var hand: Node3D              ## weapons are children of this
var weapons: Array[Weapon] = []
var slot := 0
var focus := 1.0              ## slow-time energy 0..1
var focusing := false
var dash_charges := 2.0
var grapple_cool := 0.0       ## 0..1, 0 is ready
var wallrunning := 0          ## -1 left, 1 right
var sliding := false
var grappling := false
var yaw := 0.0
var pitch := 0.0

var weapon: Weapon:
	get: return weapons[slot] if slot < weapons.size() else null
func _ready() -> void:
	collision_layer = 2; collision_mask = 1
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.4; s.height = 1.8; c.shape = s; c.position.y = 0.9; add_child(c)
	camera = Camera3D.new(); camera.position.y = 1.65; camera.fov = 100; camera.far = 3000; add_child(camera); camera.make_current()
	hand = Node3D.new(); hand.position = Vector3(0.28, -0.25, -0.3); camera.add_child(hand)
	hp = stats.v("max_hp")
func center() -> Vector3: return global_position + Game.up * 0.95
func aim_from() -> Vector3: return camera.global_position
func aim_dir() -> Vector3: return -camera.global_basis.z
func can_be_hit() -> bool: return not dead and invuln <= 0.0
func hurt(amount: float, from_pos: Vector3, source := "") -> void:
	if not can_be_hit() or god: return
	amount *= stats.v("damage_taken") * 100.0 / (100.0 + stats.v("armor")); hp -= amount; invuln = 0.35
	Events.player_hurt.emit(amount, from_pos)
	if hp <= 0.0: dead = true; Game.run.killed_by = source; Events.player_died.emit()
func heal(amount: float) -> void:
	hp = minf(stats.v("max_hp"), hp + amount * stats.v("heal_mult")); Events.player_healed.emit(amount)
func launch(v: Vector3) -> void: velocity = v                 ## jump pads, explosions: sets velocity
func impulse(v: Vector3) -> void: velocity += v
func recoil(_kick: float) -> void: pass                       ## camera and hand kick
func teleport(x: Transform3D) -> void:
	global_position = x.origin; yaw = x.basis.get_euler().y; pitch = 0.0; velocity = Vector3.ZERO; reset_physics_interpolation()
func give_weapon(id: String) -> Weapon:                       ## new weapon (max 4), or a level up when already owned
	for w in weapons:
		if w.id == id: w.level = mini(5, w.level + 1); return w
	var w := WeaponDB.make(id); w.player = self; hand.add_child(w); weapons.append(w); select(weapons.size() - 1); return w
func select(i: int) -> void:
	if i < 0 or i >= weapons.size(): return
	slot = i
	for k in weapons.size(): weapons[k].visible = k == i
	Events.weapon_changed.emit(weapon)
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Game.playing(): yaw -= e.relative.x * 0.002; pitch = clampf(pitch - e.relative.y * 0.002, -1.55, 1.55)
func _physics_process(delta: float) -> void:
	invuln -= delta; rotation.y = yaw; camera.rotation.x = pitch
	if dead or not Game.playing(): return
	var i := Input.get_vector("left", "right", "forward", "back"); var w := global_basis * Vector3(i.x, 0, i.y) * 14.0 * stats.v("speed")
	velocity.x = lerpf(velocity.x, w.x, delta * 8); velocity.z = lerpf(velocity.z, w.z, delta * 8); velocity.y -= Game.GRAVITY * delta
	if is_on_floor() and Input.is_action_pressed("jump"): velocity.y = 13.0
	move_and_slide()
	for k in weapons: k.step(delta, k == weapon, Input.is_action_pressed("fire"), Input.is_action_just_pressed("fire"), Input.is_action_pressed("alt"), Input.is_action_just_pressed("alt"))
	if Input.is_action_just_pressed("overdrive"): Style.overdrive()
	if Game.arena.is_out(global_position): hurt(20, global_position, "THE VOID"); teleport(Game.arena.player_start)
