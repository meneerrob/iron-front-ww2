class_name HintBox
extends RefCounted
## Tooltip met de naam groot en gekleurde regels voor goed en slecht.

const WIDTH: float = 380.0


static func create(text: String) -> Control:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.create_panel(16.0))
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	panel.add_child(column)
	var lines: PackedStringArray = text.split("\n")
	for i: int in range(lines.size()):
		var color: Color = UiStyle.TEXT
		if i == 0:
			color = UiStyle.GOLD
		elif lines[i].begins_with(Matchup.GOOD) or lines[i] == Matchup.HITS_FLANKS:
			color = UiStyle.GOOD
		elif lines[i].begins_with(Matchup.WEAK) or lines[i] == Matchup.WEAK_FLANKS:
			color = UiStyle.BAD
		var label: Label = UiStyle.create_label(lines[i], 24 if i == 0 else 20, color)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = WIDTH
		column.add_child(label)
	return panel
