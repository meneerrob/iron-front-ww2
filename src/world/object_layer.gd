class_name ObjectLayer
extends Node2D
## Bevat alles wat op diepte sorteert: obstakels, gebouwen, voorraden en units.

var _unit_views: Dictionary[Unit, UnitView] = {}
var _building_views: Dictionary[Building, BuildingView] = {}
var _supply_views: Array[SupplyPointView] = []


func _init() -> void:
	y_sort_enabled = true


func add_obstacle(obstacle: Obstacle) -> void:
	var view: ObstacleView = ObstacleView.new()
	view.setup(obstacle)
	add_child(view)


func add_supply_point(point: SupplyPoint) -> void:
	var view: SupplyPointView = SupplyPointView.new()
	view.setup(point)
	add_child(view)
	_supply_views.append(view)


func add_building(building: Building, is_animated: bool) -> void:
	var view: BuildingView = BuildingView.new()
	view.setup(building)
	add_child(view)
	_building_views[building] = view
	if is_animated:
		view.play_construction()


func remove_building(building: Building) -> void:
	_building_views[building].queue_free()
	_building_views.erase(building)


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


## Weight is hoever we tussen de vorige en de huidige simulatietik zitten.
func update(weight: float) -> void:
	for view: UnitView in _unit_views.values():
		view.refresh(weight)
	for view: BuildingView in _building_views.values():
		view.refresh()
	for view: SupplyPointView in _supply_views:
		view.refresh()


func show_selection(selected: Array[Unit]) -> void:
	for unit: Unit in _unit_views:
		_unit_views[unit].is_selected = selected.has(unit)
