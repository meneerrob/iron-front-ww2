class_name HousePlanner
extends RefCounted
## Laat soldaten van de computer huizen bezetten. Onthoudt zelf niets: alles volgt uit wie er
## in een huis zit of erheen loopt.

## Zo ver van een huis mag iemand staan om er bij het begin al in te zitten.
const NEAR: float = 4.5
## Alleen huizen zo dicht bij de verzamelplek zijn de moeite waard voor wie op een aanval wacht.
const REACH: float = 6.5

var _simulation: Simulation
var _team: Entity.Team


func _init(simulation: Simulation, team: Entity.Team) -> void:
	_simulation = simulation
	_team = team


## Bij het begin van een gevecht: wie naast een huis staat, zit er al in. Huizen met de meeste
## soldaten in de buurt gaan voor.
func occupy_now(count: int, squad: int) -> void:
	for i: int in range(count):
		var best: Obstacle = null
		var chosen: Array[Unit] = []
		for house: Obstacle in _get_free_houses():
			var near: Array[Unit] = _get_nearest(_simulation.get_team_units(_team), house, NEAR)
			if near.size() > chosen.size():
				best = house
				chosen = near.slice(0, squad)
				if chosen.size() == squad:
					break
		if best == null:
			return
		for unit: Unit in chosen:
			_simulation.garrisons.enter(unit, best)


## Stuurt één groep tegelijk naar een leeg huis bij de verzamelplek, tot er genoeg bezet zijn.
func think(idle: Array[Unit], rally: Vector2i, count: int, squad: int) -> void:
	if idle.is_empty() or _count_held() >= count:
		return
	var best: Obstacle = null
	for house: Obstacle in _get_free_houses():
		var distance: float = house.distance_from(rally)
		if distance <= REACH and (best == null or distance < best.distance_from(rally)):
			best = house
	if best == null:
		return
	var chosen: Array[Unit] = _get_nearest(idle, best, INF).slice(0, squad)
	if not chosen.is_empty():
		_simulation.execute(EnterCommand.new(chosen, best))


func _count_held() -> int:
	var held: Dictionary[Obstacle, bool] = {}
	for unit: Unit in _simulation.get_team_units(_team):
		if unit.shelter != null:
			held[unit.shelter] = true
		if unit.entering != null:
			held[unit.entering] = true
	return held.size()


## Huizen waar niemand in zit en waar ook niemand van deze partij naartoe loopt.
func _get_free_houses() -> Array[Obstacle]:
	var goals: Dictionary[Obstacle, bool] = {}
	for unit: Unit in _simulation.get_team_units(_team):
		if unit.entering != null:
			goals[unit.entering] = true
	return _simulation.map.obstacles.filter(
		func(house: Obstacle) -> bool:
			return (
				house.type.garrison_size > 0 and house.occupants.is_empty()
				and not house.combat.is_dead() and not goals.has(house)
			)
	)


## Gewapende soldaten in de buurt van een huis, de dichtstbijzijnde eerst.
static func _get_nearest(units: Array[Unit], house: Obstacle, reach: float) -> Array[Unit]:
	var near: Array[Unit] = units.filter(
		func(unit: Unit) -> bool:
			return (
				unit.type.weapon != null and unit.shelter == null
				and GarrisonSystem.can_shelter(unit) and house.distance_from(unit.position) <= reach
			)
	)
	near.sort_custom(
		func(a: Unit, b: Unit) -> bool:
			return house.distance_from(a.position) < house.distance_from(b.position)
	)
	return near
