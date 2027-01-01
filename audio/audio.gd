extends Node
## Everything you hear: synchronous music layers mixed by style, the beat clock, and all sound effects. Made from nothing by audio/gen/*.py

# ------------------------------------------------ public: others read or call these
var bpm := 128.0
var track := ""                       ## what plays now
var key := 0                          ## root note of the track in semitones above C: pitch() fits sounds to the music
var beat_index := 0

## Sound effect. pos null: not positional. volume in dB. Names without a file never crash
func play(sound: String, pos = null, pitch_scale := 1.0, volume := 0.0) -> void:
	var d: Snd = _snd.get(sound)
	if d == null and ALIAS.has(sound): var a: Array = ALIAS[sound]; d = _snd.get(a[0]); pitch_scale *= a[1]; volume += a[2]
	elif d == null and _near(sound) != "": d = _snd[_near(sound)]
	if d == null: return
	var now := Time.get_ticks_msec()
	if now - d.last < d.gap: return
	var dist := 0.0; var iface := d.ui or get_tree().paused      # while paused only the interface players run
	var p3: bool = pos is Vector3 and not iface
	if p3:
		var cam := get_viewport().get_camera_3d()
		if cam: dist = cam.global_position.distance_to(pos)
		if dist > d.reach: return
	var rank := d.prio * 1000.0 - dist * 4.0
	var v := _voice(d, 2 if iface else (0 if p3 else 1), rank, now)
	if v == null: return
	d.last = now; d.rise = d.rise + 1 if now - d.rise_t < 700 else 0; d.rise_t = now
	var i := randi() % d.files.size()
	if i == d.prev and d.files.size() > 1: i = (i + 1) % d.files.size()
	d.prev = i
	var pt := pitch_scale * randf_range(1.0 - d.spread, 1.0 + d.spread)
	if d.climb > 0.0: pt *= 1.0 + minf(d.rise, 14) * d.climb
	if not iface: pt *= _world_pitch
	v.sound = d; v.rank = rank; v.start = now; d.live.append(v)
	var n = v.node
	n.stream = d.files[i]; n.pitch_scale = clampf(pt, 0.05, 6.0); n.volume_db = d.vol + volume
	if p3: n.position = pos
	v.stop = now + int(d.files[i].get_length() * 1000.0 / n.pitch_scale) + 30
	n.play()

## "menu" "sector0".."sector4" "boss" "final" "shop" "win" "". Changes on the next bar line
func music(t: String) -> void:
	_want = t
	if t == "" : _swap_at = 0.0; return
	if track == "" or _tape >= 0.0 or not _cur.playing: _swap_at = -1.0
	elif t != track: _swap_at = ceilf(_pos / 4.0 + 0.02) * 4.0
## 0..1 mixes layers in. Style also drives it: the higher one counts
func set_intensity(x: float) -> void: _forced = clampf(x, 0.0, 1.0)
## Short musical hit in the key of the track, on the next half beat: "boss" "room_clear" "upgrade" "wave" "overdrive" "rank_up" "death" "win"
func stinger(n: String) -> void:
	if n.begins_with("rank"): n = "rank_up"
	if Time.get_ticks_msec() - _sting_t.get(n, -9999) < 1500: return          # several parts of the game may ask for the same one
	_sting_t[n] = Time.get_ticks_msec()
	if not _sting.has(n):
		if not _warned.has("st_" + n): _warned["st_" + n] = true; push_warning("Audio: no stinger '%s'" % n)
		return
	_queue.append([_pos if n == "death" else ceilf(_pos / 4.0 + 0.6) * 4.0 if n == "win" else ceilf(_pos * 2.0 + 0.05) / 2.0, n])
func beat_phase() -> float: return fposmod(_pos, 1.0)          ## 0..1 within the current beat
func bar_phase() -> float: return fposmod(_pos / 4.0, 1.0)
func beat_time() -> float: return 60.0 / bpm                   ## seconds per beat
func pitch(semitones: float) -> float: return pow(2.0, semitones / 12.0)
func key_pitch(semitones := 0.0) -> float: return pitch(wrapf(key, -6.0, 6.0) + semitones)   ## pitch for a sound that was made in C
## Filter build-up until the next bar, then everything drops back in
func drop() -> void:
	if _tape < 0.0 and track != "": _build_from = _pos; _build_to = ceilf(_pos / 4.0 + 0.3) * 4.0

