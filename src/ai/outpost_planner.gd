class_name OutpostPlanner
extends RefCounted
## Stuurt af en toe een paar soldaten naar een gebouw dat geld of hulp oplevert. Onthoudt zelf
## niets: alles volgt uit wie er bij een gebouw staat of erheen loopt.

const SQUAD_SIZE: int = 3
## Zo lang laat de computer de speler eerst met rust, zodat die de gebouwen kan ontdekken.
const FIRST_SECONDS: int = 150
const INTERVAL_SECONDS: int = 45
## Wie zo dicht bij een gebouw is, hoort bij de groep die het inneemt.
const NEAR: float = 4.0

var _simulation: Simulation
var _team: Entity.Team


func _init(simulation: Simulation, team: Entity.Team) -> void:
	_simulation = simulation
	_team = team


func think(elapsed: float, idle: Array[Unit], home: Vector2) -> void:
	var seconds: int = roundi(elapsed)
	if seconds < FIRST_SECONDS or seconds % INTERVAL_SECONDS != 0:
		return
	var squad: Array[Unit] = idle.filter(
		func(unit: Unit) -> bool: return unit.is_on_foot() and unit.type.weapon != null
	).slice(0, SQUAD_SIZE)
	var point: CapturePoint = _find_goal(home)
	if point == null or squad.size() < SQUAD_SIZE:
		return
	_simulation.execute(AttackMoveCommand.new(squad, _get_doorstep(point.house, home)))


## Of deze soldaat bezig is een gebouw in te nemen en dus niet naar huis moet.
func is_capturing(unit: Unit) -> bool:
	return unit.is_on_foot() and _simulation.captures.points.any(
		func(point: CapturePoint) -> bool:
			return point.holder != _team and point.house.distance_from(unit.position) <= NEAR
	)


## Het dichtstbijzijnde gebouw dat nog niet van deze partij is en waar niemand naartoe gaat.
func _find_goal(home: Vector2) -> CapturePoint:
	var best: CapturePoint = null
	for point: CapturePoint in _simulation.captures.points:
		if point.holder == _team or _is_claimed(point):
			continue
		if best == null or point.house.distance_from(home) < best.house.distance_from(home):
			best = point
	return best


func _is_claimed(point: CapturePoint) -> bool:
	return _simulation.units.any(
		func(unit: Unit) -> bool:
			if unit.team != _team or not unit.is_on_foot() or not unit.movement.has_target:
				return false
			return point.house.distance_from(unit.movement.target) <= NEAR
	)


## Vrije cel naast het gebouw, aan de kant van de eigen basis.
func _get_doorstep(house: Obstacle, home: Vector2) -> Vector2i:
	var side: Vector2 = house.get_closest_point(home)
	return Formation.find_nearest_walkable(Vector2i(side.round()), _simulation.map, true)
