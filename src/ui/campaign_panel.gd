class_name CampaignPanel
extends SubPanel
## Kiest een missie van de campagne. Latere missies komen vrij na winst.

signal mission_chosen(script: GDScript)

const PANEL_WIDTH: float = 820.0


func _init() -> void:
	super()
	custom_minimum_size.x = PANEL_WIDTH


func _ready() -> void:
	add_title("NORMANDIË 1944")
	add_text(
		"Volg Fox Company vanaf het strand het binnenland in.", 22
	).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var missions: Array[GDScript] = Campaign.get_missions()
	for i: int in range(missions.size()):
		var scenario: Scenario = missions[i].new()
		var text: String = "%d.  %s" % [i + 1, scenario.get_title()]
		if Campaign.is_completed(scenario.get_key()):
			text += "   –   gehaald"
		elif not Campaign.is_unlocked(i):
			text += "   –   win eerst de vorige missie"
		var button: Button = add_button(text, mission_chosen.emit.bind(missions[i]))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = not Campaign.is_unlocked(i)
	add_button("Terug", close)
	place_in_center()
