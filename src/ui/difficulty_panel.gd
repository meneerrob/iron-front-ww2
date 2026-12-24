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
	add_title((_script.new() as Scenario).get_title())
	add_text("Hoe sterk is de vijand?", 24).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for level: Difficulty.Level in Difficulty.NAMES:
		add_button(Difficulty.NAMES[level], _start.bind(level))
		var text: Label = add_text(Difficulty.DESCRIPTIONS[level], 20)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	add_button("Terug", close)
	place_in_center()


func _start(level: Difficulty.Level) -> void:
	GameSession.start(get_tree(), _script, level)
