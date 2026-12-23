class_name Simulation
extends RefCounted
## Alle spellogica, op een vaste tik en los van de weergave.

signal unit_died(unit: Unit)

const TICK_SECONDS: float = 0.05

var map: MapData
var units: Array[Unit] = []
var combat: CombatSystem

var _grid: UnitGrid = UnitGrid.new()
var _movement: MovementSystem
var _last_order_id: int = 0


## De kaart moet compleet zijn; obstakels erna toevoegen heeft nog geen effect.
func _init(map_data: MapData) -> void:
	map = map_data
	_movement = MovementSystem.new(map, _grid)
	combat = CombatSystem.new(_movement)


## Geeft false als de cel niet vrij is.
func add_unit(unit: Unit) -> bool:
	var cell: Vector2i = unit.get_cell()
	if not map.is_walkable(cell) or _grid.get_unit(cell) != null:
		return false
	_grid.reserve(cell, unit)
	units.append(unit)
	return true


func execute(command: Command) -> void:
	if command is MoveCommand:
		_move(command as MoveCommand)
	elif command is AttackCommand:
		var attack: AttackCommand = command as AttackCommand
		for unit: Unit in attack.units:
			combat.order_attack(unit, attack.target)


func tick() -> void:
	_movement.tick(units, TICK_SECONDS)
	combat.tick(units, TICK_SECONDS)
	_remove_dead_units()


func get_team_units(team: Unit.Team) -> Array[Unit]:
	return units.filter(func(unit: Unit) -> bool: return unit.team == team)


## Cellen waar nu niemand staat of naartoe loopt, het dichtst bij center.
func find_free_cells(center: Vector2i, count: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = Formation.find_free_cells(
		center, count + units.size(), map, _grid, []
	)
	var empty: Array[Vector2i] = cells.filter(
		func(cell: Vector2i) -> bool: return _grid.get_unit(cell) == null
	)
	return empty.slice(0, count)


func is_everyone_idle() -> bool:
	return units.all(func(unit: Unit) -> bool: return unit.movement.is_idle())


func _move(command: MoveCommand) -> void:
	_last_order_id += 1
	var targets: Dictionary[Unit, Vector2i] = Formation.assign(
		command.units, command.goal, map, _grid
	)
	for unit: Unit in targets:
		unit.combat.clear_target()
		_movement.set_target(unit, targets[unit], _last_order_id)


## Past de lijst zelf aan, omdat anderen ernaar verwijzen.
func _remove_dead_units() -> void:
	for i: int in range(units.size() - 1, -1, -1):
		var unit: Unit = units[i]
		if unit.combat.is_dead():
			units.remove_at(i)
			# Verbreekt verwijzingen over en weer, anders blijft de unit in het geheugen.
			unit.combat.clear_target()
			_movement.remove(unit)
			unit_died.emit(unit)
