class_name BriefingPanel
extends PanelContainer
## De opdracht op een kaartentafel, voordat de missie begint: de kaart, foto's van de
## verkenning en een getypt bevel. Het spel wacht zolang.

signal started
signal closed

const DESK: Texture2D = preload("res://assets/sprites/briefing_desk.jpg")
const PAPER: Texture2D = preload("res://assets/sprites/briefing_paper.png")
const CLIP: Texture2D = preload("res://assets/sprites/briefing_clip.png")
## Alle maten horen bij een beeld van 1920 bij 1080.
const VIEW: Vector2 = Vector2(1920, 1080)
const MAP_AREA: Rect2 = Rect2(62, 58, 1074, 606)
const PAPER_AREA: Rect2 = Rect2(1196, 36, 662, 960)
const PORTRAIT_AREA: Rect2 = Rect2(1668, 26, 158, 186)
const PHOTO_AREAS: Array[Rect2] = [Rect2(52, 726, 390, 284), Rect2(432, 754, 372, 271)]
const PHOTO_ANGLES: Array[float] = [-3.5, 4.0]
const BUTTON_AREA: Rect2 = Rect2(1290, 1004, 474, 58)
const TEXT_MARGIN: float = 58.0
## Zoveel papier blijft er onderaan vrij, en zoveel stappen mogen de letters kleiner.
const BOTTOM_MARGIN: float = 28.0
const MAX_SHRINK: int = 4
const INK: Color = Color(0.16, 0.13, 0.1)
const INK_DIM: Color = Color(0.36, 0.3, 0.23)
const INK_RED: Color = Color(0.62, 0.14, 0.09)
const PHOTO_PAPER: Color = Color(0.88, 0.85, 0.77)

var _table: Control
## Vanuit het pauzemenu: het spel is al bezig en blijft stil als de briefing sluit.
var _is_rereading: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func open(scenario: Scenario, objectives: Array[Objective], is_rereading: bool = false) -> void:
	_is_rereading = is_rereading
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var desk: TextureRect = TextureRect.new()
	desk.texture = DESK
	desk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	desk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(desk)
	_table = Control.new()
	add_child(_table)
	var map: Texture2D = scenario.get_briefing_map()
	if map != null:
		_lay_down(map, MAP_AREA, -1.2)
	var photos: Array[Texture2D] = scenario.get_briefing_photos()
	for i: int in range(photos.size()):
		_lay_down(photos[i], PHOTO_AREAS[i], PHOTO_ANGLES[i])
	_lay_down(PAPER, PAPER_AREA, 0.0)
	_write_orders(scenario, objectives)
	_add_portrait()
	_add_button()
	if not resized.is_connected(_fit):
		resized.connect(_fit)
	_fit()
	get_tree().paused = true
	show()


func _unhandled_input(event: InputEvent) -> void:
	if visible and _is_rereading and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_start()


## Legt een kaart, foto of vel op tafel, met een zachte schaduw eronder.
func _lay_down(picture: Texture2D, area: Rect2, angle: float) -> TextureRect:
	var shadow: Panel = Panel.new()
	var soft: StyleBoxFlat = StyleBoxFlat.new()
	soft.bg_color = Color(0.0, 0.0, 0.0, 0.4)
	soft.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	soft.shadow_size = 12
	shadow.add_theme_stylebox_override("panel", soft)
	_place(shadow, Rect2(area.position + Vector2(7.0, 9.0), area.size).grow(-5.0), angle)
	var view: TextureRect = TextureRect.new()
	view.texture = picture
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_place(view, area, angle)
	return view


func _place(control: Control, area: Rect2, angle: float) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.position = area.position
	control.size = area.size
	control.pivot_offset = area.size * 0.5
	control.rotation_degrees = angle
	_table.add_child(control)


func _write_orders(scenario: Scenario, objectives: Array[Objective]) -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 13)
	_place(column, PAPER_AREA.grow(-TEXT_MARGIN), 0.0)
	var width: float = PAPER_AREA.size.x - 2.0 * TEXT_MARGIN
	# Naast de foto van de kapitein is er minder ruimte.
	var beside: float = PORTRAIT_AREA.position.x - PAPER_AREA.position.x - TEXT_MARGIN - 18.0
	_write(column, "OPERATIEBEVEL", 20, INK_DIM, beside)
	var title: Label = _write(column, scenario.get_title(), 40, INK, beside)
	title.add_theme_font_override("font", UiStyle.TITLE_FONT)
	title.add_theme_constant_override("line_spacing", -4)
	if not scenario.get_date_line().is_empty():
		_write(column, scenario.get_date_line(), 23, INK_DIM, beside)
	column.add_child(_create_line(width))
	_write(column, scenario.get_briefing(), 25, INK, width)
	_write_new_products(column, scenario, width)
	column.add_child(_create_line(width))
	var heading: Label = _write(column, "DOELEN", 25, INK_RED, width)
	heading.add_theme_font_override("font", UiStyle.TITLE_FONT)
	for i: int in range(objectives.size()):
		_write(column, "%d.  %s" % [i + 1, objectives[i].text], 25, INK, width)
	_shrink_to_fit(column)


