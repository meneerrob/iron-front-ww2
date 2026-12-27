class_name RaidPlanner
extends RefCounted
## Stuurt af en toe een paar snelle voertuigen naar vrachtwagens die niemand bewaakt. Na één
## vrachtwagen, of als het te lang duurt, gaan ze terug.

signal raid_launched(size: int)

## Binnen deze afstand beschermen troepen en geschut een vrachtwagen.
const GUARD_RADIUS: float = 9.0
const MAX_SECONDS: float = 150.0
## Wie er slechter aan toe is, gaat naar huis.
const RETREAT_BELOW: float = 0.4

var raiders: Array[Unit] = []
var prey: Unit
var next_raid: float
var deadline: float = 0.0

var _simulation: Simulation
var _team: Entity.Team
var _profile: AiProfile


func _init(simulation: Simulation, team: Entity.Team, profile: AiProfile) -> void:
	_simulation = simulation
	_team = team
	_profile = profile
	next_raid = profile.first_raid_seconds


## Of het tijd is voor een nieuwe overval.
func is_due(elapsed: float) -> bool:
	return _profile.raid_size > 0 and raiders.is_empty() and elapsed >= next_raid


## Reserve zijn de units die thuis klaarstaan.
func think(elapsed: float, reserve: Array[Unit], home: Vector2i) -> void:
	if raiders.is_empty():
		if is_due(elapsed):
			_launch(elapsed, reserve)
		return
	var tired: Array[Unit] = raiders.filter(
		func(unit: Unit) -> bool:
			return unit.combat.health < unit.type.max_health * RETREAT_BELOW
	)
	raiders = raiders.filter(
		func(unit: Unit) -> bool: return not unit.combat.is_dead() and not tired.has(unit)
	)
	_send_home(tired, home)
	if prey == null or prey.combat.is_dead() or elapsed >= deadline:
		_send_home(raiders, home)
		raiders.clear()
	elif _is_guarded(prey):
		var other: Unit = _find_prey()
		if other == null:
			_send_home(raiders, home)
			raiders.clear()
		else:
			prey = other
			_simulation.execute(AttackCommand.new(raiders, prey))
	else:
		# Wie onderweg is afgeleid, gaat weer achter de vrachtwagen aan.
		var distracted: Array[Unit] = raiders.filter(
			func(unit: Unit) -> bool: return unit.combat.target == null
		)
		if not distracted.is_empty():
			_simulation.execute(AttackCommand.new(distracted, prey))
	if raiders.is_empty():
		prey = null


func _launch(elapsed: float, reserve: Array[Unit]) -> void:
	var fast: Array[Unit] = reserve.filter(
		func(unit: Unit) -> bool: return is_raider(unit.type, _profile) and unit.combat.target == null
	)
	if fast.size() < _profile.raid_size:
		return
	prey = _find_prey()
	if prey == null:
		return
	raiders = fast.slice(0, _profile.raid_size)
	next_raid = elapsed + _profile.raid_interval
	deadline = elapsed + MAX_SECONDS
	_simulation.execute(AttackCommand.new(raiders, prey))
	raid_launched.emit(raiders.size())


static func is_raider(type: UnitType, profile: AiProfile) -> bool:
	return type != null and (type == profile.scout or type == profile.light_tank)


## De onbewaakte vrachtwagen die het dichtst bij de eigen basis rijdt.
func _find_prey() -> Unit:
	var home: Building = _simulation.teams[_team].get_producer(ProductType.Category.BUILDING)
	if home == null:
		return null
	var best: Unit = null
	for unit: Unit in _simulation.units:
		if unit.team == _team or unit.harvest == null or unit.combat.is_dead():
			continue
		if best != null and home.distance_from(unit.position) >= home.distance_from(best.position):
			continue
		if not _is_guarded(unit):
			best = unit
	return best


func _is_guarded(truck: Unit) -> bool:
	for unit: Unit in _simulation.units:
		if unit.team == truck.team and unit.type.weapon != null:
			if unit.position.distance_to(truck.position) <= GUARD_RADIUS:
				return true
	return _simulation.teams[truck.team].buildings.any(
		func(building: Building) -> bool:
			return building.type.weapon != null and building.distance_from(truck.position) <= GUARD_RADIUS
	)


func _send_home(units: Array[Unit], home: Vector2i) -> void:
	if not units.is_empty():
		_simulation.execute(MoveCommand.new(units, home))
