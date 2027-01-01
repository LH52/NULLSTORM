class_name Weapon extends Node3D
## Base of every weapon. It is a child of the camera's hand node. Subclasses build a viewmodel in build() and act in tick().
var id := ""
var title := ""
var color := Color.CYAN
var damage := 10.0
var rate := 8.0               ## shots per second
var heat_per_shot := 0.04     ## heat reaches 1: overheated until it is cool. Overdrive: no heat
var cool_rate := 0.45
var heat := 0.0
var overheated := false
var level := 1                ## 1..5, raised by finding the weapon again
var evolved := false          ## at level 5, with a special upgrade. Changes how it works
var player: Player
var muzzle: Node3D
var cool := 0.0               ## time until the next shot
var alt_cool := 0.0
var alt_time := 1.0

func build() -> void: pass
func tick(_delta: float, _fire: bool, _fire_now: bool, _alt: bool, _alt_now: bool) -> void: pass     ## held / just pressed. Called each physics frame while in hand
func background(_delta: float) -> void: pass    ## called when not in hand
func equipped() -> void: pass
func unequipped() -> void: pass

func _ready() -> void:
	muzzle = Node3D.new(); muzzle.position = Vector3(0, 0, -0.8); add_child(muzzle)
	build()
func step(delta: float, in_hand: bool, fire := false, fire_now := false, alt := false, alt_now := false) -> void:
	cool = maxf(0.0, cool - delta); alt_cool = maxf(0.0, alt_cool - delta)
	heat = maxf(0.0, heat - cool_rate * delta * (1.4 if overheated else 1.0))
	if Style.active: heat = 0.0
	if overheated and heat <= 0.0: overheated = false
	if in_hand: tick(delta, fire, fire_now, alt, alt_now)
	else: background(delta)
func ready_to_fire() -> bool: return cool <= 0.0 and not overheated
## Call for each shot: handles fire rate, heat, recoil, sound and the event
func fired(alt := false, kick := 0.6, sound := "") -> void:
	if alt: alt_cool = alt_time
	else:
		cool = 1.0 / (rate * player.stats.v("fire_rate") * (1.35 if Style.active else 1.0))
		heat += heat_per_shot * player.stats.v("heat")
		if heat >= 1.0 and not Style.active: heat = 1.0; overheated = true; Audio.play("overheat")
	player.recoil(kick); FX.muzzle(muzzle.global_position, color, player.aim_dir())
	Audio.play(sound if sound != "" else id, null, randf_range(0.95, 1.05)); Events.weapon_fired.emit(self, alt)
func power() -> float: return damage * (1.0 + 0.25 * (level - 1))
func shots() -> int: return 1 + int(player.stats.v("shot_count"))
func spread_dir(degrees: float, i := 0, n := 1) -> Vector3:      ## i of n: an even fan when there are several shots
	var d := player.aim_dir(); var s := deg_to_rad(degrees * player.stats.v("spread")); var b := Basis.looking_at(d, Game.up if absf(d.dot(Game.up)) < 0.98 else Vector3.RIGHT)
	var yaw := (i - (n - 1) / 2.0) * deg_to_rad(3.0) if n > 1 else 0.0
	return (d.rotated(b.y, yaw + randf_range(-s, s)).rotated(b.x, randf_range(-s, s))).normalized()
func projectile(dir: Vector3, speed: float, dmg: float) -> Shot:    ## a friendly shot with the player's stats. Change it, then Shots.fire(it)
	var s := Shot.new(); s.friendly = true; s.pos = player.aim_from() + dir * 0.6; s.vel = dir * speed * player.stats.v("shot_speed"); s.damage = dmg; s.source = id; s.color = color; s.off = muzzle.global_position - s.pos
	s.pierce = int(player.stats.v("pierce")); s.bounce = int(player.stats.v("bounce")); s.homing = player.stats.v("homing")
	return s
