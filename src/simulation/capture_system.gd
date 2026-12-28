class_name CaptureSystem
extends RefCounted
## Gebouwen die van een partij worden als haar infanterie er een tijdje ongestoord bij staat.
## Daarna levert het gebouw iets op, ook zonder wacht, tot de tegenstander het overneemt of het
## instort.

signal captured(point: CapturePoint, previous: Entity.Team)
## Een unit is een stukje opgeknapt door een hospitaal of garage.
signal unit_served(unit: Unit)

const CAPTURE_SECONDS: float = 8.0
## Zo dicht bij het gebouw telt een soldaat mee, in cellen.
const REACH: float = 2.6
## Zo ver van het gebouw houdt een gewapende tegenstander de verovering tegen.
const DEFEND_REACH: float = 4.0
## Zo ver reikt een hospitaal of garage.
const SERVICE_REACH: float = 7.0
## Conditie per seconde.
const HEAL_RATE: float = 3.0
const REPAIR_RATE: float = 5.0
## Geld van een haven; bij elkaar 300 per minuut, ongeveer zoveel als een vrachtwagen ophaalt.
const INCOME: int = 25
const INCOME_TICKS: int = 100
const INTERVAL: int = 5
## Zo vaak is te zien dat er iemand geholpen wordt.
const MARK_TICKS: int = 20

var points: Array[CapturePoint] = []

var _teams: Dictionary[Entity.Team, TeamState]


func _init(teams: Dictionary[Entity.Team, TeamState]) -> void:
	_teams = teams


func add_houses(obstacles: Array[Obstacle]) -> void:
	for obstacle: Obstacle in obstacles:
		if obstacle.type.service != ObstacleType.Service.NONE:
			points.append(CapturePoint.create(obstacle))


func tick(units: Array[Unit], tick_count: int, delta: float) -> void:
	if points.is_empty():
		return
	points = points.filter(
		func(point: CapturePoint) -> bool: return not point.house.combat.is_dead()
	)
	for point: CapturePoint in points:
		if tick_count % INTERVAL == 0:
			_contest(point, units, delta * INTERVAL)
		if point.holder != Entity.Team.NEUTRAL:
			_serve(point, units, tick_count, delta)


func count_held(team: Entity.Team, service: ObstacleType.Service) -> int:
	return points.filter(
		func(point: CapturePoint) -> bool:
			return point.holder == team and point.get_service() == service
	).size()


## Iedereen die wapens draagt kan een gebouw verdedigen, maar alleen infanterie neemt het in.
func _contest(point: CapturePoint, units: Array[Unit], seconds: float) -> void:
	var near: Dictionary[Entity.Team, bool] = {}
	var defended: Dictionary[Entity.Team, bool] = {}
	for unit: Unit in units:
		if unit.type.weapon == null or unit.combat.is_dead():
			continue
		var distance: float = point.house.distance_from(unit.position)
		if distance <= DEFEND_REACH:
			defended[unit.team] = true
			if unit.is_on_foot() and distance <= REACH:
				near[unit.team] = true
	if defended.size() > 1:
		return
	var team: Entity.Team = Entity.Team.NEUTRAL
	if not near.is_empty():
		team = near.keys()[0]
	if team == Entity.Team.NEUTRAL or team == point.holder:
		point.contender = Entity.Team.NEUTRAL
		point.progress = 0.0
		return
	if point.contender != team:
		point.contender = team
		point.progress = 0.0
	point.progress += seconds
	if point.progress >= CAPTURE_SECONDS:
		var previous: Entity.Team = point.holder
		point.holder = team
		point.contender = Entity.Team.NEUTRAL
		point.progress = 0.0
		captured.emit(point, previous)


func _serve(point: CapturePoint, units: Array[Unit], tick_count: int, delta: float) -> void:
	if point.get_service() == ObstacleType.Service.HARBOUR:
		if tick_count % INCOME_TICKS == 0:
			_teams[point.holder].credits += INCOME
		return
	var is_garage: bool = point.get_service() == ObstacleType.Service.GARAGE
	var amount: float = (REPAIR_RATE if is_garage else HEAL_RATE) * delta
	for unit: Unit in units:
		if unit.team != point.holder or unit.combat.is_dead():
			continue
		if not (HealSystem.is_damaged(unit) if is_garage else HealSystem.is_wounded(unit)):
			continue
		if point.house.distance_from(unit.position) > SERVICE_REACH:
			continue
		unit.combat.health = minf(unit.type.max_health, unit.combat.health + amount)
		if tick_count % MARK_TICKS == 0:
			unit_served.emit(unit)
