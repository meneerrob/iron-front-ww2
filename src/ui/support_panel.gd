class_name SupportPanel
extends PanelContainer
## Knop voor steun van buiten de kaart, links van de minimap: vliegtuigen of
## houwitsers. Loopt vol tijdens het wachten.

signal support_requested

const WIDTH: float = 214.0
const HEIGHT: float = 76.0
const NOTE_HEIGHT: float = 22.0
const MARGIN: float = 14.0

@export var title: String = ""
@export var icon: Texture2D
@export var hint: String = ""
## Plek van onderen, zodat twee knoppen boven elkaar passen.
@export var row: int = 0

var _button: Button
var _bar: ProgressBar
var _note: Label
var _was_ready: bool = true


func _ready() -> void:
	add_theme_stylebox_override("panel", UiStyle.create_panel(10.0))
	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH - 20.0
	add_child(column)
	_button = Button.new()
	_button.tooltip_text = hint
	UiStyle.apply_to_button(_button, 20)
	UiStyle.set_icon(_button, icon, 24)
	_button.pressed.connect(support_requested.emit)
	column.add_child(_button)
	_bar = UiStyle.create_bar(UiStyle.GOLD, 8.0)
	_bar.max_value = 1.0
	column.add_child(_bar)
	_note = Label.new()
	_note.add_theme_font_size_override("font_size", 15)
	_note.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.hide()
	column.add_child(_note)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_right = -BuildPanel.WIDTH - MARGIN
	offset_left = offset_right - WIDTH
	move_to_row(row)
	hide()


func move_to_row(index: int) -> void:
	row = index
	offset_bottom = -MARGIN - row * (HEIGHT + MARGIN)
	offset_top = offset_bottom - HEIGHT - (NOTE_HEIGHT if _note.visible else 0.0)


## Een korte uitleg onder de balk, die de knop iets hoger maakt. Leeg is geen uitleg.
func set_note(text: String) -> void:
	_note.text = text
	_note.visible = not text.is_empty()


## Voor een gevecht waarin iets anders de steun geeft.
func rename(new_title: String, new_hint: String) -> void:
	title = new_title
	hint = new_hint
	_button.tooltip_text = hint


## Geeft true op het moment dat de steun weer klaarstaat. Wait is de resterende
## wachttijd in seconden, cooldown de hele.
func refresh(is_available: bool, wait: float, cooldown: float) -> bool:
	visible = is_available
	var is_ready: bool = is_available and wait <= 0.0
	_button.disabled = not is_ready
	_button.text = title if is_ready else "Nog %d s" % ceili(wait)
	_bar.value = 1.0 - wait / cooldown
	var has_become_ready: bool = is_ready and not _was_ready
	_was_ready = is_ready
	return has_become_ready
