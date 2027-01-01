extends Node
## STUB. The audio agent replaces the inside. Unknown names must never crash (push_warning once).
func play(_name: String, _pos = null, _pitch := 1.0, _volume := 0.0) -> void: pass       ## pos null: not positional. volume in dB
func music(_track: String) -> void: pass             ## "menu" "sector0".."sector4" "boss" "final" "shop" "win" "". Crossfades
func set_intensity(_x: float) -> void: pass          ## 0..1 mixes layers in. Style also drives it
func stinger(_name: String) -> void: pass            ## short musical hit, on the beat
func beat_phase() -> float: return fmod(Time.get_ticks_msec() / 500.0, 1.0)       ## 0..1 within the current beat
var bpm := 128.0
