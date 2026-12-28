class_name MovementSystem
extends RefCounted
## Laat units van cel naar cel bewegen zonder dat ze op elkaar komen te staan.
##
## Een unit reserveert eerst de volgende cel. Is die bezet, dan probeert hij
## achtereenvolgens: wachten, van doel wisselen met een groepsgenoot die er al is, een
## korte route om de blokkade heen, een bondgenoot laten opschuiven, en als laatste van
## plaats wisselen.

## Een voertuig rijdt dit obstakel plat.
signal obstacle_crushed(obstacle: Obstacle)

const PATHS_PER_TICK: int = 20
const MEET_TICKS: int = 4
const DETOUR_TICKS: int = 8
## Pas als er geen korte omweg bleek te zijn, anders schuift in het open veld iedereen op.
const MAKE_WAY_TICKS: int = 10
const MAKE_WAY_INTERVAL: int = 3
const SWAP_TICKS: int = 30
## Zoveel cellen langer mag een route om stilstaande units heen zijn.
const MAX_DETOUR: int = 10
## Deel van het tempo waarmee een unit rijdt die te ver voor zijn groep uit is.
const AHEAD_SHARE: float = 0.35

var path_queue: Array[Unit] = []
## Bouwplekken die vrij moeten komen; de eigen partij loopt eromheen.
var sites: Array[ConstructionSite] = []

var _map: MapData
var _grid: UnitGrid
var _path_finder: PathFinder
var _foot_finder: PathFinder


func _init(map: MapData, grid: UnitGrid) -> void:
	_map = map
	_grid = grid
	_path_finder = PathFinder.new(map)
	_foot_finder = PathFinder.new(map, true)


func set_target(unit: Unit, target: Vector2i, order_id: int) -> void:
	unit.movement.order_id = order_id
	_retarget(unit, target)


## Stopt zodra een lopende stap klaar is.
func halt(unit: Unit) -> void:
	_stop(unit)


## Laat een stilstaande unit plaatsmaken zonder dat hij zijn doel of opdracht vergeet.
func step_aside(unit: Unit, cell: Vector2i) -> void:
	set_target(unit, cell, 0)
	unit.movement.is_making_way = true


## Haalt een unit van het veld en geeft zijn cellen vrij.
func remove(unit: Unit) -> void:
	path_queue.erase(unit)
	_grid.release(unit.movement.cell, unit)
	_grid.release(unit.movement.next_cell, unit)


func tick(units: Array[Unit], delta: float) -> void:
	_find_paths()
	for unit: Unit in units:
		unit.previous_position = unit.position
		_advance(unit, get_speed(unit) * delta)


## Wie in een groep oprukt, houdt het tempo van de langzaamste, en rijdt nog rustiger als er
## een gat achter hem valt. In gevecht of bij het inhalen telt dat niet.
static func get_speed(unit: Unit) -> float:
	if unit.movement.pace <= 0.0 or unit.combat.target != null:
		return unit.type.speed
	if unit.movement.march_step == UnitMovement.MarchStep.BEHIND:
		return unit.type.speed
	var is_ahead: bool = unit.movement.march_step == UnitMovement.MarchStep.AHEAD
	return minf(unit.type.speed, unit.movement.pace) * (AHEAD_SHARE if is_ahead else 1.0)


func _retarget(unit: Unit, target: Vector2i) -> void:
	unit.movement.target = target
	unit.movement.has_target = true
	unit.movement.is_making_way = false
	unit.movement.wait_ticks = 0
	_request_path(unit, false)


func _request_path(unit: Unit, avoid_units: bool) -> void:
	unit.movement.avoid_units = avoid_units
	if not unit.movement.needs_path:
		unit.movement.needs_path = true
		path_queue.append(unit)


## Beperkt aantal per tik, zodat een groot bevel het spel niet laat haperen.
func _find_paths() -> void:
	var count: int = mini(PATHS_PER_TICK, path_queue.size())
	for i: int in range(count):
		_find_path(path_queue[i])
	path_queue = path_queue.slice(count)


