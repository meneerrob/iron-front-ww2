class_name AirSupportPanel
extends PanelContainer
## Knop voor de luchtaanval, links van de minimap. Loopt vol tijdens het wachten.

signal strike_requested

const WIDTH: float = 214.0
const HEIGHT: float = 76.0
const MARGIN: float = 14.0

var _button: Button
var _bar: ProgressBar
var _was_ready: bool = true


func _ready() -> void:
	add_theme_stylebox_override("panel", UiStyle.create_panel(10.0))
	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH - 20.0
	add_child(column)
	_button = Button.new()
	_button.tooltip_text = "Klik daarna op de kaart: een vliegtuig bombardeert die plek"
	UiStyle.apply_to_button(_button, 21)
	_button.pressed.connect(strike_requested.emit)
	column.add_child(_button)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.custom_minimum_size.y = 8.0
	_bar.add_theme_stylebox_override("background", _create_bar(UiStyle.PANEL_DARK))
	_bar.add_theme_stylebox_override("fill", _create_bar(UiStyle.GOLD))
	column.add_child(_bar)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_right = -BuildPanel.WIDTH - MARGIN
	offset_left = offset_right - WIDTH
	offset_bottom = -MARGIN
	offset_top = offset_bottom - HEIGHT
	hide()


## Geeft true op het moment dat een aanval weer kan.
func refresh(air: AirSupport, state: TeamState, team: Entity.Team) -> bool:
	visible = air.is_available(team)
	var is_ready: bool = air.is_ready(team)
	_button.disabled = not is_ready
	_button.text = "Luchtaanval (F)" if is_ready else "Nog %d s" % ceili(state.air_wait)
	_bar.value = 1.0 - state.air_wait / AirSupport.COOLDOWN
	var has_become_ready: bool = visible and is_ready and not _was_ready
	_was_ready = is_ready
	return has_become_ready


func _create_bar(color: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	return style
