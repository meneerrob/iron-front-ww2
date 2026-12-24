class_name AlertLabel
extends Label
## Korte waarschuwing bovenin beeld, die vanzelf vervaagt.

## Onder het radiobericht.
const TOP: int = 176
const VISIBLE_SECONDS: float = 4.0
## Niet vaker melden dan dit, anders knippert het tijdens een gevecht.
const REPEAT_SECONDS: float = 20.0
const COLOR: Color = Color(1.0, 0.55, 0.4)

var _time_left: float = 0.0
var _since_last: float = REPEAT_SECONDS


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_theme_font_size_override("font_size", 40)
	add_theme_color_override("font_color", COLOR)
	add_theme_color_override("font_outline_color", Color.BLACK)
	add_theme_constant_override("outline_size", 10)
	hide()


func _process(delta: float) -> void:
	_since_last += delta
	_time_left -= delta
	visible = _time_left > 0.0
	modulate.a = clampf(_time_left, 0.0, 1.0)


## Geeft false als er net al een waarschuwing was.
func alert(message: String) -> bool:
	if _since_last < REPEAT_SECONDS:
		return false
	_since_last = 0.0
	_time_left = VISIBLE_SECONDS
	text = message
	return true