func _find_path(unit: Unit) -> void:
	var movement: UnitMovement = unit.movement
	movement.needs_path = false
	if not movement.has_target:
		return # Intussen gestopt.
	var start: Vector2i = movement.get_upcoming_cell()
	var finder: PathFinder = _foot_finder if unit.is_on_foot() else _path_finder
	var closed: Array[Vector2i] = _get_closed_cells(unit, start)
	if movement.avoid_units:
		var avoid: Array[Vector2i] = _grid.get_stationary_cells(unit)
		avoid.append_array(closed)
		avoid.erase(movement.target)
		var detour: Array[Vector2i] = finder.find_path(start, movement.target, avoid)
		# Geen korte omweg mogelijk: de oude route houden en blijven wachten.
		var is_short: bool = detour.size() <= movement.path.size() + MAX_DETOUR
		if is_short and not detour.is_empty() and detour[-1] == movement.target:
			movement.path = detour
		return
	movement.path = finder.find_path(start, movement.target, closed)
	if not movement.path.is_empty():
		movement.target = movement.path[-1]
	else:
		movement.target = start


func _advance(unit: Unit, budget: float) -> void:
	var movement: UnitMovement = unit.movement
	# Wat van een stap overblijft gaat mee naar de volgende cel, anders hapert het.
	while budget > 0.0:
		if not movement.is_stepping and not _begin_step(unit):
			return
		var goal: Vector2 = Vector2(movement.next_cell)
		var needed: float = unit.position.distance_to(goal) * movement.step_cost
		if budget < needed:
			unit.position = unit.position.move_toward(goal, budget / movement.step_cost)
			return
		budget -= needed
		unit.position = goal
		_grid.release(movement.cell, unit)
		movement.cell = movement.next_cell
		movement.is_stepping = false


func _begin_step(unit: Unit) -> bool:
	var movement: UnitMovement = unit.movement
	if not movement.has_target:
		return false
	if movement.cell == movement.target:
		_stop(unit)
		return false
	if movement.path.is_empty():
		if not movement.needs_path:
			_stop(unit)
		return false

	var next: Vector2i = movement.path[0]
	if not unit.is_on_foot() and _map.is_crushable(next):
		# Aan het eind van deze tik is het hek weg en rijdt hij door.
		var fence: Obstacle = _map.get_occupant(next) as Obstacle
		if not fence.combat.is_dead():
			obstacle_crushed.emit(fence)
		return false
	if not _map.is_walkable(next, unit.is_on_foot()) or _is_closed(unit, movement.cell, next):
		# Er is intussen iets gebouwd of er komt iets: nieuwe route.
		movement.path.clear()
		_request_path(unit, false)
		return false
	var blocker: Unit = _grid.get_blocker(movement.cell, next)
	if blocker != null:
		movement.wait_ticks += 1
		return _handle_blocked(unit, next, blocker)
	movement.path.remove_at(0)
	_start_step(unit, next)
	return true


