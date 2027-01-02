extends Node
## Settings and permanent progress, in user://nullstorm.json
const PATH := "user://nullstorm.json"
const DEFAULTS := {
	"settings": {"sens": 1.0, "pad_sens": 1.0, "invert_y": false, "fov": 95.0, "pace": 0, "master": 0.8, "music": 0.7, "sfx": 0.9, "quality": 2, "render_scale": 1.0,
		"fullscreen": true, "vsync": true, "max_fps": 0, "shake": 1.0, "flash": 1.0, "motion_blur": true, "speed_lines": true, "damage_numbers": true, "crosshair": 0, "binds": {}},
	"meta": {"stardust": 0, "unlocks": {}, "best": {}, "runs": 0, "wins": 0, "kills": 0, "time": 0.0, "collapse": 0, "seen": {}, "achievements": {}, "tutorial": false},
}
var data := {}

func _init() -> void:
	data = DEFAULTS.duplicate(true)
	if FileAccess.file_exists(PATH) and not "--fresh" in OS.get_cmdline_user_args():
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			if d.get("settings") is Dictionary and not d.settings.has("pace") and d.settings.get("fov") == 105.0: d.settings.erase("fov")      # the old normal view made everything look faster
			for s in data:
				if d.get(s) is Dictionary: data[s].merge(d[s], true)
func setting(k: String): return data.settings[k]
func set_setting(k: String, v) -> void:
	data.settings[k] = v; Events.settings_changed.emit()
var meta: Dictionary:
	get: return data.meta
func store() -> void:
	if "--fresh" in OS.get_cmdline_user_args(): return
	var tmp := PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(data)); f.close()
	DirAccess.rename_absolute(tmp, PATH)
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST: store()
