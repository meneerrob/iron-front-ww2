class_name GarrisonSystem
extends RefCounted
## Soldaten die een huis op de kaart bezetten. Ze blijven gewone units, maar staan in
## Unit.shelter en niet meer op het raster: niemand kan ze raken zolang het huis er staat. Het
## huis hoort zolang bij hun partij en is dan zelf een doel.

signal unit_entered(unit: Unit)
signal unit_left(unit: Unit)

## Zo dicht bij de muur gaat iemand naar binnen.
const ENTER_DISTANCE: float = 1.3
const RETRY_INTERVAL: int = 20
## Wat er van de conditie overblijft als het huis instort.
const COLLAPSE_SHARE: float = 0.5
## Zover van het huis mag iemand hooguit buiten komen te staan.
const EXIT_DISTANCE: float = 5.0

var _movement: MovementSystem
var _map: MapData
## Zet een unit op het raster, zo dicht mogelijk bij een cel. Geeft false als dat niet kan.
var _put_down: Callable


func _init(movement: MovementSystem, map: MapData, put_down: Callable) -> void:
	_movement = movement
	_map = map
	_put_down = put_down


## Mortieren schieten met een boog en kunnen dat niet vanuit een kamer.
static func can_shelter(unit: Unit) -> bool:
	if not unit.is_on_foot() or unit.combat.is_hidden:
		return false
	return not unit.type.weapon.is_indirect if unit.type.weapon != null else unit.type.heal_rate > 0.0


## Of dit huis nu open is voor deze partij; vol telt niet mee.
static func is_open_to(house: Obstacle, team: Entity.Team) -> bool:
	if house.type.garrison_size == 0 or house.combat.is_dead():
		return false
	return house.team == team or house.team == Entity.Team.NEUTRAL


static func has_room(house: Obstacle) -> bool:
	return house.occupants.size() < house.type.garrison_size


## Geeft wie er naar binnen gaat: de dichtstbijzijnde soldaten, zoveel als er plek is.
func choose(units: Array[Unit], house: Obstacle, all_units: Array[Unit]) -> Array[Unit]:
	var chosen: Array[Unit] = []
	if units.is_empty() or not is_open_to(house, units[0].team):
		return chosen
	var room: int = house.type.garrison_size - house.occupants.size()
	for unit: Unit in all_units:
		if unit.entering == house and unit.team == units[0].team and not units.has(unit):
			room -= 1
	chosen = units.filter(
		func(unit: Unit) -> bool: return can_shelter(unit) and unit.shelter != house
	)
	chosen.sort_custom(
		func(a: Unit, b: Unit) -> bool:
			return house.distance_from(a.position) < house.distance_from(b.position)
	)
	return chosen.slice(0, maxi(room, 0))


func order_entering(unit: Unit, house: Obstacle) -> void:
	unit.combat.clear_target()
	unit.combat.stop_assault()
	unit.entering = house
	_walk_to(unit, house)


func tick(units: Array[Unit], tick_count: int) -> void:
	for unit: Unit in units:
		if unit.entering != null:
			_approach(unit, tick_count)


## Meteen naar binnen, zonder erheen te lopen.
func enter(unit: Unit, house: Obstacle) -> void:
	_movement.remove(unit)
	unit.entering = null
	unit.patient = null
	unit.is_holding = false
	unit.combat.clear_target()
	unit.combat.stop_assault()
	unit.combat.dig_progress = 0.0
	unit.combat.alarm_left = 0.0
	unit.shelter = house
	unit.position = house.position
	unit.previous_position = house.position
	unit.movement = UnitMovement.new(unit.get_cell())
	house.occupants.append(unit)
	house.team = unit.team
	unit_entered.emit(unit)


## Voor wie er niet meer is: zijn plek in het huis komt vrij.
func forget(unit: Unit) -> void:
	if unit.shelter == null:
		return
	_free_seat(unit, unit.shelter)
	unit.shelter = null


## Naar buiten, aan de kant van een plek. Geeft false als er geen plaats is.
func leave(unit: Unit, toward: Vector2) -> bool:
	var house: Obstacle = unit.shelter
	var door: Vector2i = Formation.find_nearest_walkable(
		Vector2i(house.get_closest_point(toward).round()), _map, true
	)
	unit.shelter = null
	if not _put_down.call(unit, door, EXIT_DISTANCE):
		unit.shelter = house
		return false
	_free_seat(unit, house)
	unit_left.emit(unit)
	return true


## Het huis is ingestort: iedereen komt gewond naar buiten. Wie geen plek vindt, sneuvelt.
func collapse(house: Obstacle) -> void:
	for unit: Unit in house.occupants.duplicate():
		unit.combat.health *= COLLAPSE_SHARE
		if not leave(unit, unit.position):
			unit.combat.health = 0.0
			unit.shelter = null
	house.occupants.clear()
	house.team = Entity.Team.NEUTRAL


func _free_seat(unit: Unit, house: Obstacle) -> void:
	house.occupants.erase(unit)
	if house.occupants.is_empty():
		house.team = Entity.Team.NEUTRAL


func _approach(unit: Unit, tick_count: int) -> void:
	var house: Obstacle = unit.entering
	if not is_open_to(house, unit.team) or not has_room(house):
		unit.entering = null
		_movement.halt(unit)
		return
	if unit.movement.is_stepping:
		return
	if house.distance_from(unit.position) <= ENTER_DISTANCE:
		enter(unit, house)
	elif unit.movement.is_idle() or tick_count % RETRY_INTERVAL == 0:
		_walk_to(unit, house)


func _walk_to(unit: Unit, house: Obstacle) -> void:
	var wall: Vector2i = Vector2i(house.get_closest_point(unit.position).round())
	_movement.set_target(unit, Formation.find_nearest_walkable(wall, _map, true), 0)
