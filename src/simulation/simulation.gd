class_name Simulation
extends RefCounted
## Alle spellogica, op een vaste tik en los van de weergave.

const TICK_SECONDS: float = 0.05

var map: MapData
var units: Array[Unit] = []

var _grid: UnitGrid = UnitGrid.new()
var _movement: MovementSystem
var _last_order_id: int = 0


## De kaart moet compleet zijn; obstakels erna toevoegen heeft nog geen effect.
func _init(map_data: MapData) -> void:
	map = map_data
	_movement = MovementSystem.new(map, _grid)


## Geeft false als de cel niet vrij is.
func add_unit(unit: Unit) -> bool:
	var cell: Vector2i = unit.get_cell()
	if not map.is_walkable(cell) or _grid.get_unit(cell) != null:
		return false
	_grid.reserve(cell, unit)
	units.append(unit)
	return true


func execute(command: MoveCommand) -> void:
	_last_order_id += 1
	var targets: Dictionary[Unit, Vector2i] = Formation.assign(
		command.units, command.goal, map, _grid
	)
	for unit: Unit in targets:
		_movement.set_target(unit, targets[unit], _last_order_id)


func tick() -> void:
	_movement.tick(units, TICK_SECONDS)


func find_free_cells(center: Vector2i, count: int) -> Array[Vector2i]:
	return Formation.find_free_cells(center, count, map, _grid, [])


func is_everyone_idle() -> bool:
	return units.all(func(unit: Unit) -> bool: return unit.movement.is_idle())