# ------------------------------------------------ sounds
class Snd:
	var files: Array[AudioStream] = []
	var vol := -6.0; var most := 4; var gap := 25; var prio := 5.0; var spread := 0.05; var climb := 0.0; var reach := 220.0; var size := 12.0; var ui := false
	var last := -9999; var prev := -1; var rise := 0; var rise_t := 0
	var live: Array[Voice] = []
class Voice:
	var node; var pool := 0; var sound: Snd; var rank := 0.0; var start := 0; var stop := 0
# prefix -> [dB, voices, gap ms, priority, random pitch, climb]. The longest prefix that fits wins
const MIX := {
	"": [-7, 4, 30, 5, .05], "pulse": [-8, 5, 30, 8, .04], "pulse_alt": [-4, 2, 60, 9, .03], "shatter": [-4, 3, 60, 9, .04], "rail": [-2.5, 2, 80, 9, .03], "singularity": [-3, 2, 80, 9, .03], "saw": [-6, 3, 40, 8, .05],
	"arc": [-10, 5, 30, 8, .07], "arc_alt": [-4, 2, 60, 9, .04], "swarm": [-8, 5, 25, 8, .07], "sun": [-6, 4, 40, 8, .05], "sun_alt": [-3, 2, 60, 9, .03], "blade": [-6, 4, 40, 8, .06], "chaos": [-6, 4, 35, 8, .1], "overheat": [-5, 1, 200, 9, 0], "evolve": [-2, 1, 100, 10, 0],
	"weapon_swap": [-10, 2, 40, 7, .03], "jump": [-13, 2, 40, 6, .05], "double_jump": [-10, 2, 40, 6, .05], "land": [-14, 2, 60, 5, .06], "land_hard": [-7, 2, 60, 7, .04], "dash": [-7, 3, 50, 8, .05], "slide": [-13, 1, 120, 5, .05], "wallrun": [-13, 1, 120, 5, .05], "walljump": [-10, 2, 50, 6, .05],
	"grapple": [-8, 2, 50, 7, .04], "slam": [-2, 2, 80, 9, .04], "punch": [-9, 2, 50, 7, .06], "punch_hit": [-3, 3, 50, 9, .05], "parry": [-1, 2, 50, 10, .02], "focus": [-5, 1, 80, 9, 0], "hurt": [-4, 2, 90, 10, .05], "heal": [-10, 1, 150, 6, .02], "shield_break": [-3, 1, 100, 9, .03], "revive": [0, 1, 100, 10, 0], "step": [-21, 2, 90, 2, .1],
	"enemy_shoot": [-8, 7, 25, 4, .09], "enemy_charge": [-8, 4, 50, 6, .06], "enemy_leap": [-8, 4, 50, 5, .1], "enemy_spawn": [-11, 4, 45, 3, .1], "enemy_die": [-5, 6, 28, 6, .1], "enemy_die_big": [-1, 3, 60, 8, .05], "laser_sight": [-10, 4, 50, 7, .03], "shield_hit": [-9, 4, 35, 4, .07],
	"explode_small": [-5, 6, 30, 6, .1], "explode_big": [0, 4, 50, 8, .07], "mite_bite": [-13, 3, 45, 4, .12], "mite_die": [-12, 7, 22, 3, .14], "teleport": [-8, 4, 40, 5, .07], "summon": [-5, 2, 80, 6, .05],
	"boss": [1, 3, 60, 10, .03], "boss_hurt": [-4, 1, 350, 7, .08], "boss_die": [5, 1, 500, 10, 0], "jump_pad": [-6, 2, 60, 7, .03], "boost": [-7, 2, 60, 7, .03], "portal": [-4, 2, 80, 8, 0], "event_warn": [-5, 1, 400, 10, 0], "gravity_flip": [-2, 1, 200, 10, 0], "meteor": [-1, 4, 60, 7, .1], "collapse": [-1, 3, 80, 8, .07], "laser_hum": [-13, 4, 80, 3, .03], "glass": [-9, 4, 40, 4, .1],
	"hit": [-15, 4, 28, 6, .05], "hit_crit": [-11, 3, 40, 7, .01], "kill": [-5, 4, 35, 8, .05], "kill_tone": [-15, 4, 45, 6, 0], "pickup": [-11, 3, 40, 5, 0, .035], "pickup_credits": [-14, 4, 30, 4, 0, .04], "achievement": [-4, 1, 300, 10, 0], "rank_up": [-5, 1, 100, 10, 0], "overdrive": [0, 1, 200, 10, 0], "low_health": [-5, 2, 100, 10, 0], "room_clear": [-4, 1, 300, 10, 0],
	"zap": [-9, 4, 40, 6, .08], "thunder": [-2, 3, 60, 8, .07], "freeze": [-9, 3, 50, 5, .07], "ghost": [-10, 2, 80, 5, .1], "glitch": [-11, 3, 50, 4, .1], "graze": [-10, 3, 50, 6, .06], "laser": [-9, 4, 40, 5, .06], "mark": [-12, 3, 50, 5, .04], "void": [-7, 3, 60, 6, .07], "sonic": [-4, 2, 80, 8, .05], "star": [-12, 3, 50, 5, .04],
	"steam": [-7, 3, 60, 5, .07], "bass": [-5, 2, 80, 7, 0], "execute": [-4, 2, 60, 8, .05], "jackpot": [-5, 1, 200, 9, 0], "rewind": [-3, 1, 200, 9, 0], "chaos_piano": [-2, 2, 80, 9, .08], "rail_ready": [-11, 1, 80, 7, 0], "rail_perfect": [-7, 2, 60, 9, 0], "saw_bounce": [-12, 4, 40, 4, .08], "saw_cut": [-10, 4, 45, 5, .08], "blade_hit": [-7, 4, 40, 7, .07], "swarm_lock": [-15, 3, 40, 5, .02], "boss_shot": [-5, 5, 40, 7, .07], "boss_immune": [-8, 3, 60, 6, .05],
	"ui": [-12, 3, 25, 5, .01], "ui_hover": [-22, 3, 25, 2, .03], "ui_buy": [-6, 2, 50, 7, 0], "ui_open": [-10, 1, 80, 6, 0], "card": [-7, 3, 40, 8, 0], "card_legendary": [-2, 2, 60, 10, 0], "reroll": [-8, 1, 80, 8, 0], "countdown": [-8, 1, 80, 8, 0],
}
# names that borrow a sound: [sound, pitch, dB]. Any other unknown name falls back to the longest known beginning: arc_xyz plays arc
const ALIAS := {
	"black_hole": ["singularity_alt", 1.1, 0], "coin": ["pickup_credits", 1.0, 3], "crit": ["hit_crit", 1.0, 2], "flame": ["sun_alt", 1.3, -4], "moon_hit": ["slam", 1.7, -6], "release": ["boost", 0.8, 2], "rocket": ["swarm_alt", 0.8, 0],
	"style_up": ["rank_up", 1.0, -6], "time_stop": ["focus_on", 0.8, 3], "glass_break": ["glass", 0.85, 2], "arc_sky": ["thunder", 1.1, 0], "arc_lock": ["swarm_lock", 0.9, 0], "arc_node": ["zap", 0.8, 0], "blade_finish": ["execute", 1.0, 3], "blade_mark": ["mark", 1.0, 0], "blade_tear": ["blade_alt", 0.7, 2],
	"chaos_clone": ["teleport", 1.3, 2], "chaos_fall": ["meteor", 1.5, -6], "chaos_gravity": ["gravity_flip", 1.2, 0], "chaos_jackpot": ["jackpot", 1.0, 3], "chaos_win": ["jackpot", 1.25, 0], "chaos_laser": ["boss_laser", 1.4, -5], "chaos_meteor": ["meteor", 1.1, 0], "chaos_roll": ["chaos_dice", 0.8, 0], "chaos_slam": ["slam", 0.9, 1], "chaos_sun": ["sun_alt", 0.8, 2], "chaos_zap": ["arc_alt", 1.1, 0],
	"buy": ["ui_buy", 1.0, 0], "card_pick": ["ui_buy", 0.75, 2], "corrupt_open": ["card_corrupt", 0.8, 0], "run_start": ["overdrive_start", 1.0, -2], "shop_open": ["ui_open", 1.0, 0], "ui_equip": ["weapon_swap", 1.0, 2], "ui_good": ["pickup_health", 1.0, 0], "ui_tick": ["ui_hover", 0.8, 3], "unlock": ["achievement", 1.0, 1],
	"boss_morph": ["teleport", 0.6, 6], "boss_tick": ["countdown", 1.0, 0],
	"rail_smite": ["thunder", 0.9, 2], "saw_catch": ["grapple_hit", 1.4, -2], "saw_fling": ["saw_alt", 1.2, 0], "saw_hot": ["sun", 1.3, -2], "shatter_boom": ["explode_small", 1.0, 2], "singularity_boom": ["explode_big", 0.8, 1], "swarm_boom": ["explode_small", 1.15, 0], "swarm_ride": ["boost", 1.0, 1], "sun_start": ["sun_alt", 1.1, -4],
}
const FAR := ["thunder", "boss", "explode_big", "meteor", "collapse", "enemy_die_big", "portal", "event_warn", "gravity_flip", "slam", "overdrive"]      # heard from everywhere
const UI_NAMES := ["ui_", "card_", "reroll", "countdown", "evolve", "rank_up", "achievement"]
var _snd := {}
var _sting := {}
var _warned := {}
var _pool := [[], [], []]             # positional, flat, interface
var _world_pitch := 1.0
var _wind: AudioStreamPlayer
func _load_sounds() -> void:
	for f in ResourceLoader.list_directory("res://audio/sfx"):
		if f.get_extension() != "wav": continue
		var s := load("res://audio/sfx/" + f) as AudioStream
		if s == null: continue
		var n := f.get_basename()
		if n.begins_with("st_"): _sting[n.trim_prefix("st_")] = s; continue
		n = n.left(n.rfind("_"))
		if not _snd.has(n): _snd[n] = _define(n)
		_snd[n].files.append(s)
