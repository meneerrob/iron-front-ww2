class_name ObjectivePanel
extends PanelContainer
## Doelen van de missie, linksboven in beeld.

var _objectives: Array[Objective] = []
var _rows: Array[Label] = []


func setup(objectives: Array[Objective]) -> void:
	_objectives = objectives
	visible = not objectives.is_empty()
	add_theme_stylebox_override("panel", UiStyle.create_panel(16.0))
	position = Vector2(20.0, 20.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	column.add_child(UiStyle.create_title("DOELEN", 20))
	for objective: Objective in objectives:
		var row: Label = UiStyle.create_label("", 20)
		column.add_child(row)
		_rows.append(row)
	refresh()


func refresh() -> void:
	for i: int in range(_objectives.size()):
		var is_done: bool = _objectives[i].is_done
		_rows[i].text = "%d.  %s%s" % [i + 1, _objectives[i].text, "  –  gehaald" if is_done else ""]
		_rows[i].add_theme_color_override("font_color", UiStyle.GOOD if is_done else UiStyle.TEXT)