## Een lange opdracht krijgt iets kleinere letters, zodat alles op het papier blijft.
func _shrink_to_fit(column: VBoxContainer) -> void:
	var room: float = PAPER_AREA.size.y - TEXT_MARGIN - BOTTOM_MARGIN
	for i: int in range(MAX_SHRINK):
		if _measure(column) <= room:
			return
		for child: Node in column.get_children():
			var size_now: int = child.get_theme_font_size("font_size") if child is Label else 0
			if size_now > 20 and size_now <= 25:
				child.add_theme_font_size_override("font_size", size_now - 1)


func _measure(column: VBoxContainer) -> float:
	var height: float = column.get_theme_constant("separation") * (column.get_child_count() - 1.0)
	for child: Control in column.get_children():
		if child is Label:
			var label: Label = child
			var font_size: int = label.get_theme_font_size("font_size")
			var font: Font = label.get_theme_font("font")
			var text_size: Vector2 = font.get_multiline_string_size(
				label.text, HORIZONTAL_ALIGNMENT_LEFT, label.custom_minimum_size.x, font_size
			)
			var lines: int = roundi(text_size.y / font.get_height(font_size))
			height += text_size.y + (lines - 1.0) * label.get_theme_constant("line_spacing")
		else:
			height += child.custom_minimum_size.y
	return height


## In de campagne: wat de speler hier voor het eerst kan maken.
func _write_new_products(column: VBoxContainer, scenario: Scenario, width: float) -> void:
	var names: PackedStringArray = PackedStringArray()
	for product: ProductType in Campaign.get_new_products(scenario.get_key()):
		names.append(product.display_name)
	if not names.is_empty():
		_write(column, "Nieuw in deze missie: %s." % ", ".join(names), 23, INK_RED, width)


func _write(column: VBoxContainer, text: String, font_size: int, color: Color, width: float) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	column.add_child(label)
	return label


func _create_line(width: float) -> ColorRect:
	var line: ColorRect = ColorRect.new()
	line.color = Color(INK_DIM, 0.55)
	line.custom_minimum_size = Vector2(width, 2.0)
	return line


## Pasfoto van kapitein Walker, met een paperclip aan het bevel.
func _add_portrait() -> void:
	var frame: Panel = Panel.new()
	var paper: StyleBoxFlat = StyleBoxFlat.new()
	paper.bg_color = PHOTO_PAPER
	paper.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	paper.shadow_size = 7
	paper.shadow_offset = Vector2(3.0, 4.0)
	frame.add_theme_stylebox_override("panel", paper)
	_place(frame, PORTRAIT_AREA, 3.0)
	var portrait: TextureRect = TextureRect.new()
	portrait.texture = RadioMessage.PORTRAITS[RadioMessage.Speaker.CAPTAIN]
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.position = Vector2(9.0, 9.0)
	portrait.size = Vector2.ONE * (PORTRAIT_AREA.size.x - 18.0)
	frame.add_child(portrait)
	var caption: Label = Label.new()
	caption.text = "Kpt. Walker"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.position = Vector2(0.0, PORTRAIT_AREA.size.y - 36.0)
	caption.size.x = PORTRAIT_AREA.size.x
	caption.add_theme_font_size_override("font_size", 19)
	caption.add_theme_color_override("font_color", INK)
	frame.add_child(caption)
	var clip: TextureRect = TextureRect.new()
	clip.texture = CLIP
	clip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_place(clip, Rect2(PORTRAIT_AREA.position + Vector2(18.0, -16.0), Vector2(26.0, 65.0)), 6.0)


func _add_button() -> void:
	var button: Button = Button.new()
	button.text = "Terug" if _is_rereading else "Begin de missie"
	UiStyle.apply_to_button(button, 26)
	button.position = BUTTON_AREA.position
	button.size = BUTTON_AREA.size
	button.pressed.connect(UiSound.play.bind(UiSound.CLICK))
	button.pressed.connect(_start)
	_table.add_child(button)


## Houdt alles op tafel in verhouding, ook op een breder of hoger scherm.
func _fit() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	# De tafel zit in een container; zet hem na diens indeling op zijn plek.
	(func() -> void:
		var ratio: float = minf(size.x / VIEW.x, size.y / VIEW.y)
		_table.scale = Vector2.ONE * ratio
		_table.position = (size - VIEW * ratio) * 0.5
	).call_deferred()


func _start() -> void:
	hide()
	if _is_rereading:
		closed.emit()
		return
	get_tree().paused = false
	started.emit()
