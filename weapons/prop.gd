class_name WpnProp extends Node3D
## A thing in the world that a weapon moves: a flying slash, a falling piano, a tiny sun. tick(prop, delta) runs each physics frame.
var vel := Vector3.ZERO
var age := 0.0
var life := 5.0
var ticker := Callable()
var ended := Callable()
var data := {}
var maker: Object               ## the weapon; without it this thing is over
static func make(parent: Node, pos: Vector3, life_: float, ticker_ := Callable()) -> WpnProp:
	var p := WpnProp.new(); p.life = life_; p.ticker = ticker_; parent.add_child(p); p.global_position = pos; p.reset_physics_interpolation(); return p
func mesh(m: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, sc := Vector3.ONE, parent: Node3D = null) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.position = pos; i.rotation_degrees = rot; i.scale = sc; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; (parent if parent else self).add_child(i); return i
func end() -> void:
	if is_queued_for_deletion(): return
	queue_free()
	if is_instance_valid(maker) and ended.is_valid(): ended.call(self)
func _physics_process(delta: float) -> void:
	if is_queued_for_deletion(): return
	age += delta
	if not is_instance_valid(maker): queue_free(); return
	if age >= life: end(); return
	if ticker.is_valid(): ticker.call(self, delta)