func _near(n: String) -> String:
	if not _nearest.has(n):
		var c := n
		while c != "" and not _snd.has(c): c = c.left(maxi(c.rfind("_"), 0))
		_nearest[n] = c
		push_warning("Audio: no sound '%s'%s" % [n, ", plays " + c if c else ""])
	return _nearest[n]
var _nearest := {}
func _define(n: String) -> Snd:
	var d := Snd.new(); var best := ""
	for k: String in MIX: if n.begins_with(k) and k.length() > best.length(): best = k
	var m: Array = MIX[best]
	d.vol = m[0]; d.most = m[1]; d.gap = m[2]; d.prio = m[3]; d.spread = m[4]; d.climb = m[5] if m.size() > 5 else 0.0
	for k: String in FAR: if n.begins_with(k): d.reach = 900.0; d.size = 45.0
	if n == "boss_hurt": d.size = 25.0
	for k: String in UI_NAMES: if n.begins_with(k): d.ui = true
	return d
func _make_pools() -> void:
	for p in 3:
		var holder := Node.new(); holder.name = ["Sounds3D", "Sounds", "Interface"][p]; holder.process_mode = PROCESS_MODE_ALWAYS if p == 2 else PROCESS_MODE_PAUSABLE; add_child(holder)
		for i in [48, 28, 12][p]:
			var v := Voice.new(); v.pool = p
			if p == 0:
				var n := AudioStreamPlayer3D.new(); n.max_distance = 0.0; n.area_mask = 0; n.attenuation_filter_cutoff_hz = 7000.0; n.attenuation_filter_db = -18.0; n.panning_strength = 1.0; n.max_db = 6.0
				n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; n.bus = &"SFX"; v.node = n
			else:
				var n := AudioStreamPlayer.new(); n.bus = &"UI" if p == 2 else &"SFX"; v.node = n
			holder.add_child(v.node); _pool[p].append(v)
	_wind = AudioStreamPlayer.new(); _wind.bus = &"SFX"; _wind.volume_db = -60.0; get_node("Sounds").add_child(_wind)
