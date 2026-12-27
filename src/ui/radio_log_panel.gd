class_name RadioLogPanel
extends SubPanel
## Alle radioberichten van dit gevecht, het nieuwste bovenaan.

const PANEL_WIDTH: float = 900.0
const LIST_HEIGHT: float = 560.0
const PORTRAIT_SIZE: float = 72.0

var _messages: Array[RadioMessage]


func _init(messages: Array[RadioMessage]) -> void:
	super()
	_messages = messages
	custom_minimum_size.x = PANEL_WIDTH


func _ready() -> void:
	add_title("RADIOBERICHTEN")
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size.y = LIST_HEIGHT
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.add_theme_constant_override("separation", 16)
	scroll.add_child(list)
	for i: int in range(_messages.size() - 1, -1, -1):
		list.add_child(_create_row(_messages[i]))
	add_button("Terug", close)
	place_in_center()


func _create_row(message: RadioMessage) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var portrait: TextureRect = TextureRect.new()
	portrait.texture = RadioMessage.PORTRAITS[message.speaker]
	portrait.custom_minimum_size = Vector2.ONE * PORTRAIT_SIZE
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(portrait)
	var words: VBoxContainer = VBoxContainer.new()
	row.add_child(words)
	var heading: String = "%s  ·  %s" % [
		RadioMessage.NAMES[message.speaker], EndScreen.format_time(message.seconds),
	]
	words.add_child(UiStyle.create_label(heading, 20, UiStyle.GOLD))
	var text: Label = UiStyle.create_label(message.text, 23)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = PANEL_WIDTH - 2.0 * MARGIN - PORTRAIT_SIZE - 40.0
	words.add_child(text)
	return row
