class_name TutorialPanel
extends PanelContainer
## Toont de huidige stap van de uitleg, onder in beeld.

const WIDTH: float = 640.0
const BOTTOM: float = 24.0

var _guide: TutorialGuide
var _title: Label
var _text: Label


func _ready() -> void:
	hide()


func setup(guide: TutorialGuide) -> void:
	_guide = guide
	add_theme_stylebox_override("panel", UiStyle.create_panel(18.0))
	custom_minimum_size.x = WIDTH
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	column.add_child(top)
	_title = UiStyle.create_title("", 22)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	var button: Button = Button.new()
	button.text = "Uitleg overslaan"
	UiStyle.apply_to_button(button, 17)
	button.pressed.connect(guide.skip)
	top.add_child(button)
	_text = UiStyle.create_label("", 24)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = WIDTH - 36.0
	column.add_child(_text)
	guide.step_changed.connect(_on_step_changed)
	refresh()


func refresh() -> void:
	var step: TutorialStep = _guide.get_step()
	visible = step != null
	if step == null:
		return
	_title.text = "UITLEG  %d / %d" % [_guide.index + 1, _guide.get_step_count()]
	_text.text = step.text
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN


func _on_step_changed() -> void:
	UiSound.play(UiSound.ORDER)
	refresh()