## A free player, or the one that matters least. Null: this sound is not worth it
func _voice(d: Snd, p: int, rank: float, now: int) -> Voice:
	for i in range(d.live.size() - 1, -1, -1):
		var l: Voice = d.live[i]
		if l.sound != d or l.stop < now: d.live.remove_at(i)
	var pick: Voice = null
	if d.live.size() >= d.most:
		for l in d.live: if l.pool == p: pick = l; break       # the oldest one of the same name makes room, unless it only just began
		if pick != null and now - pick.start < 60 and rank <= pick.rank: return null
	if pick == null:
		var low := INF
		for v: Voice in _pool[p]:
			if v.sound == null or v.stop < now: pick = v; break
			var r := v.rank - (now - v.start) * 2.0
			if r < low: low = r; pick = v
		if pick.sound != null and pick.stop >= now and low > rank: return null
	if pick.sound: pick.sound.live.erase(pick)
	if p == 0: pick.node.unit_size = d.size
	return pick

# ------------------------------------------------ music
# track -> [bpm, root, files]. Fight tracks have 4 layers of the same length
const TRACKS := {
	"menu": [100.0, 2, ["menu"]], "sector0": [132.0, 6, []], "sector1": [174.0, 4, []], "sector2": [145.0, 9, []], "sector3": [160.0, 0, []], "sector4": [174.0, 5, []],
	"boss": [150.0, 2, []], "final": [168.0, 2, []], "shop": [92.0, 5, ["shop"]], "win": [132.0, 2, ["win"]],
}
var _streams := {}                    # track -> AudioStreamSynchronized
var _players: Array[AudioStreamPlayer] = []
var _cur: AudioStreamPlayer
var _old: AudioStreamPlayer
var _want := ""
var _swap_at := 0.0                   # beat of the change; -1 now
var _pos := 0.0                       # beats since the track began, grows without end
var _last_beat := -1
var _mix := PackedFloat32Array([1, 0, 0, 0])
var _goal := PackedFloat32Array([1, 0, 0, 0])
var _forced := 0.0
var _floor := 0.0                     # from waves and boss phases
var _calm := true                     # between fights
var _rank := 0
var _focus := false
var _tape := -1.0                     # seconds since the tape was stopped
var _rate := 1.0
var _cut := 20500.0
var _low := 10.0
var _sfx_cut := 20500.0
var _kick := 0.0                      # overdrive sweep
var _build_from := 0.0
var _build_to := -1.0
var _fade_in := 1.0
var _latency := 0.0
var _latency_t := 0.0
var _queue: Array = []
var _stingers: Array[AudioStreamPlayer] = []
var _hp := 1.0
var _fx := {}
var _sting_t := {}
var _quiet_until := 0                 # no second announcement sound right after a stinger

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; process_priority = -50
	_make_buses(); _make_pools(); _load_sounds()
	if _snd.has("wind"): _wind.stream = _snd.wind.files[0]
	for i in 2: var p := AudioStreamPlayer.new(); p.bus = &"Music"; add_child(p); _players.append(p)
	for i in 4: var p := AudioStreamPlayer.new(); p.bus = &"Stinger"; add_child(p); _stingers.append(p)
	_cur = _players[0]; _old = _players[1]
	for t in TRACKS:
		var files: Array = TRACKS[t][2]
		if files.is_empty(): files = range(4).map(func(i): return "%s_%d" % [t, i])
		for f in files: if ResourceLoader.exists(_path(f)): ResourceLoader.load_threaded_request(_path(f))
	Events.settings_changed.connect(_volumes); _volumes()
	_connect()
