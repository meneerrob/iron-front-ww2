class_name Simulation
extends RefCounted
## Alle spellogica, op een vaste tik en los van de weergave.

signal unit_added(unit: Unit)
signal unit_died(unit: Unit)
signal building_added(building: Building)
signal building_destroyed(building: Building)
## Een partij heeft geen gebouwen meer over, afgezien van geschut.
signal team_defeated(team: Entity.Team)

const TICK_SECONDS: float = 0.05
## Nieuwe gebouwen mogen hoogstens zoveel cellen van een eigen gebouw af staan.
const BUILD_RADIUS: int = 4

var map: MapData
var units: Array[Unit] = []
var supply_points: Array[SupplyPoint] = []
var teams: Dictionary[Entity.Team, TeamState] = {
	Entity.Team.PLAYER: TeamState.new(),
	Entity.Team.ENEMY: TeamState.new(),
}
var combat: CombatSystem
var production: ProductionSystem
var harvest: HarvestSystem

var _grid: UnitGrid = UnitGrid.new()
var _movement: MovementSystem
var _last_order_id: int = 0


func _init(map_data: MapData) -> void:
	map = map_data
	_movement = MovementSystem.new(map, _grid)
	combat = CombatSystem.new(_movement)
	production = ProductionSystem.new(teams, _spawn_unit)
	harvest = HarvestSystem.new(_movement, map, _grid, teams, supply_points)


## Geeft false als de cel niet vrij is.
func add_unit(unit: Unit) -> bool:
	var cell: Vector2i = unit.get_cell()
	if not map.is_walkable(cell) or _grid.get_unit(cell) != null:
		return false
	_grid.reserve(cell, unit)
	units.append(unit)
	unit_added.emit(unit)
	return true


## Zet een gebouw neer zonder te kijken naar kosten of afstand tot de basis.
func add_building(building: Building) -> bool:
	if not _is_free_of_units(building.get_area()):
		return false
	if not map.occupy(building.get_area(), building):
		return false
	teams[building.team].add_building(building)
	building_added.emit(building)
	return true


func add_supply_point(point: SupplyPoint) -> bool:
	if not map.occupy(point.get_area(), point):
		return false
	supply_points.append(point)
	return true


func execute(command: Command) -> void:
	if command is MoveCommand:
		_move(command as MoveCommand)
	elif command is AttackMoveCommand:
		_attack_move(command as AttackMoveCommand)
	elif command is AttackCommand:
		var attack: AttackCommand = command as AttackCommand
		for unit: Unit in attack.units:
			combat.order_attack(unit, attack.target)
	elif command is HarvestCommand:
		_harvest(command as HarvestCommand)
	elif command is ProductionCommand:
		var order: ProductionCommand = command as ProductionCommand
		if order.is_cancel:
			production.cancel(order.team, order.type)
		else:
			production.enqueue(order.team, order.type)
	elif command is PlaceBuildingCommand:
		_place_building(command as PlaceBuildingCommand)


func tick() -> void:
	production.tick(TICK_SECONDS)
	harvest.tick(units, TICK_SECONDS)
	_movement.tick(units, TICK_SECONDS)
	var entities: Array[Entity] = []
	entities.append_array(units)
	for state: TeamState in teams.values():
		entities.append_array(state.buildings)
	combat.tick(entities, TICK_SECONDS)
	_remove_dead_units()
	_remove_dead_buildings()


func get_team_units(team: Entity.Team) -> Array[Unit]:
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


func can_place(team: Entity.Team, type: BuildingType, cell: Vector2i) -> bool:
	var area: Rect2i = Rect2i(cell, type.footprint)
	return map.is_area_walkable(area) and _is_free_of_units(area) and is_near_base(team, area)


func is_near_base(team: Entity.Team, area: Rect2i) -> bool:
	return teams[team].buildings.any(
		func(building: Building) -> bool:
			return building.get_area().grow(BUILD_RADIUS).intersects(area)
	)


## Of op deze cel gebouwd kan worden, los van de afstand tot de basis.
func is_cell_buildable(cell: Vector2i) -> bool:
	return (
		map.is_walkable(cell) and map.get_terrain(cell).buildable and _grid.get_unit(cell) == null
	)


func is_everyone_idle() -> bool:
	return units.all(func(unit: Unit) -> bool: return unit.movement.is_idle())


func _is_free_of_units(area: Rect2i) -> bool:
	return MapData.cells_in(area).all(
		func(cell: Vector2i) -> bool: return _grid.get_unit(cell) == null
	)


func _move(command: MoveCommand) -> void:
	_last_order_id += 1
	var targets: Dictionary[Unit, Vector2i] = Formation.assign(
		command.units, command.goal, map, _grid
	)
	for unit: Unit in targets:
		unit.combat.clear_target()
		unit.combat.stop_assault()
		harvest.pause(unit)
		_movement.set_target(unit, targets[unit], _last_order_id)


## Ongewapende units blijven achter.
func _attack_move(command: AttackMoveCommand) -> void:
	_last_order_id += 1
	var armed: Array[Unit] = command.units.filter(
		func(unit: Unit) -> bool: return unit.type.weapon != null
	)
	var targets: Dictionary[Unit, Vector2i] = Formation.assign(armed, command.goal, map, _grid)
	for unit: Unit in targets:
		unit.combat.start_assault(targets[unit])
		_movement.set_target(unit, targets[unit], _last_order_id)


## Units die niets kunnen ophalen, lopen gewoon naar de plek toe.
func _harvest(command: HarvestCommand) -> void:
	var others: Array[Unit] = []
	for unit: Unit in command.units:
		if unit.harvest == null:
			others.append(unit)
		elif command.source != null:
			harvest.start(unit, command.source)
		else:
			harvest.return_to_depot(unit)
	if not others.is_empty() and command.source != null:
		_move(MoveCommand.new(others, command.source.cell))


func _place_building(command: PlaceBuildingCommand) -> void:
	var type: BuildingType = production.get_ready_building(command.team)
	if type == null or not can_place(command.team, type, command.cell):
		return
	var building: Building = Building.new(type, command.cell, command.team)
	if not add_building(building):
		return
	production.get_queue(command.team, ProductType.Category.BUILDING).finish_current()
	if type.free_unit != null:
		_add_unit_at(command.team, type.free_unit, building)


func _spawn_unit(team: Entity.Team, type: UnitType) -> bool:
	return _add_unit_at(team, type, teams[team].get_producer(type.category))


## Nieuwe units verschijnen aan de voorkant van het gebouw.
func _add_unit_at(team: Entity.Team, type: UnitType, building: Building) -> bool:
	var exit: Vector2i = building.get_area().end
	var cells: Array[Vector2i] = find_free_cells(exit, 1)
	if cells.is_empty():
		return false
	return add_unit(Unit.new(type, cells[0], Vector2(1.0, 1.0), team))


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


func _remove_dead_buildings() -> void:
	for team: Entity.Team in teams:
		var state: TeamState = teams[team]
		var had_base: bool = state.has_base()
		for building: Building in state.buildings.duplicate():
			if building.combat.is_dead():
				building.combat.clear_target()
				state.remove_building(building)
				map.vacate(building.get_area())
				building_destroyed.emit(building)
		if had_base and not state.has_base():
			team_defeated.emit(team)
