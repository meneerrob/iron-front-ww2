class_name EndScreen
extends MenuPanel
## Uitslag van het gevecht, met een kort slot en wat de speler nu kan doen.

signal restart_requested
signal menu_requested
signal next_requested

const PANEL_WIDTH: float = 760.0


func _ready() -> void:
	hide()


## Result is null bij een nederlaag of een gevecht dat niet meetelt.
func show_result(
	has_won: bool, seconds: float, epilogue: String, has_next: bool = false,
	result: MissionResult = null
) -> void:
	custom_minimum_size.x = PANEL_WIDTH
	add_title(
		"OVERWINNING" if has_won else "VERSLAGEN", UiStyle.GOLD if has_won else UiStyle.BAD, 64
	)
	for text: String in [epilogue, "Speeltijd %s" % format_time(seconds)]:
		add_text(text, 26).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if result != null:
		_add_result(result)
	if has_next:
		add_button("Volgende missie", next_requested.emit)
	add_button("Opnieuw spelen", restart_requested.emit)
	add_button("Naar hoofdmenu", menu_requested.emit)
	add_button("Verder kijken", hide)
	place_in_center()
	show()


func _add_result(result: MissionResult) -> void:
	column.add_child(MedalRow.create_award(result.level, 26))
	if result.extra_count > 0:
		var row: HBoxContainer = HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(UiStyle.create_label(
			MedalRow.describe_extras(result.extras, result.extra_count), 24
		))
		MedalRow.add_stars(row, result.extras, result.extra_count, 24)
		column.add_child(row)
	var text: String = "Beste tijd op dit niveau: %s" % format_time(result.best_seconds)
	if result.is_fastest:
		text = "Je snelste tijd op dit niveau!"
	add_text(text, 24).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


static func format_time(seconds: float) -> String:
	var total: int = floori(seconds)
	return "%d:%02d" % [total / 60, total % 60]
