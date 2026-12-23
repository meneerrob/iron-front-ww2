class_name ObjectLayer
extends Node2D
## Bevat alles wat op diepte sorteert: obstakels en units.


func _init() -> void:
	y_sort_enabled = true


func add_obstacle(obstacle: Obstacle) -> void:
	var view: ObstacleView = ObstacleView.new()
	view.setup(obstacle)
	add_child(view)


func add_unit(unit: Unit) -> void:
	var view: UnitView = UnitView.new()
	view.setup(unit)
	add_child(view)
