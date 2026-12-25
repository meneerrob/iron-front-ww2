class_name MenuPanel
extends PanelContainer
## Basis voor vensters midden in beeld. Werkt ook als het spel gepauzeerd is.

const WIDTH: float = 560.0
const MARGIN: float = 44.0

var column: VBoxContainer


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_stylebox_override("panel", UiStyle.create_panel(MARGIN))
	custom_minimum_size.x = WIDTH
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)


func place_in_center() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH


func clear() -> void:
	for child: Node in column.get_children():
		column.remove_child(child)
		child.queue_free()


func add_title(text: String, color: Color = UiStyle.GOLD, font_size: int = 46) -> void:
	var title: Label = UiStyle.create_title(text, font_size, color)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	column.add_child(UiStyle.create_divider())


func add_text(text: String, font_size: int = 24) -> Label:
	var label: Label = UiStyle.create_label(text, font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Zonder vaste breedte rekent Godot de hoogte uit met één letter per regel.
	label.custom_minimum_size.x = custom_minimum_size.x - 2.0 * MARGIN
	column.add_child(label)
	return label


func add_button(text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	UiStyle.apply_to_button(button, 26)
	button.pressed.connect(UiSound.play.bind(UiSound.CLICK))
	button.pressed.connect(action)
	column.add_child(button)
	return button