func _path(f: String) -> String: return "res://audio/music/%s.wav" % f
func _make_buses() -> void:
	AudioServer.bus_count = 5
	for i in 4: AudioServer.set_bus_name(i + 1, [&"Music", &"Stinger", &"SFX", &"UI"][i]); AudioServer.set_bus_send(i + 1, &"Master")
	var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -0.5; lim.release = 0.08; AudioServer.add_bus_effect(0, lim)
	var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 20500; lp.resonance = 0.6; lp.db = AudioEffectFilter.FILTER_12DB; AudioServer.add_bus_effect(1, lp); _fx.lp = lp
	var hp := AudioEffectHighPassFilter.new(); hp.cutoff_hz = 10; hp.resonance = 0.7; hp.db = AudioEffectFilter.FILTER_12DB; AudioServer.add_bus_effect(1, hp); _fx.hp = hp
	var duck := AudioEffectCompressor.new(); duck.sidechain = &"SFX"; duck.threshold = -13.0; duck.ratio = 2.6; duck.attack_us = 800.0; duck.release_ms = 130.0; AudioServer.add_bus_effect(1, duck)      # loud effects push the music down for a moment
	var slp := AudioEffectLowPassFilter.new(); slp.cutoff_hz = 20500; slp.db = AudioEffectFilter.FILTER_12DB; AudioServer.add_bus_effect(3, slp); _fx.slp = slp
	var glue := AudioEffectCompressor.new(); glue.threshold = -10.0; glue.ratio = 4.0; glue.attack_us = 2500.0; glue.release_ms = 90.0; glue.gain = 1.0; AudioServer.add_bus_effect(3, glue)      # 60 shots at once stay punchy
	var sl := AudioEffectHardLimiter.new(); sl.ceiling_db = -1.5; AudioServer.add_bus_effect(3, sl)
