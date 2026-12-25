class_name StatusPanel
extends PanelContainer
## Teller van de missie, naast het bouwmenu bovenin beeld.

## Afstand tot de rechterrand: de breedte van het bouwmenu met wat ruimte.
const RIGHT: float = BuildPanel.WIDTH + 16.0
const TOP: float = 20.0
const WIDTH: float = 220.0

var _title: Label
var _text: Label


func _ready() -> void:
	add_theme_stylebox_override("panel", UiStyle.create_panel(12.0))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = WIDTH
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -RIGHT - WIDTH
	offset_right = -RIGHT
	offset_top = TOP
	# Een langere tekst groeit van het bouwmenu af.
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_title = UiStyle.create_title("", 22)
	column.add_child(_title)
	_text = UiStyle.create_label("", 21)
	column.add_child(_text)
	hide()


func show_status(status: MissionStatus) -> void:
	visible = status != null
	if status == null:
		return
	_title.text = status.title
	_text.text = status.text
	_title.add_theme_color_override(
		"font_color", UiStyle.BAD if status.is_warning else UiStyle.GOLD
	)
