class_name HarvestSystem
extends RefCounted
## Laat vrachtwagens zelfstandig heen en weer rijden tussen voorraad en depot.

const LOAD_SECONDS: float = 8.0
const UNLOAD_SECONDS: float = 3.0
const RETRY_SECONDS: float = 0.5
## Vanaf een cel direct naast het gebouw of de voorraad.
const REACH: float = 1.0
## Voorraden met een gewapende vijand binnen deze afstand slaan vrachtwagens over.
const DANGER_RADIUS: float = 7.0

var _movement: MovementSystem
var _map: MapData
var _grid: UnitGrid
var _teams: Dictionary[Entity.Team, TeamState]
var _sources: Array[SupplyPoint]
var _units: Array[Unit] = []


func _init(
	movement: MovementSystem,
	map: MapData,
	grid: UnitGrid,
	teams: Dictionary[Entity.Team, TeamState],
	sources: Array[SupplyPoint]
) -> void:
	_movement = movement
	_map = map
	_grid = grid
	_teams = teams
	_sources = sources


## Ga (weer) ophalen, eventueel bij een bepaalde voorraad.
func start(unit: Unit, source: SupplyPoint) -> void:
	if unit.harvest == null:
		return
	unit.harvest.source = source
	unit.harvest.time_left = 0.0 # Een afgebroken laadbeurt telt niet meer.
	var is_full: bool = unit.harvest.cargo >= unit.type.cargo_capacity
	_go(unit, HarvestState.Step.TO_DEPOT if is_full else HarvestState.Step.TO_SOURCE)


func return_to_depot(unit: Unit, depot: Building = null) -> void:
	if unit.harvest == null:
		return
	unit.harvest.time_left = 0.0
	_go(unit, HarvestState.Step.TO_DEPOT)
	if depot != null:
		unit.harvest.depot = depot


## Bij een gewoon bewegingsbevel stopt het ophalen.
func pause(unit: Unit) -> void:
	if unit.harvest != null:
		unit.harvest.step = HarvestState.Step.PAUSED


func tick(units: Array[Unit], delta: float) -> void:
	_units = units
	for unit: Unit in units:
		if unit.harvest != null and unit.harvest.step != HarvestState.Step.PAUSED:
			_advance(unit, delta)


func _advance(unit: Unit, delta: float) -> void:
	var state: HarvestState = unit.harvest
	state.time_left = maxf(0.0, state.time_left - delta)
	if state.time_left > 0.0:
		return
	match state.step:
		HarvestState.Step.TO_SOURCE:
			if state.source == null or state.source.is_empty():
				state.source = _find_source(unit)
				state.is_travelling = false
			if state.source == null:
				# Alles is op: breng het laatste restje weg.
				_go(unit, HarvestState.Step.TO_DEPOT if state.cargo > 0 else state.step)
				state.time_left = RETRY_SECONDS
			elif _travel(unit, state.source.get_area()):
				_work(state, HarvestState.Step.LOADING, LOAD_SECONDS)
		HarvestState.Step.LOADING:
			state.cargo += state.source.take(unit.type.cargo_capacity - state.cargo)
			var is_full: bool = state.cargo >= unit.type.cargo_capacity
			_go(unit, HarvestState.Step.TO_DEPOT if is_full else HarvestState.Step.TO_SOURCE)
		HarvestState.Step.TO_DEPOT:
			if state.depot == null or state.depot.combat.is_dead():
				state.depot = _find_depot(unit)
				state.is_travelling = false
			if state.depot == null:
				state.time_left = RETRY_SECONDS
			elif _travel(unit, state.depot.get_area()):
				_work(state, HarvestState.Step.UNLOADING, UNLOAD_SECONDS)
		HarvestState.Step.UNLOADING:
			_teams[unit.team].credits += state.cargo
			state.cargo = 0
			_go(unit, HarvestState.Step.TO_SOURCE)


func _go(unit: Unit, step: HarvestState.Step) -> void:
	unit.harvest.step = step
	unit.harvest.is_travelling = false
	if step == HarvestState.Step.TO_DEPOT:
		unit.harvest.depot = _find_depot(unit)


func _work(state: HarvestState, step: HarvestState.Step, seconds: float) -> void:
	state.step = step
	state.time_left = seconds
	state.is_travelling = false


## Geeft true zodra de vrachtwagen naast het gebied staat.
func _travel(unit: Unit, area: Rect2i) -> bool:
	if not unit.movement.is_idle():
		# Een lopende rit van een ander bevel telt niet mee.
		if unit.harvest.is_travelling:
			return false
	elif _is_next_to(unit, area):
		return true
	var cell: Vector2i = Formation.find_adjacent_cell(unit, area, _map, _grid)
	if cell == Vector2i.MIN:
		unit.harvest.time_left = RETRY_SECONDS # Alles bezet: even wachten.
		return false
	_movement.set_target(unit, cell, 0)
	unit.harvest.is_travelling = true
	return false


func _is_next_to(unit: Unit, area: Rect2i) -> bool:
	var half: Vector2 = Vector2(0.5, 0.5)
	var closest: Vector2 = unit.position.clamp(Vector2(area.position) - half, Vector2(area.end) - half)
	return unit.position.distance_to(closest) <= REACH


func _find_source(unit: Unit) -> SupplyPoint:
	var best: SupplyPoint = null
	var best_distance: float = INF
	for source: SupplyPoint in _sources:
		var distance: float = unit.position.distance_to(source.get_area().get_center())
		if source.is_empty() or distance >= best_distance:
			continue
		if not _is_guarded(source, unit.team):
			best = source
			best_distance = distance
	return best


func _is_guarded(source: SupplyPoint, team: Entity.Team) -> bool:
	var center: Vector2 = source.get_area().get_center()
	for unit: Unit in _units:
		if unit.team != team and unit.type.weapon != null:
			if unit.position.distance_to(center) <= DANGER_RADIUS:
				return true
	return false


func _find_depot(unit: Unit) -> Building:
	var best: Building = null
	var best_distance: float = INF
	for building: Building in _teams[unit.team].buildings:
		var distance: float = building.distance_from(unit.position)
		if building.type.accepts_supplies and distance < best_distance:
			best = building
			best_distance = distance
	return best
