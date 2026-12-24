class_name EndScreen
extends MenuPanel
## Uitslag van het gevecht, met een kort slot en wat de speler nu kan doen.

signal restart_requested
signal menu_requested
signal next_requested

const PANEL_WIDTH: float = 760.0


func _ready() -> void:
	hide()


func show_result(has_won: bool, seconds: float, epilogue: String, has_next: bool = false) -> void:
	custom_minimum_size.x = PANEL_WIDTH
	add_title(
		"OVERWINNING" if has_won else "VERSLAGEN", UiStyle.GOLD if has_won else UiStyle.BAD, 64
	)
	for text: String in [epilogue, "Speeltijd %s" % format_time(seconds)]:
		add_text(text, 26).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if has_next:
		add_button("Volgende missie", next_requested.emit)
	add_button("Opnieuw spelen", restart_requested.emit)
	add_button("Naar hoofdmenu", menu_requested.emit)
	add_button("Verder kijken", hide)
	place_in_center()
	show()


static func format_time(seconds: float) -> String:
	var total: int = floori(seconds)
	return "%d:%02d" % [total / 60, total % 60]
