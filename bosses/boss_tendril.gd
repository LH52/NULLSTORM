class_name BossTendril extends MeshInstance3D
## A bending arm on a curve: idles around its root, rears up and lashes along the floor.
static var _tube: ArrayMesh
var boss: Boss
var index := 0
var root := Callable()         ## func(index) -> Vector3
var rest := Callable()         ## func(index, clock) -> Vector3: where the tip idles
var p := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var thick := 2.4
var lash_t := -1.0
var aim := Vector3.ZERO
var warm := 1.1
var grow := 0.0
var _hit := false
static func mesh_tube() -> ArrayMesh:
	if _tube: return _tube
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 30; var s := 9
	for i in n + 1: for k in s + 1: var a := TAU * k / s; st.add_vertex(Vector3(cos(a), sin(a), float(i) / n))
	for i in n: for k in s: var a := i * (s + 1) + k; for x in [a, a + s + 1, a + 1, a + 1, a + s + 1, a + s + 2]: st.add_index(x)
	_tube = st.commit(); return _tube
static func make(b: Boss, i: int, m: Material, width: float, root_: Callable, rest_: Callable) -> BossTendril:
	var t := BossTendril.new(); t.boss = b; t.index = i; t.mesh = mesh_tube(); t.material_override = m; t.thick = width; t.root = root_; t.rest = rest_; t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; t.custom_aabb = AABB(Vector3.ONE * -200, Vector3.ONE * 400); b.model.add_child(t); return t
func lash(at: Vector3, warm_ := 1.1) -> void:          ## strikes the line from below its root through at
	var d := Boss.flat(at - (root.call(index) as Vector3)).normalized(); aim = Boss.flat(at) + d * 16.0; warm = warm_; lash_t = 0.0; _hit = false
	FX.telegraph_line(Boss.flat(at) - d * 34.0, aim, thick * 2.4, warm, boss.color); Audio.play("boss_charge", at, 1.2, -4.0)
func calm() -> void: lash_t = -1.0
func step(delta: float, clock: float) -> void:
	grow = minf(1.0, grow + delta * .5); var a: Vector3 = root.call(index); var tip: Vector3 = rest.call(index, clock); var k := 1.0 - exp(-delta * 4.0); var mid := Vector3.UP * 8.0; var heat := 0.0
	if lash_t >= 0.0:
		lash_t += delta; var d := Boss.flat(aim - a).normalized()
		if lash_t < warm: tip = a + d * 14.0 + Vector3.UP * (34.0 + 8.0 * lash_t); mid = Vector3.UP * 22.0; heat = lash_t / warm
		elif lash_t < warm + .9:
			tip = aim + Vector3.UP * .8; mid = Vector3.DOWN * 4.0; k = 1.0 - exp(-delta * 26.0); heat = 1.0
			if lash_t - delta < warm + .09 and lash_t >= warm + .09:
				FX.shake(.6, aim); Audio.play("boss_slam", aim)
				for i in 5: FX.explosion(aim - d * i * 9.0, boss.color, 4.0)
			if lash_t > warm + .07 and lash_t < warm + .3 and not _hit and BossFX.alive_player() and BossFX.player_dist(aim - d * 50.0 + Vector3.UP, aim + Vector3.UP) < thick * 1.1 + .4: _hit = true; boss.hit_player(20.0, aim); Game.player.impulse(Vector3.UP * 13.0)
		else: lash_t = -1.0
	p[0] = a; var e := p[3] as Vector3; p[3] = e.lerp(a.lerp(tip, grow), k); p[1] = (p[1] as Vector3).lerp(a.lerp(p[3], .33) + mid, k); p[2] = (p[2] as Vector3).lerp(a.lerp(p[3], .7) + mid * .8, k)
	for i in 4: set_instance_shader_parameter("p%d" % i, p[i])
	set_instance_shader_parameter("thick", thick * grow); set_instance_shader_parameter("heat", heat)
