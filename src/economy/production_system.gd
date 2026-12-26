class_name ProductionSystem
extends RefCounted
## Bouwt en traint per partij. Elke categorie heeft een eigen wachtrij.

signal building_ready(team: Entity.Team, type: BuildingType)

const MAX_QUEUED: int = 9

var _teams: Dictionary[Entity.Team, TeamState]
## Per partij een Dictionary van categorie naar ProductionQueue.
var _queues: Dictionary[Entity.Team, Dictionary] = {}
## Krijgt partij en unittype; geeft false als er geen plaats is.
var _spawn_unit: Callable


func _init(teams: Dictionary[Entity.Team, TeamState], spawn_unit: Callable) -> void:
	_teams = teams
	_spawn_unit = spawn_unit
	for team: Entity.Team in teams:
		var queues: Dictionary[ProductType.Category, ProductionQueue] = {
			ProductType.Category.BUILDING: ProductionQueue.new(),
			ProductType.Category.INFANTRY: ProductionQueue.new(),
			ProductType.Category.VEHICLE: ProductionQueue.new(),
		}
		_queues[team] = queues


func get_queue(team: Entity.Team, category: ProductType.Category) -> ProductionQueue:
	return _queues[team][category]


## Of de speler de gebouwen heeft die nodig zijn. Kijkt niet naar geld.
func is_unlocked(team: Entity.Team, type: ProductType) -> bool:
	var state: TeamState = _teams[team]
	return state.get_producer(type.category) != null and type.prerequisites.all(state.owns)


## Of een partij hier al het hoogste aantal van heeft, met wat in aanbouw is erbij.
func is_at_limit(team: Entity.Team, type: ProductType) -> bool:
	var building: BuildingType = type as BuildingType
	if building == null or building.max_owned == 0:
		return false
	return _teams[team].count(type) + get_queue(team, type.category).count(type) >= building.max_owned


## Betaalt direct. Geeft false als het niet kan.
func enqueue(team: Entity.Team, type: ProductType) -> bool:
	var state: TeamState = _teams[team]
	var queue: ProductionQueue = get_queue(team, type.category)
	var limit: int = 1 if type.category == ProductType.Category.BUILDING else MAX_QUEUED
	if is_at_limit(team, type):
		return false
	if not is_unlocked(team, type) or state.credits < type.cost or queue.items.size() >= limit:
		return false
	state.credits -= type.cost
	queue.items.append(type)
	return true


## Geeft het volledige bedrag terug.
func cancel(team: Entity.Team, type: ProductType) -> void:
	if get_queue(team, type.category).remove_last(type):
		_teams[team].credits += type.cost


## Het gebouw dat klaar is om te plaatsen, of null.
func get_ready_building(team: Entity.Team) -> BuildingType:
	var queue: ProductionQueue = get_queue(team, ProductType.Category.BUILDING)
	return queue.get_current() as BuildingType if queue.is_ready else null


func tick(delta: float) -> void:
	for team: Entity.Team in _queues:
		for category: ProductType.Category in _queues[team]:
			_advance(team, category, delta)


func _advance(team: Entity.Team, category: ProductType.Category, delta: float) -> void:
	var state: TeamState = _teams[team]
	var queue: ProductionQueue = get_queue(team, category)
	var current: ProductType = queue.get_current()
	# Zonder productiegebouw ligt het werk stil.
	if current == null or queue.is_ready or state.get_producer(category) == null:
		return
	queue.progress = minf(1.0, queue.progress + delta * state.get_work_speed() / current.build_time)
	if queue.progress < 1.0:
		return
	if current is BuildingType:
		queue.is_ready = true
		building_ready.emit(team, current as BuildingType)
	elif _spawn_unit.call(team, current as UnitType):
		queue.finish_current()
