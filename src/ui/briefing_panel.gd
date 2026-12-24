class_name BriefingPanel
extends MenuPanel
## Toont de opdracht voordat de missie begint. Het spel wacht zolang.

signal started


func open(scenario: Scenario, objectives: Array[Objective]) -> void:
	custom_minimum_size.x = 860.0
	add_title(scenario.get_title(), UiStyle.GOLD, 50)
	add_text(scenario.get_briefing(), 25)
	column.add_child(UiStyle.create_title("DOELEN", 26, UiStyle.TEXT))
	for objective: Objective in objectives:
		add_text("–  " + objective.text, 25)
	add_button("Begin de missie", _start)
	place_in_center()
	get_tree().paused = true
	show()


func _start() -> void:
	hide()
	get_tree().paused = false
	started.emit()
