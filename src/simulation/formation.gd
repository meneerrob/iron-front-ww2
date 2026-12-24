class_name Formation
extends RefCounted
## Verdeelt doelcellen, zodat elke unit in een groep een eigen plek krijgt. Alleen
## een groep zonder voertuigen kan zich tussen bomen opstellen.

const NEIGHBOURS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1),
]


## Doelcel per unit. De groep houdt zoveel mogelijk zijn onderlinge ligging.
static func assign(
	units: Array[Unit], goal: Vector2i, map: MapData, grid: UnitGrid
) -> Dictionary[Unit, Vector2i]:
	var on_foot: bool = units.all(func(unit: Unit) -> bool: return unit.is_on_foot())
	var cells: Array[Vector2i] = find_free_cells(goal, units.size(), map, grid, units, on_foot)
	var center: Vector2 = Vector2.ZERO
	for unit: Unit in units:
		center += unit.position / units.size()

	var result: Dictionary[Unit, Vector2i] = {}
	for unit: Unit in units:
		if cells.is_empty():
			break
		var wanted: Vector2 = Vector2(goal) + unit.position - center
		var best: int = 0
		for i: int in range(1, cells.size()):
			var distance: float = wanted.distance_squared_to(cells[i])
			if distance < wanted.distance_squared_to(cells[best]):
				best = i
		result[unit] = cells[best]
		cells.remove_at(best)
	return result


## De dichtstbijzijnde vrije cellen die vanaf het doel bereikbaar zijn. Cellen
## van stilstaande units tellen als bezet, behalve van units uit moving.
static func find_free_cells(
	goal: Vector2i, count: int, map: MapData, grid: UnitGrid, moving: Array[Unit],
	on_foot: bool = false
) -> Array[Vector2i]:
	var ignored: Dictionary[Unit, bool] = {}
	for unit: Unit in moving:
		ignored[unit] = true
	var free: Array[Vector2i] = []
	# Ruimer zoeken dan nodig en daarna sorteren geeft een ronde groep.
	var start: Vector2i = find_nearest_walkable(goal, map, on_foot)
	for cell: Vector2i in _flood(start, map, count * 2 + 200, on_foot):
		var unit: Unit = grid.get_unit(cell)
		if unit == null or ignored.has(unit) or not unit.movement.is_idle():
			free.append(cell)
	free.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool:
			return (a - goal).length_squared() < (b - goal).length_squared()
	)
	return free.slice(0, count)



## De vrije cel direct naast een gebied die het dichtst bij de unit ligt, of
## Vector2i.MIN als alles bezet is.
static func find_adjacent_cell(
	unit: Unit, area: Rect2i, map: MapData, grid: UnitGrid
) -> Vector2i:
	var best: Vector2i = Vector2i.MIN
	var best_distance: float = INF
	for cell: Vector2i in MapData.cells_in(area.grow(1)):
		if not map.is_walkable(cell):
			continue
		var other: Unit = grid.get_unit(cell)
		var distance: float = unit.position.distance_squared_to(cell)
		if (other == null or other == unit) and distance < best_distance:
			best = cell
			best_distance = distance
	return best


## De dichtstbijzijnde cel waar een unit kan komen, los van andere units.
static func find_nearest_walkable(
	goal: Vector2i, map: MapData, on_foot: bool = false
) -> Vector2i:
	var start: Vector2i = goal.clamp(Vector2i.ZERO, map.size - Vector2i.ONE)
	var queue: Array[Vector2i] = [start]
	var seen: Dictionary[Vector2i, bool] = {start: true}
	var index: int = 0
	while index < queue.size():
		var cell: Vector2i = queue[index]
		index += 1
		if map.is_walkable(cell, on_foot):
			return cell
		for offset: Vector2i in NEIGHBOURS:
			var next: Vector2i = cell + offset
			if map.is_in_bounds(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	return start


static func _flood(
	start: Vector2i, map: MapData, limit: int, on_foot: bool
) -> Array[Vector2i]:
	var queue: Array[Vector2i] = [start]
	var seen: Dictionary[Vector2i, bool] = {start: true}
	var index: int = 0
	while index < queue.size() and queue.size() < limit:
		for offset: Vector2i in NEIGHBOURS:
			var next: Vector2i = queue[index] + offset
			if map.is_walkable(next, on_foot) and not seen.has(next):
				seen[next] = true
				queue.append(next)
		index += 1
	return queue
