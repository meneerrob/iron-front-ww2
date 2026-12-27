class_name AlertFeed
extends VBoxContainer
## Korte meldingen bovenin beeld, die vanzelf vervagen. Gevaar staat groot bovenaan; goed
## nieuws klein eronder. Ze zitten elkaar niet in de weg.

## Onder het radiobericht.
const TOP: int = 176
const VISIBLE_SECONDS: float = 4.0
const MAX_DANGERS: int = 3
const DANGER_COLOR: Color = Color(1.0, 0.55, 0.4)
const DANGER_SIZE: int = 40
const NEWS_SIZE: int = 26

var _dangers: VBoxContainer
var _news: VBoxContainer
var _time_left: Dictionary[Label, float] = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dangers = _add_group()
	_news = _add_group()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH


func _process(delta: float) -> void:
	for label: Label in _time_left.keys():
		_time_left[label] -= delta
		label.modulate.a = clampf(_time_left[label], 0.0, 1.0)
		if _time_left[label] <= 0.0:
			_remove(label)


func warn(message: String) -> void:
	_show(_dangers, message, DANGER_SIZE, DANGER_COLOR)
	while _dangers.get_child_count() > MAX_DANGERS:
		_remove(_dangers.get_child(0) as Label)


func announce(message: String) -> void:
	_show(_news, message, NEWS_SIZE, UiStyle.GOLD)


## Wat er nu staat, van boven naar beneden.
func get_messages() -> PackedStringArray:
	var messages: PackedStringArray = PackedStringArray()
	for group: VBoxContainer in [_dangers, _news]:
		for label: Label in group.get_children():
			messages.append(label.text)
	return messages


## Een melding die er al staat, blijft alleen langer staan.
func _show(group: VBoxContainer, message: String, font_size: int, color: Color) -> void:
	for label: Label in group.get_children():
		if label.text == message:
			_time_left[label] = VISIBLE_SECONDS
			return
	var label: Label = Label.new()
	label.text = message
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 10)
	group.add_child(label)
	_time_left[label] = VISIBLE_SECONDS


func _remove(label: Label) -> void:
	_time_left.erase(label)
	label.get_parent().remove_child(label)
	label.queue_free()


func _add_group() -> VBoxContainer:
	var group: VBoxContainer = VBoxContainer.new()
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(group)
	return group
