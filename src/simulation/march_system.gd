class_name MarchSystem
extends RefCounted
## Houdt een groep die samen oprukt bij elkaar. Valt er een gat, dan rijdt wie voorop gaat
## langzamer tot de rest weer aansluit, en loopt wie achterblijft op eigen snelheid door.
## Helemaal stilstaan doet niemand, zodat een groep nooit vastloopt.

const INTERVAL: int = 5
## Vanaf dit aantal cellen tussen twee opeenvolgende units is er een gat. Een lange rij op een
## brug sluit wel aan en rijdt dus gewoon door.
const GAP: int = 4
## Wie nog verder weg is, komt later; op hem wacht de groep niet.
const FAR_BEHIND: int = 16
## Op minder dan dit deel van de groep wacht niemand.
const REAR_SHARE: float = 0.2


static func get_pace(units: Array[Unit]) -> float:
	var slowest: float = INF
	for unit: Unit in units:
		slowest = minf(slowest, unit.type.speed)
	return slowest


## Of een unit nog met zijn groep onderweg is, of onderweg vecht.
static func is_marching(unit: Unit) -> bool:
	return unit.movement.march_id != 0 and (
		unit.combat.is_assaulting() or unit.movement.has_target
	)


func tick(units: Array[Unit], tick_count: int) -> void:
	if tick_count % INTERVAL != 0:
		return
	var groups: Dictionary[int, Array] = {}
	for unit: Unit in units:
		if unit.movement.march_id == 0:
			continue
		unit.movement.march_step = UnitMovement.MarchStep.STEADY
		if not is_marching(unit):
			continue
		_measure(unit)
		if unit.movement.march_left >= 0:
			groups.get_or_add(unit.movement.march_id, []).append(unit)
	for group: Array in groups.values():
		_close_gaps(group)


## Afstand tot het eind van de mars. Wie vecht of opzij gaat, houdt zijn laatste afstand.
func _measure(unit: Unit) -> void:
	var movement: UnitMovement = unit.movement
	if unit.combat.target != null or movement.is_making_way or movement.path.is_empty():
		return
	var left: int = movement.path.size()
	var from: Vector2i = movement.target
	for order: QueuedOrder in unit.orders:
		if order.march_id != movement.march_id:
			break
		var leg: Vector2i = (order.cell - from).abs()
		left += maxi(leg.x, leg.y)
		from = order.cell
	movement.march_left = left


func _close_gaps(group: Array) -> void:
	group.sort_custom(
		func(a: Unit, b: Unit) -> bool: return a.movement.march_left < b.movement.march_left
	)
	for i: int in range(1, group.size()):
		var gap: int = _get_left(group[i]) - _get_left(group[i - 1])
		if gap < GAP or gap > FAR_BEHIND:
			continue
		for unit: Unit in group.slice(i):
			unit.movement.march_step = UnitMovement.MarchStep.BEHIND
		if group.size() - i < group.size() * REAR_SHARE:
			return
		for unit: Unit in group.slice(0, i):
			unit.movement.march_step = UnitMovement.MarchStep.AHEAD


func _get_left(unit: Unit) -> int:
	return unit.movement.march_left