## Cellen van bouwplekken waar deze unit omheen moet. Wie er al op staat, mag eroverheen weg.
func _get_closed_cells(unit: Unit, from: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for site: ConstructionSite in sites:
		if site.team == unit.team and not site.get_area().has_point(from):
			cells.append_array(MapData.cells_in(site.get_area()))
	return cells


func _is_closed(unit: Unit, from: Vector2i, to: Vector2i) -> bool:
	for site: ConstructionSite in sites:
		if site.team == unit.team and site.get_area().has_point(to):
			if not site.get_area().has_point(from):
				return true
	return false


func _start_step(unit: Unit, next: Vector2i) -> void:
	var movement: UnitMovement = unit.movement
	movement.next_cell = next
	movement.is_stepping = true
	movement.wait_ticks = 0
	movement.step_cost = _map.get_movement_cost(
		next, unit.is_on_foot(), unit.get_armor() == WeaponType.Armor.HEAVY
	)
	unit.facing = Vector2(next - movement.cell)
	_grid.reserve(next, unit)


func _stop(unit: Unit) -> void:
	unit.movement.has_target = false
	unit.movement.is_making_way = false
	unit.movement.path.clear()
	unit.movement.wait_ticks = 0


## Geeft true als de unit toch een stap is begonnen.
func _handle_blocked(unit: Unit, next: Vector2i, blocker: Unit) -> bool:
	var mine: UnitMovement = unit.movement
	var other: UnitMovement = blocker.movement
	if other.is_stepping:
		return false # De blokkade is onderweg en lost zichzelf op.

	var asks: int = mine.wait_ticks - MAKE_WAY_TICKS
	if asks >= 0 and asks % MAKE_WAY_INTERVAL == 0 and _ask_for_room(unit, blocker):
		return false
	if other.is_idle():
		if next == mine.target:
			_retarget_to_free_cell(unit)
			return false
		var can_pass_on: bool = _map.is_walkable(mine.target, blocker.is_on_foot())
		if _is_same_order(unit, blocker) and can_pass_on:
			# Een groepsgenoot is al binnen: hij schuift door, ik neem zijn plek.
			_retarget(blocker, mine.target)
			mine.target = next
			mine.path = [next]
			return false

	var is_head_on: bool = not other.path.is_empty() and other.path[0] == mine.cell
	var can_swap: bool = _map.is_walkable(mine.cell, blocker.is_on_foot())
	if can_swap and (
		(is_head_on and mine.wait_ticks >= MEET_TICKS) or mine.wait_ticks >= SWAP_TICKS
	):
		_swap(unit, blocker)
		return true
	if mine.wait_ticks % SWAP_TICKS == DETOUR_TICKS:
		_request_path(unit, true)
	return false


## Wie zijn positie houdt, schuift niet door voor zijn groep.
static func _is_same_order(unit: Unit, other: Unit) -> bool:
	var order_id: int = unit.movement.order_id
	return order_id != 0 and other.movement.order_id == order_id and not other.is_holding


## Geeft true als de blokkade opschuift.
func _ask_for_room(unit: Unit, blocker: Unit) -> bool:
	if not GiveWay.can_ask(unit, blocker):
		return false
	var path: Array[Vector2i] = GiveWay.find_path(unit, blocker, _map, _grid)
	if path.is_empty():
		return false
	blocker.movement.target = path[-1]
	blocker.movement.path = path
	blocker.movement.has_target = true
	blocker.movement.wait_ticks = 0
	blocker.movement.is_making_way = true
	return true


func _retarget_to_free_cell(unit: Unit) -> void:
	var goal: Vector2i = unit.movement.target
	var closed: Array[Vector2i] = _get_closed_cells(unit, Vector2i.MIN)
	var free: Array[Vector2i] = Formation.find_free_cells(
		goal, 1 + closed.size(), _map, _grid, [unit], unit.is_on_foot()
	).filter(func(cell: Vector2i) -> bool: return not closed.has(cell))
	if free.is_empty():
		_stop(unit)
	else:
		_retarget(unit, free[0])


## Laatste redmiddel in een smalle doorgang: beide units schuiven langs elkaar.
func _swap(unit: Unit, blocker: Unit) -> void:
	var my_cell: Vector2i = unit.movement.cell
	var other_cell: Vector2i = blocker.movement.cell
	var was_idle: bool = blocker.movement.is_idle()
	var facing: Vector2 = blocker.facing
	if unit.movement.path[0] == other_cell:
		unit.movement.path.remove_at(0)
	_start_step(unit, other_cell)
	_start_step(blocker, my_cell)
	if was_idle:
		blocker.facing = facing
		blocker.movement.target = my_cell
	else:
		_request_path(blocker, false)
