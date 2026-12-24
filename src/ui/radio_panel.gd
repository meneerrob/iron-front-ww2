class_name RadioPanel
extends PanelContainer
## Radiobericht met portret, bovenin beeld. Berichten wachten op elkaar.

const WIDTH: float = 760.0
const PORTRAIT_SIZE: float = 112.0
const TOP: float = 20.0
const FADE_SECONDS: float = 0.25

var _queue: Array[RadioMessage] = []
var _time_left: float = 0.0
var _portrait: TextureRect
var _name: Label
var _text: Label


func _ready() -> void:
	add_theme_stylebox_override("panel", UiStyle.create_panel(12.0))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = WIDTH
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 18)
	add_child(row)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2.ONE * PORTRAIT_SIZE
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_portrait)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(column)
	_name = UiStyle.create_title("", 20)
	column.add_child(_name)
	_text = UiStyle.create_label("", 23)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = WIDTH - PORTRAIT_SIZE - 42.0
	column.add_child(_text)
	hide()


func _process(delta: float) -> void:
	if _time_left <= 0.0 and not _queue.is_empty():
		_show_next()
	_time_left -= delta
	visible = _time_left > 0.0
	modulate.a = clampf(_time_left / FADE_SECONDS, 0.0, 1.0)


func say(message: RadioMessage) -> void:
	_queue.append(message)


func _show_next() -> void:
	var message: RadioMessage = _queue.pop_front()
	_portrait.texture = RadioMessage.PORTRAITS[message.speaker]
	_name.text = RadioMessage.NAMES[message.speaker].to_upper()
	_text.text = message.text
	_time_left = message.get_duration()
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, roundi(TOP))
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	UiSound.play(UiSound.RADIO)
