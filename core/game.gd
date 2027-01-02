extends Node
## Global state: who is the player, what run is this, which way is up, how fast does time go.
enum State { MENU, PLAY, CHOICE, PAUSED, DEAD, WON }
const SECTORS := ["NEON ABYSS", "SHATTERED ORBIT", "CHROME HIVE", "BLEEDING SUN", "EVENT HORIZON"]
const GRAVITY := 32.0
var state := State.MENU
var player: Player
var arena: Arena
var up := Vector3.UP                 ## the gravity flip event changes this to DOWN. Every ground thing must respect it
var run := {}
var rng := RandomNumberGenerator.new()
var enemies: Array = []              ## living Enemy nodes, kept by Enemy itself
var _slow := {}                      ## id -> [scale, real end time in ms, or -1 until stopped]
var _scale := 1.0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Controls.setup()

func new_run(config: Dictionary) -> void:
	var s: int = config.get("seed", 0)
	if s == 0: s = randi()
	rng.seed = s
	up = Vector3.UP
	_slow.clear()
	run = {"seed": s, "sector": 0, "room": 0, "time": 0.0, "kills": 0, "credits": 0, "upgrades": {}, "collapse": config.get("collapse", 0), "weapon": config.get("weapon", "pulse"),
		"core": config.get("core", "vanguard"), "damage": 0.0, "best_rank": 0, "top_speed": 0.0, "parries": 0, "loop": 0, "stardust": 0, "rerolls": 1, "killed_by": ""}

## How wild the game is (setting "pace"). time: everything; move: the player; enemy, shot: their speed; count: how many; hurt: their damage; rest: seconds between attacks of a boss; fx: shaking, glitches, zoom; boss: health of a Warden
const PACES := [
	{"time": 0.84, "move": 0.84, "enemy": 0.68, "shot": 0.74, "count": 0.55, "hurt": 0.75, "rest": 0.9, "fx": 0.4, "boss": 0.85, "tell": 1.35},
	{"time": 0.93, "move": 0.93, "enemy": 0.85, "shot": 0.88, "count": 0.78, "hurt": 0.9, "rest": 0.4, "fx": 0.7, "boss": 0.95, "tell": 1.15},
	{"time": 1.0, "move": 1.0, "enemy": 1.0, "shot": 1.0, "count": 1.0, "hurt": 1.0, "rest": 0.0, "fx": 1.0, "boss": 1.05, "tell": 1.0},
]
var pace: Dictionary:
	get: return PACES[clampi(int(Save.setting("pace")), 0, 2)]
func playing() -> bool: return state == State.PLAY
func depth() -> float:               ## 0 at the start, +1 for each room, keeps growing in endless loops
	return run.get("loop", 0) * 20.0 + run.get("sector", 0) * 4.0 + run.get("room", 0) if run else 0.0
func enemy_hp_mult() -> float: return 1.6 * (1.0 + depth() * 0.24 + pow(depth() * 0.09, 2.4)) * (1.0 + run.get("collapse", 0) * 0.12)
func enemy_damage_mult() -> float: return pace.hurt * (1.0 + depth() * 0.045) * (1.0 + run.get("collapse", 0) * 0.1)
func add_credits(n: int) -> void:
	run.credits += n
	Events.credits_changed.emit(run.credits)

func slow(id: String, scale: float, real_seconds := -1.0) -> void:   ## slow motion. The lowest active scale wins
	_slow[id] = [scale, -1 if real_seconds < 0 else Time.get_ticks_msec() + int(real_seconds * 1000)]
func unslow(id: String) -> void: _slow.erase(id)
func hitstop(real_seconds := 0.05) -> void: slow("hitstop", 0.05, real_seconds)

func _process(_d: float) -> void:
	var now := Time.get_ticks_msec(); var want := 1.0
	for id in _slow.keys():
		if _slow[id][1] >= 0 and now > _slow[id][1]: _slow.erase(id)
		else: want = minf(want, _slow[id][0])
	if state != State.PLAY and state != State.DEAD: want = 1.0
	var real := get_process_delta_time() / maxf(Engine.time_scale, 0.001)
	_scale = want if want < _scale else lerpf(_scale, want, 1.0 - exp(-real * 14.0))
	Engine.time_scale = clampf(_scale * (pace.time if state == State.PLAY else 1.0), 0.02, 1.0)
	if state == State.PLAY and run: run.time += real
	RenderingServer.global_shader_parameter_set("world_time", fmod(Time.get_ticks_msec() / 1000.0, 3600.0))
	if is_instance_valid(player): RenderingServer.global_shader_parameter_set("player_pos", player.global_position)

func set_accents(a: Color, b: Color) -> void:
	RenderingServer.global_shader_parameter_set("accent_a", a)
	RenderingServer.global_shader_parameter_set("accent_b", b)
	accent_a = a; accent_b = b
var accent_a := Color.CYAN
var accent_b := Color(1, 0, .6)

func flip_gravity() -> void:
	up = -up
