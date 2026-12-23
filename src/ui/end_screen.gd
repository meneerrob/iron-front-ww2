class_name EndScreen
extends PanelContainer
## Uitslag van het gevecht, met de keuze om opnieuw te spelen.

signal restart_requested

const WIN_COLOR: Color = Color(0.98, 0.85, 0.42)
const LOSE_COLOR: Color = Color(1.0, 0.45, 0.35)


func _ready() -> void:
	hide()


func show_result(has_won: bool, seconds: float) -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	add_child(column)
	_add_label(column, "OVERWINNING" if has_won else "VERSLAGEN", 72).modulate = (
		WIN_COLOR if has_won else LOSE_COLOR
	)
	var story: String = "De vijandelijke basis is vernietigd." if has_won else "Je basis is verloren."
	_add_label(column, "%s\nSpeeltijd %s" % [story, format_time(seconds)], 28)
	_add_button(column, "Opnieuw spelen", restart_requested.emit)
	_add_button(column, "Verder kijken", hide)
	_apply_style()
	show()


static func format_time(seconds: float) -> String:
	var total: int = floori(seconds)
	return "%d:%02d" % [total / 60, total % 60]


func _add_label(parent: Node, message: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = message
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


func _add_button(parent: Node, message: String, action: Callable) -> void:
	var button: Button = Button.new()
	button.text = message
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(action)
	parent.add_child(button)


func _apply_style() -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = BuildPanel.BACKGROUND
	style.border_color = BuildPanel.BORDER
	style.set_border_width_all(3)
	style.set_content_margin_all(48.0)
	add_theme_stylebox_override("panel", style)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
