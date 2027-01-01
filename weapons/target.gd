class_name WpnTarget extends Area3D
## A thing made by a weapon that every shot can hit (star core, prism, tesla node). It looks like an enemy to Combat, but is not in Game.enemies.
var dead := false
var is_boss := false
var elite := ""
var id := "prop"
var hp := 1.0
var max_hp := 1.0
var radius := 0.5
var credits := 0
var color := Color.WHITE
var status := {}
var push := Vector3.ZERO
var velocity := Vector3.ZERO
var speed := 0.0
var height := 0.0
var flying := true
var active := true
var vel := Vector3.ZERO
var age := 0.0
var maker: Object               ## the weapon; without it this thing is over
var hit_by := Callable()        ## func(hit)
var ticker := Callable()        ## func(delta)
var spin: Node3D                ## visuals
func _init(r := 0.5) -> void:
	radius = r; collision_layer = 4; collision_mask = 0; monitoring = false
	var c := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = r; c.shape = s; add_child(c); spin = Node3D.new(); add_child(spin)
func center() -> Vector3: return global_position
func take_hit(h: Hit) -> float:
	if dead: return 0.0
	h.proc = 0.0
	if is_instance_valid(maker) and hit_by.is_valid(): hit_by.call(h)
	return 0.0
func die(_h = null) -> void:
	if dead: return
	dead = true; collision_layer = 0; queue_free()
func add_status(_k: String, _t: float, _p: float) -> void: pass
func set_flash(_x: float) -> void: pass
func _physics_process(delta: float) -> void:
	if dead: return
	age += delta
	if not is_instance_valid(maker): die()
	elif ticker.is_valid(): ticker.call(delta)
