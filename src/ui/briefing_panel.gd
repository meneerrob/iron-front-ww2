class_name BriefingPanel
extends MenuPanel
## Toont de opdracht voordat de missie begint. Het spel wacht zolang. Missies van
## de campagne hebben er een kaartje bij.

signal started

const PLAIN_WIDTH: float = 860.0
const MAP_SIZE: Vector2 = Vector2(620, 350)
const GAP: float = 36.0


func open(scenario: Scenario, objectives: Array[Objective]) -> void:
	var picture: Texture2D = scenario.get_briefing_map()
	custom_minimum_size.x = PLAIN_WIDTH
	if picture != null:
		custom_minimum_size.x += MAP_SIZE.x + GAP
	add_title(scenario.get_title(), UiStyle.GOLD, 50)
	if not scenario.get_date_line().is_empty():
		var date: Label = add_text(scenario.get_date_line(), 24)
		date.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		date.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	var texts: VBoxContainer = column
	if picture != null:
		texts = _add_picture(picture)
	_add_line(texts, scenario.get_briefing())
	texts.add_child(UiStyle.create_title("DOELEN", 26, UiStyle.TEXT))
	for objective: Objective in objectives:
		_add_line(texts, "–  " + objective.text)
	add_button("Begin de missie", _start)
	place_in_center()
	get_tree().paused = true
	show()


## Zet het kaartje links en geeft de kolom rechts ervan terug.
func _add_picture(picture: Texture2D) -> VBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(GAP))
	column.add_child(row)
	var view: TextureRect = TextureRect.new()
	view.texture = picture
	view.custom_minimum_size = MAP_SIZE
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(view)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.add_theme_constant_override("separation", 14)
	row.add_child(texts)
	return texts


func _add_line(parent: VBoxContainer, text: String) -> void:
	var label: Label = UiStyle.create_label(text, 25)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = PLAIN_WIDTH - 2.0 * MARGIN
	parent.add_child(label)


func _start() -> void:
	hide()
	get_tree().paused = false
	started.emit()
