class_name DifficultyPanel
extends SubPanel
## Kiest hoe sterk de computer is en start daarna het spel.

const PANEL_WIDTH: float = 760.0

var _script: GDScript


func _init(scenario_script: GDScript) -> void:
	super()
	_script = scenario_script
	custom_minimum_size.x = PANEL_WIDTH


func _ready() -> void:
	var scenario: Scenario = _script.new()
	var extra_count: int = scenario.count_extra_objectives()
	add_title(scenario.get_title(), UiStyle.GOLD, 40)
	add_text("Hoe sterk is de vijand?", 24).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for level: Difficulty.Level in Difficulty.NAMES:
		var button: Button = add_button(Difficulty.NAMES[level], _start.bind(level))
		var text: Label = add_text(Difficulty.DESCRIPTIONS[level], 20)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
		var record: Dictionary = MissionRecords.get_record(scenario.get_key(), level)
		if not record.is_empty():
			UiStyle.set_icon(button, MedalRow.MEDAL, 30)
			button.add_theme_color_override("icon_normal_color", MedalRow.COLORS[level])
			text.text += "\n" + _describe(record, extra_count)
	add_button("Terug", close)
	place_in_center()


static func _describe(record: Dictionary, extra_count: int) -> String:
	var text: String = "Beste tijd: %s" % EndScreen.format_time(record["seconds"])
	if extra_count > 0:
		text += "  ·  " + MedalRow.describe_extras(record["extras"], extra_count)
	return text


func _start(level: Difficulty.Level) -> void:
	GameSession.start(get_tree(), _script, level)