func _volumes() -> void:
	var v := func(k): return linear_to_db(maxf(pow(float(Save.setting(k)), 1.5), 0.00001))
	AudioServer.set_bus_volume_db(0, v.call("master")); AudioServer.set_bus_volume_db(1, v.call("music") - 2.5); AudioServer.set_bus_volume_db(2, v.call("music") - 1.0)
	AudioServer.set_bus_volume_db(3, v.call("sfx")); AudioServer.set_bus_volume_db(4, v.call("sfx"))
func _stream(t: String) -> AudioStreamSynchronized:
	if _streams.has(t): return _streams[t]
	var files: Array = TRACKS[t][2]
	if files.is_empty(): files = range(4).map(func(i): return "%s_%d" % [t, i])
	var s := AudioStreamSynchronized.new(); var n := 0
	for f in files:
		if not ResourceLoader.exists(_path(f)): continue
		var w := ResourceLoader.load_threaded_get(_path(f)) as AudioStream
		if w == null: w = load(_path(f))
		if w: s.stream_count = n + 1; s.set_sync_stream(n, w); n += 1
	_streams[t] = s if n > 0 else null
	return _streams[t]
func _swap() -> void:
	var t := _want; _swap_at = 0.0
	if t == track and _tape < 0.0 and _cur.playing: return
	var hard := _tape >= 0.0 or track == ""
	var s: AudioStreamSynchronized = null
	if not TRACKS.has(t):
		if not _warned.has(t): _warned[t] = true; push_warning("Audio: no track '%s'" % t)
	else:
		s = _stream(t); bpm = TRACKS[t][0]; key = TRACKS[t][1]
		if s: bpm = 128.0 * 60.0 / s.get_sync_stream(0).get_length()      # every track has 32 bars, this is the exact tempo
	var o := _old; _old = _cur; _cur = o
	if hard: _old.stop()
	track = t; _tape = -1.0; _rate = 1.0; _pos = 0.0; _last_beat = -1; _build_to = -1.0; _queue.clear(); _fade_in = 0.0 if hard else 1.0
	_goals(); _mix = _goal.duplicate()
	if s: _cur.stream = s; _cur.pitch_scale = 1.0; _cur.volume_db = -60.0 if hard else 0.0; _apply_mix(); _cur.play()
	else: _cur.stop()
## How loud each layer should be now: base, bass and full drums, arps and leads, mayhem
func _goals() -> void:
	var x := maxf(maxf(_forced, _floor), _rank / 5.0); var od := Style.active
	if track in ["menu", "shop", "win", ""]: _goal = PackedFloat32Array([1, 1, 1, 1]); return
	if _calm and not od: _goal = PackedFloat32Array([1.0, 0.0, 0.3 + x * 0.3, 0.0]); return
	_goal = PackedFloat32Array([1.0, clampf(0.5 + x * 3.0, 0.0, 1.0), smoothstep(0.05, 0.4, x), smoothstep(0.45, 0.8, x)])
	if od: _goal = PackedFloat32Array([1, 1, 1, 1])
	elif (beat_index / 32) % 6 == 2 and x < 0.6: _goal[2] *= 0.25       # now and then the lead rests for 8 bars, so that long fights do not repeat
func _apply_mix() -> void:
	var s: AudioStreamSynchronized = _cur.stream
	for i in s.stream_count: s.set_sync_stream_volume(i, linear_to_db(maxf(_mix[mini(i, 3)], 0.0001)))

