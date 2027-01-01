class_name Controls
## Input actions, with keyboard, mouse and gamepad. Save.settings.binds overrides the keyboard/mouse part: {action: "key:69" or "mouse:1"}
const ACTIONS := {
	"forward": ["key:87", "axis:1:-1"], "back": ["key:83", "axis:1:1"], "left": ["key:65", "axis:0:-1"], "right": ["key:68", "axis:0:1"],
	"jump": ["key:32", "pad:0"], "dash": ["key:4194325", "pad:1"], "slide": ["key:4194326", "pad:8"], "fire": ["mouse:1", "axis:5:1"], "alt": ["mouse:2", "axis:4:1"],
	"grapple": ["key:69", "pad:9"], "melee": ["key:70", "pad:10"], "focus": ["key:81", "pad:7"], "overdrive": ["key:82", "pad:3"], "interact": ["key:71", "pad:2"],
	"next_weapon": ["mouse:5", "pad:14"], "prev_weapon": ["mouse:4", "pad:13"], "weapon1": ["key:49"], "weapon2": ["key:50"], "weapon3": ["key:51"], "weapon4": ["key:52"],
	"pause": ["key:4194305", "pad:6"], "stats": ["key:4194306", "pad:4"],
	"look_left": ["axis:2:-1"], "look_right": ["axis:2:1"], "look_up": ["axis:3:-1"], "look_down": ["axis:3:1"],
}
const NAMES := {"forward": "Forward", "back": "Back", "left": "Left", "right": "Right", "jump": "Jump", "dash": "Dash", "slide": "Slide / slam", "fire": "Fire", "alt": "Alternate fire", "grapple": "Grapple",
	"melee": "Punch / parry", "focus": "Slow time", "overdrive": "Overdrive", "interact": "Use", "next_weapon": "Next weapon", "prev_weapon": "Previous weapon", "weapon1": "Weapon 1", "weapon2": "Weapon 2", "weapon3": "Weapon 3", "weapon4": "Weapon 4", "stats": "Run details"}
static func event(code: String) -> InputEvent:
	var p := code.split(":")
	match p[0]:
		"key":
			var e := InputEventKey.new(); e.physical_keycode = int(p[1]) as Key; return e
		"mouse":
			var e := InputEventMouseButton.new(); e.button_index = int(p[1]) as MouseButton; return e
		"pad":
			var e := InputEventJoypadButton.new(); e.button_index = int(p[1]) as JoyButton; return e
		"axis":
			var e := InputEventJoypadMotion.new(); e.axis = int(p[1]) as JoyAxis; e.axis_value = float(p[2]); return e
	return null
static func setup() -> void:
	var binds: Dictionary = Save.setting("binds")
	for a in ACTIONS:
		if InputMap.has_action(a): InputMap.erase_action(a)
		InputMap.add_action(a, 0.2)
		for c: String in ACTIONS[a]:
			if binds.has(a) and (c.begins_with("key") or c.begins_with("mouse")): continue
			var e := event(c); e.device = -1; InputMap.action_add_event(a, e)
		if binds.has(a):
			var e := event(binds[a]); e.device = -1; InputMap.action_add_event(a, e)
const PAD := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "VIEW", 6: "MENU", 7: "L3", 8: "R3", 9: "LB", 10: "RB", 11: "D-UP", 12: "D-DOWN", 13: "D-LEFT", 14: "D-RIGHT"}
static func label(action: String) -> String:      ## "SHIFT", "LMB" ... for hints; gamepad names while a pad is in use
	if is_instance_valid(Game.player) and Game.player.using_pad:
		for c: String in ACTIONS[action]:
			if c.begins_with("pad:"): return PAD.get(int(c.get_slice(":", 1)), "PAD")
			if c.begins_with("axis:"): return {"5": "RT", "4": "LT"}.get(c.get_slice(":", 1), "STICK")
	var code: String = Save.setting("binds").get(action, ACTIONS[action][0])
	var p := code.split(":")
	if p[0] == "mouse": return {1: "LMB", 2: "RMB", 3: "MMB", 4: "WHEEL UP", 5: "WHEEL DOWN"}.get(int(p[1]), "MOUSE " + p[1])
	return OS.get_keycode_string(int(p[1]) as Key).to_upper() if p[0] == "key" else code
