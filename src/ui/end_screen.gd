class_name EndScreen
extends MenuPanel
## Uitslag van het gevecht, met de keuze om opnieuw te spelen.

signal restart_requested
signal menu_requested


func _ready() -> void:
	hide()


func show_result(has_won: bool, seconds: float) -> void:
	add_title(
		"OVERWINNING" if has_won else "VERSLAGEN", UiStyle.GOLD if has_won else UiStyle.BAD, 64
	)
	var story: String = "De vijandelijke basis is vernietigd." if has_won else "Je basis is verloren."
	var text: Label = add_text("%s\nSpeeltijd %s" % [story, format_time(seconds)], 26)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_button("Opnieuw spelen", restart_requested.emit)
	add_button("Naar hoofdmenu", menu_requested.emit)
	add_button("Verder kijken", hide)
	place_in_center()
	show()


static func format_time(seconds: float) -> String:
	var total: int = floori(seconds)
	return "%d:%02d" % [total / 60, total % 60]
