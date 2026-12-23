class_name ObjectLayer
extends Node2D
## Bevat alles wat op diepte sorteert: obstakels en units.

var _unit_views: Dictionary[Unit, UnitView] = {}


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
	_unit_views[unit] = view


## Haalt een unit weg en geeft zijn sprites terug, voor het wrak.
func remove_unit(unit: Unit) -> Array[Sprite2D]:
	var view: UnitView = _unit_views[unit]
	_unit_views.erase(unit)
	view.queue_free()
	return view.release_sprites()


func update_units(weight: float) -> void:
	for view: UnitView in _unit_views.values():
		view.refresh(weight)


func show_selection(selected: Array[Unit]) -> void:
	for unit: Unit in _unit_views:
		_unit_views[unit].is_selected = selected.has(unit)
