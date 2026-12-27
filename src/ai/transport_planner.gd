class_name TransportPlanner
extends RefCounted
## Laat infanterie van de computer in halftracks naar het front rijden. Onthoudt
## zelf niets: alles volgt uit de units, dus een geladen spel gaat gewoon verder.

## Zo lang na het begin van een aanval mag het instappen duren.
const BOARDING_SECONDS: float = 20.0
## Zo dicht bij het doel stapt iedereen uit.
const DROP_DISTANCE: float = 9.0
## Wie verder van het voertuig staat, loopt.
const PICKUP_DISTANCE: float = 10.0

var _simulation: Simulation


func _init(simulation: Simulation) -> void:
	_simulation = simulation


## Verdeelt de soldaten van een groep over de voertuigen met zitplaatsen.
func load_group(group: Array[Unit]) -> void:
	var walking: Array[Unit] = group.filter(
		func(unit: Unit) -> bool: return unit.is_on_foot() and unit.type.weapon != null
	)
	for transport: Unit in group:
		if transport.type.seats == 0:
			continue
		var near: Array[Unit] = walking.filter(
			func(unit: Unit) -> bool:
				return unit.position.distance_to(transport.position) <= PICKUP_DISTANCE
		)
		var squad: Array[Unit] = near.slice(0, transport.type.seats - transport.passengers.size())
		if squad.is_empty():
			continue
		_simulation.execute(BoardCommand.new(squad, transport))
		walking = walking.filter(func(unit: Unit) -> bool: return not squad.has(unit))


## Since_launch is de tijd sinds de laatste aanval begon. Find_target geeft het
## doel bij een plek, of null.
func think(attackers: Array[Unit], since_launch: float, find_target: Callable) -> void:
	for unit: Unit in attackers:
		if unit.boarding != null and since_launch > BOARDING_SECONDS:
			_simulation.execute(MoveCommand.new([unit], unit.get_cell()))
		if not unit.passengers.is_empty() and not unit.is_unloading:
			var target: Entity = find_target.call(unit.position)
			var is_close: bool = (
				target != null and target.distance_from(unit.position) <= DROP_DISTANCE
			)
			if is_close or unit.combat.target != null:
				_simulation.execute(UnloadCommand.new([unit]))


## Of deze unit in- of uitstapt, meerijdt, of op iemand wacht.
static func is_busy(unit: Unit, simulation: Simulation) -> bool:
	if unit.boarding != null or unit.entering != null or unit.combat.is_aboard or unit.is_unloading:
		return true
	return unit.type.seats > 0 and simulation.units.any(
		func(other: Unit) -> bool: return other.boarding == unit
	)
