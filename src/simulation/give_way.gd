class_name GiveWay
extends RefCounted
## Zoekt een plek voor een unit die bondgenoten achter zich ophoudt, bijvoorbeeld op
## een brug of in een smalle straat. Wie vecht, houdt zijn doel onder schot.

## Zo ver mag een unit hooguit opschuiven.
const FIGHT_STEPS: int = 4
const IDLE_STEPS: int = 2
## Dichter bij zijn doel komt een unit hier niet door.
const CLOSEST: float = 2.5
## Dit stuk van de route van wie erlangs wil, blijft liefst vrij.
const LANE_CELLS: int = 6


## Alleen als er een voertuig bij betrokken is; soldaten lossen het onderling op.
static func can_ask(asker: Unit, blocker: Unit) -> bool:
	if asker.team != blocker.team or blocker.harvest != null or blocker.is_unloading:
		return false
	if blocker.combat.is_hidden or blocker.is_holding or not blocker.movement.is_idle():
		return false
	return not asker.is_on_foot() or not blocker.is_on_foot() or asker.movement.is_making_way


## Of deze unit zelf aanvalt en dus naar voren mag opschuiven.
static func is_attacking(unit: Unit) -> bool:
	return unit.combat.target != null and unit.combat.is_pursuing


## Route naar een vrije plek, of leeg. Opzij gaat voor; lukt dat niet, dan rijdt een
## aanvaller verder naar voren.
static func find_path(asker: Unit, blocker: Unit, map: MapData, grid: UnitGrid) -> Array[Vector2i]:
	var start: Vector2i = blocker.movement.cell
	var lane: Array[Vector2i] = asker.movement.path.slice(0, LANE_CELLS)
	lane.append(asker.movement.cell)
	var came_from: Dictionary[Vector2i, Vector2i] = {start: start}
	var ring: Array[Vector2i] = [start]
	var ahead: Vector2i = start
	for step: int in range(FIGHT_STEPS if is_attacking(blocker) else IDLE_STEPS):
		var next_ring: Array[Vector2i] = []
		var best: Vector2i = start
		for cell: Vector2i in ring:
			for next: Vector2i in _get_neighbours(cell, map, blocker.is_on_foot()):
				if came_from.has(next) or grid.get_unit(next) != null:
					continue
				if not _keeps_target(blocker, next):
					continue
				came_from[next] = cell
				next_ring.append(next)
				if not lane.has(next):
					if best == start or _get_shift(blocker, next) < _get_shift(blocker, best):
						best = next
				elif is_attacking(blocker) and _is_closer(blocker, next, ahead):
					ahead = next
		if best != start:
			return _trace(came_from, best)
		ring = next_ring
	return _trace(came_from, ahead)


static func _get_neighbours(cell: Vector2i, map: MapData, on_foot: bool) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			var next: Vector2i = cell + Vector2i(x, y)
			if next == cell or not map.is_walkable(next, on_foot):
				continue
			var is_open: bool = (
				map.is_walkable(Vector2i(next.x, cell.y), on_foot)
				and map.is_walkable(Vector2i(cell.x, next.y), on_foot)
			)
			if is_open:
				cells.append(next)
	return cells


static func _keeps_target(unit: Unit, cell: Vector2i) -> bool:
	var target: Entity = unit.combat.target
	if target == null:
		return true
	var distance: float = target.distance_from(cell)
	var closest: float = maxf(unit.type.weapon.min_range, CLOSEST)
	return distance <= unit.type.weapon.attack_range and distance >= closest


## Hoeveel de afstand tot het doel verandert. Terug telt zwaarder dan vooruit.
static func _get_shift(unit: Unit, cell: Vector2i) -> float:
	var target: Entity = unit.combat.target
	if target == null:
		return unit.position.distance_to(cell)
	var change: float = target.distance_from(cell) - target.distance_from(unit.position)
	return change * 2.0 if change > 0.0 else -change


static func _is_closer(unit: Unit, cell: Vector2i, than: Vector2i) -> bool:
	return unit.combat.target.distance_from(cell) < unit.combat.target.distance_from(than)


static func _trace(came_from: Dictionary[Vector2i, Vector2i], goal: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var cell: Vector2i = goal
	while came_from[cell] != cell:
		path.push_front(cell)
		cell = came_from[cell]
	return path
