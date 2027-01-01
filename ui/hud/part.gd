class_name UiHudPart extends Control
## One group of things on the HUD. Draws itself over the whole screen in _draw.
var hud: UiHud
var t := 0.0
var bent := true                      ## follows the visor
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; setup()
func setup() -> void: pass            ## connect signals
func reset() -> void: pass            ## a new run
func tick(_rt: float) -> void: pass
func p() -> Player: return Game.player if is_instance_valid(Game.player) else null