func _process(delta: float) -> void:
	var real := minf(delta / maxf(Engine.time_scale, 0.001), 0.25)
	# the clock runs by itself and is pulled towards what the sound card really plays
	_latency_t -= real
	if _latency_t < 0.0: _latency_t = 2.0; _latency = minf(AudioServer.get_output_latency(), 0.15)
	_pos += real * bpm / 60.0 * _rate
	var length := 0.0
	if _cur.playing and _tape < 0.0 and _cur.stream:
		length = _cur.stream.get_sync_stream(0).get_length() * bpm / 60.0
		var heard := (_cur.get_playback_position() + (AudioServer.get_time_since_last_mix() - _latency) * _rate) * bpm / 60.0
		if length > 1.0:
			var err := wrapf(heard - _pos, -length * 0.5, length * 0.5)
			if absf(err) > 0.35: _pos = maxf(_pos + err, 0.0)
			else: _pos += err * minf(1.0, real * 8.0)
	var b := int(floorf(_pos))
	if b < _last_beat - 1: _last_beat = b - 1            # the sound jumped back
	while _last_beat < b:
		_last_beat += 1 if b - _last_beat < 4 else b - _last_beat
		beat_index = _last_beat; Events.beat.emit(_last_beat)
		if _last_beat % 4 == 0: Events.bar.emit(_last_beat / 4)
		_on_beat(_last_beat)
	RenderingServer.global_shader_parameter_set("beat", exp(-beat_phase() * 5.0) if _tape < 0.0 else 0.0)
	# change of track
	if _swap_at < 0.0 or (_swap_at > 0.0 and _pos >= _swap_at - 0.03): _swap()
	elif _want == "" and track != "":
		_cur.volume_db -= real * 50.0
		if _cur.volume_db < -55.0: _cur.stop(); track = ""
	if _old.playing:
		_old.volume_db -= real * 90.0
		if _old.volume_db < -55.0: _old.stop()
	if _fade_in < 1.0: _fade_in = minf(1.0, _fade_in + real * 1.6); _cur.volume_db = linear_to_db(maxf(_fade_in, 0.001))
	# layers: in fast, out slowly
	if _cur.playing and _cur.stream:
		for i in 4: _mix[i] = move_toward(_mix[i], _goal[i], real * (9.0 if _goal[i] > _mix[i] else 0.7))
		_apply_mix()
	_sound_of_state(real)
	for i in range(_queue.size() - 1, -1, -1): if _pos >= _queue[i][0] - 0.02: _fire_stinger(_queue.pop_at(i)[1])
	_wind_blows(real)
func _sound_of_state(real: float) -> void:
	var st := Game.state; var p = Game.player; var run := st == Game.State.PLAY and is_instance_valid(p)
	_hp = clampf(p.hp / maxf(p.stats.v("max_hp"), 1.0), 0.0, 1.0) if run else 1.0
	var cut := 20500.0; var sfx := 20500.0; var rate := 1.0
	if run and _hp < 0.3: cut = lerpf(1300.0, 7000.0, _hp / 0.3); sfx = lerpf(4500.0, 15000.0, _hp / 0.3)
	if run and _focus: cut = minf(cut, 1100.0); sfx = minf(sfx, 3200.0); rate = 0.72
	if st == Game.State.PAUSED: cut = 520.0
	elif st == Game.State.CHOICE and track != "shop": cut = 1500.0
	if run and Style.active and _hp >= 0.3 and not _focus: cut = 20500.0
	_world_pitch = lerpf(_world_pitch, 0.68 if _focus and run else (0.5 if _tape >= 0.0 else 1.0), 1.0 - exp(-real * 10.0))
	if _tape >= 0.0:            # death: the tape stops
		_tape += real; _rate = maxf(pow(maxf(1.0 - _tape / 1.5, 0.0), 1.6), 0.02); cut = 900.0; sfx = 1200.0
		if _tape > 1.0: _cur.volume_db -= real * 70.0
		if _tape > 1.7 and _cur.playing: _cur.stop()
	else: _rate = lerpf(_rate, rate, 1.0 - exp(-real * 9.0)); if absf(_rate - rate) < 0.002: _rate = rate
	_cur.pitch_scale = maxf(_rate, 0.02)
	_cut *= pow(cut / _cut, 1.0 - exp(-real * 9.0)); _sfx_cut *= pow(sfx / _sfx_cut, 1.0 - exp(-real * 9.0))
	# high pass: the overdrive sweep and the build-up before a drop
	_kick = maxf(0.0, _kick - real / 1.1); var low := 10.0 * pow(120.0, _kick * _kick)
	if _build_to > 0.0:
		if _pos >= _build_to or _pos < _build_from: _build_to = -1.0
		else: low = maxf(low, 20.0 * pow(45.0, pow((_pos - _build_from) / (_build_to - _build_from), 1.5)))
	_low = low
	_fx.lp.cutoff_hz = clampf(_cut, 60.0, 20500.0); _fx.hp.cutoff_hz = _low; _fx.slp.cutoff_hz = clampf(_sfx_cut, 60.0, 20500.0)
