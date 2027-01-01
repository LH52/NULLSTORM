extends Node
## Listening test: --scene=res://audio/test_audio.gd --quit=.. plays tracks and sounds and records the master bus to user://test.wav, with loudness per bus
var t := 0.0
var step := 0
var rec := AudioEffectRecord.new()
var beats := 0
var worst := 0.0
var _last := 0.0
var steps: Array
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	AudioServer.add_bus_effect(0, rec); rec.set_recording_active(true)
	var tr: String = Dev.opt("track", "sector0")
	Events.beat.connect(func(_i):
		beats += 1; var n := Time.get_ticks_usec() / 1e6
		if Audio.beat_index > 4: worst = maxf(worst, absf(n - _last - Audio.beat_time()))
		_last = n)
	steps = [[0.0, func(): Audio.music(tr); Audio._calm = false; Audio._floor = 0.0; say("rank 0")], [6.0, func(): Audio._floor = 0.4; say("rank 2")], [12.0, func(): Audio._floor = 1.0; say("full")],
		[18.0, func(): Audio.stinger("boss"); say("60 shots")], [24.0, func(): Audio.music("" if Dev.opt("then") == null else Dev.opt("then")); say("other track")]]
	get_tree().create_timer(float(Dev.opt("quit", "30")) - 0.5).timeout.connect(end)
func say(s: String) -> void: print("%.1f s %s | bpm %.2f pos %.2f beats %d worst beat error %.0f ms | music %.1f sfx %.1f master %.1f" % [t, s, Audio.bpm, Audio._pos, beats, worst * 1000, pk("Music"), pk("SFX"), pk("Master")])
func pk(b: String) -> float: return AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index(b), 0)
func _process(d: float) -> void:
	t += d
	while step < steps.size() and t >= steps[step][0]: steps[step][1].call(); step += 1
	if step == 4 and randf() < 0.7:
		for n in ["pulse", "hit", "enemy_die", "kill", "explode_small", "mite_die"]: if randf() < 0.3: Audio.play(n, null if randf() < 0.6 else Vector3(randf_range(-20, 20), 0, -10))
func end() -> void:
	say("end"); rec.set_recording_active(false); rec.get_recording().save_to_wav(Dev.opt("rec", "user://test.wav"))
