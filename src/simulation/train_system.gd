class_name TrainSystem
extends RefCounted
## Laat treinen aankomen, uitladen en vertrekken. Vlak voor een trein komt, gaat
## het spoor dicht: wie erop staat stapt opzij en niemand loopt er meer op.

signal train_added(train: Train)
signal train_removed(train: Train)
signal train_halted(train: Train)
## De trein vertrekt zo; het spoor vóór hem gaat dicht.
signal train_departing(train: Train)

## Cellen per seconde.
const MAX_SPEED: float = 6.5
const CRAWL_SPEED: float = 0.25
const ACCELERATION: float = 1.4
const BRAKING: float = 1.5
const WARNING_SECONDS: float = 6.0
const UNLOAD_SECONDS: float = 0.35
## Zoveel cellen buiten de kaart begint een trein.
const RUN_UP: float = 4.0

var trains: Array[Train] = []
## Met het seinhuis in handen van de speler komen er geen vijandelijke treinen meer.
var is_line_closed: bool = false

var _map: MapData
## Krijgt partij, unittype, uitstapcel en verzamelplek; false als er geen plaats is.
var _unload: Callable
## Krijgt een unit en laat hem naar de dichtstbijzijnde vrije cel lopen.
var _step_aside: Callable


func _init(map: MapData, unload: Callable, step_aside: Callable) -> void:
	_map = map
	_unload = unload
	_step_aside = step_aside


## Goal is de cel waar de westelijke kant van de trein stopt. Geeft false als er al
## een trein op dit spoor is.
func send(
	team: Entity.Team, cars: PackedStringArray, goal: Vector2i, cargo: Array[UnitType],
	rally: Vector2i, from_west: bool = false
) -> bool:
	var train: Train = Train.new()
	train.team = team
	train.cars = cars
	train.row = goal.y
	train.goal = goal.x
	train.start = -train.get_length() - RUN_UP if from_west else _map.size.x + RUN_UP
	train.exit = _map.size.x + RUN_UP if from_west else -train.get_length() - RUN_UP
	train.position = train.start
	train.previous_position = train.start
	train.cargo = cargo.duplicate()
	train.rally = rally
	train.is_staying = from_west
	train.time_left = WARNING_SECONDS
	var end: int = goal.x + train.get_length()
	train.closed_area = (
		Rect2i(0, goal.y, end, 1) if from_west
		else Rect2i(goal.x, goal.y, _map.size.x - goal.x, 1)
	)
	return add(train)


func add(train: Train) -> bool:
	if not _map.occupy(train.closed_area, train):
		return false
	trains.append(train)
	train_added.emit(train)
	return true


func tick(units: Array[Unit], delta: float) -> void:
	for train: Train in trains.duplicate():
		train.previous_position = train.position
		train.time_left = maxf(0.0, train.time_left - delta)
		match train.step:
			Train.Step.ANNOUNCED:
				_clear_track(train, units)
				if train.time_left <= 0.0:
					train.step = Train.Step.APPROACHING
					train.speed = MAX_SPEED
			Train.Step.APPROACHING:
				_clear_track(train, units)
				_approach(train, delta)
			Train.Step.HALTED:
				_unload_next(train)
			Train.Step.DEPARTING:
				_clear_track(train, units)
				if train.time_left <= 0.0:
					train.step = Train.Step.LEAVING
			Train.Step.LEAVING:
				_clear_track(train, units)
				_leave(train, delta)
		if train.is_moving():
			_run_over(train, units)


func _approach(train: Train, delta: float) -> void:
	var left: float = absf(train.goal - train.position)
	train.speed = minf(MAX_SPEED, sqrt(2.0 * BRAKING * left) + CRAWL_SPEED)
	train.position = move_toward(train.position, train.goal, train.speed * delta)
	if train.position == train.goal:
		train.step = Train.Step.HALTED
		train.speed = 0.0
		train.time_left = UNLOAD_SECONDS
		train_halted.emit(train)


func _leave(train: Train, delta: float) -> void:
	train.speed = minf(MAX_SPEED, train.speed + ACCELERATION * delta)
	train.position = move_toward(train.position, train.exit, train.speed * delta)
	if train.position == train.exit:
		trains.erase(train)
		_map.vacate(train.closed_area)
		train_removed.emit(train)


func _unload_next(train: Train) -> void:
	if train.time_left > 0.0:
		return
	if train.cargo.is_empty():
		if not train.is_staying:
			_depart(train)
		return
	train.time_left = UNLOAD_SECONDS
	if _unload.call(train.team, train.cargo[0], train.get_exit(), train.rally):
		train.cargo.remove_at(0)


## De trein rijdt vooruit de kaart uit, dus nu gaat ook de rest van het spoor dicht.
func _depart(train: Train) -> void:
	var line: Rect2i = Rect2i(0, train.row, _map.size.x, 1)
	_map.vacate(train.closed_area)
	if not _map.occupy(line, train):
		_map.occupy(train.closed_area, train)
		return
	train.closed_area = line
	train.step = Train.Step.DEPARTING
	train.time_left = WARNING_SECONDS
	train_departing.emit(train)


## Wie op het spoor stilstaat, gaat opzij. Wie loopt, komt er zelf vanaf.
func _clear_track(train: Train, units: Array[Unit]) -> void:
	for unit: Unit in units:
		if train.closed_area.has_point(unit.movement.cell) and unit.movement.is_idle():
			_step_aside.call(unit)


func _run_over(train: Train, units: Array[Unit]) -> void:
	var area: Rect2i = train.get_covered_area()
	for unit: Unit in units:
		if area.has_point(unit.get_cell()):
			unit.combat.health = 0.0