func _wind_blows(real: float) -> void:            # you hear your speed
	var s := 0.0; var p = Game.player
	if Game.state == Game.State.PLAY and is_instance_valid(p): s = clampf((p.velocity.length() - 13.0) / 38.0, 0.0, 1.0)
	if _wind.stream == null: return
	_wind.volume_db = lerpf(_wind.volume_db, lerpf(-34.0, -7.0, sqrt(s)) if s > 0.01 else -60.0, 1.0 - exp(-real * 6.0)); _wind.pitch_scale = lerpf(_wind.pitch_scale, (0.75 + s * 0.9) * _world_pitch, 1.0 - exp(-real * 6.0))
	if _wind.volume_db > -50.0 and not _wind.playing: _wind.play(randf() * 3.0)
	elif _wind.volume_db < -55.0 and _wind.playing: _wind.stop()
func _fire_stinger(n: String) -> void:
	for p in _stingers:
		if not p.playing or p == _stingers[-1]: p.stream = _sting[n]; p.pitch_scale = key_pitch(); p.volume_db = 0.0; p.play(); break
func _on_beat(b: int) -> void:
	_goals()
	if Game.state == Game.State.PLAY and _hp < 0.3 and _tape < 0.0 and is_instance_valid(Game.player) and b % (1 if _hp < 0.15 else 2) == 0: play("low_health")

# ------------------------------------------------ what the game tells us
const PENTA := [0, 3, 5, 7, 10]
func _connect() -> void:
	Events.hit_landed.connect(_hit); Events.enemy_killed.connect(_killed); Events.mite_killed.connect(func(_p, _h): _tone(-6.0))
	Events.focus_changed.connect(func(on: bool): _focus = on)
	Events.style_changed.connect(func(r: int, _v: float):
		if r > _rank and Game.playing(): play("rank_up", null, key_pitch() * (1.0 + r * 0.03)); stinger("rank_up")
		_rank = r)
	Events.overdrive_started.connect(func(): _kick = 1.0; play("overdrive_start", null, key_pitch()); stinger("overdrive"); _goals())
	Events.overdrive_ended.connect(func(): if Game.playing(): play("overdrive_end"))
	Events.run_started.connect(func(): _calm = true; _floor = 0.0; _focus = false)
	Events.room_started.connect(func(_s, _r, _k): _calm = true; _floor = 0.0; _focus = false)
	Events.wave_started.connect(func(i: int, n: int): _calm = false; _floor = 0.32 * (i - 1) / maxf(n - 1, 1.0); drop(); stinger("wave"); _quiet_until = Time.get_ticks_msec() + 700)
	Events.room_cleared.connect(func(): _calm = true; _floor = 0.0; play("room_clear"); stinger("room_clear"); _quiet_until = Time.get_ticks_msec() + 1500)
	Events.boss_started.connect(func(_b): _calm = false; _floor = 0.42; stinger("boss"); _quiet_until = Time.get_ticks_msec() + 2500)
	Events.boss_phase.connect(func(_b, ph: int): _floor = clampf(0.3 + 0.2 * ph, 0.42, 1.0); drop())
	Events.boss_killed.connect(func(_b): _calm = true; _floor = 0.0; stinger("win"); _quiet_until = Time.get_ticks_msec() + 2500)
	Events.upgrade_taken.connect(func(_i, _s): stinger("upgrade"))
	Events.announce.connect(func(_t, _s, _c): if Time.get_ticks_msec() > _quiet_until: play("ui_open", null, 0.8))
	Events.player_died.connect(func(): _tape = 0.0; _want = track; _swap_at = 0.0; stinger("death"); _focus = false)
	Events.run_ended.connect(func(_w): _focus = false; _calm = true; _floor = 0.0)
func _hit(target, hit: Hit) -> void:
	if target == Game.player or hit.source in ["enemy", "world"]: return
	var up := 1.0 + minf(Style.combo, 30) * 0.011; var v := -5.0 if hit.depth > 0 else 0.0
	if hit.crit or hit.weak: play("hit_crit", null, key_pitch(PENTA[randi() % 3]), v)
	else: play("hit", null, up, v)
func _killed(e, _h) -> void:
	var big: bool = e != null and is_instance_valid(e) and (e.is_boss or str(e.elite) != "")
	play("kill", null, (0.75 if big else 1.0) + minf(Style.combo, 30) * 0.006, 3.0 if big else 0.0); _tone(0.0)
func _tone(v: float) -> void:             # kills play a rising scale in the key of the music
	var c := maxi(Style.combo - 1, 0)
	if c > 12: c = 8 + (c - 8) % 5
	play("kill_tone", null, key_pitch(PENTA[c % 5] + 12 * (c / 5) - 12), v)
