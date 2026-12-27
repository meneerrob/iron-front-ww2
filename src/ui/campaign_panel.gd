class_name CampaignPanel
extends SubPanel
## Kiest een missie van de campagne. Latere missies komen vrij na winst.

signal mission_chosen(script: GDScript)

const PANEL_WIDTH: float = 980.0


func _init() -> void:
	super()
	custom_minimum_size.x = PANEL_WIDTH


func _ready() -> void:
	add_title("VAN NORMANDIË TOT DE ARDENNEN")
	add_text(
		"Volg Fox Company van het strand in juni tot de sneeuw in december 1944.", 22
	).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var missions: Array[GDScript] = Campaign.get_missions()
	for i: int in range(missions.size()):
		var scenario: Scenario = missions[i].new()
		var text: String = "%d.  %s" % [i + 1, scenario.get_title()]
		var has_record: bool = MissionRecords.get_best_level(scenario.get_key()) >= 0
		if Campaign.is_completed(scenario.get_key()) and not has_record:
			text += "   –   gehaald"
		elif not Campaign.is_unlocked(i):
			text += "   –   win eerst de vorige missie"
		var button: Button = add_button(text, mission_chosen.emit.bind(missions[i]))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = not Campaign.is_unlocked(i)
		if has_record:
			_add_medal(button, scenario)
	add_button("Terug", close)
	place_in_center()


## Rechts op de knop: medaille, niveau, tijd en een ster per extra doel.
func _add_medal(button: Button, scenario: Scenario) -> void:
	var row: HBoxContainer = MedalRow.create(
		scenario.get_key(), 20, scenario.count_extra_objectives()
	)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_right = -24.0
	button.add_child(row)
