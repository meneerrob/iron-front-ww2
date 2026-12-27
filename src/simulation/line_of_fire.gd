class_name LineOfFire
extends RefCounted
## Of er een gebouw, muur, rots of heuvel tussen een schutter en zijn doel staat. Wapens die
## van boven inslaan, zoals een mortier, schieten eroverheen.

## Zoveel cellen mag een schot door muren gaan. Zo telt langs een hoek scheren niet mee,
## maar houdt de smalste muur wel alles tegen.
const GRAZE: float = 0.35
## Hoogte van een loop of een romp boven de grond, en van een muur, in cellen. Alleen op een
## kaart met heuvels: vanaf een top schiet je ook over een huis in het dal.
const BODY_HEIGHT: float = 0.45
const WALL_HEIGHT: float = 1.2
## Om de zoveel cellen kijken we of de grond boven de lijn uitkomt.
const GROUND_STEP: float = 0.5

var _map: MapData


func _init(map: MapData) -> void:
	_map = map


func is_clear(shooter: Entity, target: Entity) -> bool:
	if shooter.get_weapon().is_indirect:
		return true
	# Wie in een huis zit, schiet door een raam: zijn eigen huis houdt niets tegen.
	var unit: Unit = shooter as Unit
	var own: Entity = unit.shelter if unit != null and unit.shelter != null else shooter
	return is_path_clear(shooter.get_fire_point(target), target, own)


## Of een recht schot vanaf een punt het doel haalt. Het doel zelf en ignored houden niets
## tegen.
func is_path_clear(from: Vector2, target: Entity, ignored: Entity = null) -> bool:
	var to: Vector2 = target.get_closest_point(from)
	if _map.relief != null and not is_above_ground(from, to):
		return false
	return get_blocked_length(from, to, target, ignored) <= GRAZE


## Of de rechte lijn tussen twee plekken nergens door een heuvel gaat.
func is_above_ground(from: Vector2, to: Vector2) -> bool:
	var relief: Relief = _map.relief
	var start: float = relief.get_height(from) + BODY_HEIGHT
	var end: float = relief.get_height(to) + BODY_HEIGHT
	var steps: int = ceili(from.distance_to(to) / GROUND_STEP)
	for i: int in range(1, steps):
		var part: float = float(i) / steps
		if relief.get_height(from.lerp(to, part)) > lerpf(start, end, part):
			return false
	return true


## Loopt cel voor cel langs de lijn en telt op hoeveel ervan door muren gaat.
func get_blocked_length(
	from: Vector2, to: Vector2, target: Entity = null, ignored: Entity = null
) -> float:
	var length: float = from.distance_to(to)
	if length < 0.001:
		return 0.0
	var direction: Vector2 = (to - from) / length
	var cell: Vector2i = Vector2i(from.round())
	var step: Vector2i = Vector2i(direction.sign())
	# Afstand langs de lijn tot de volgende celgrens, per as. Het midden van een cel is heel.
	var next: Vector2 = Vector2(INF, INF)
	var stride: Vector2 = Vector2(INF, INF)
	for axis: int in range(2):
		if step[axis] != 0:
			next[axis] = (cell[axis] + step[axis] * 0.5 - from[axis]) / direction[axis]
			stride[axis] = 1.0 / absf(direction[axis])
	var travelled: float = 0.0
	var blocked: float = 0.0
	while travelled < length:
		var axis: int = Vector2.AXIS_X if next.x < next.y else Vector2.AXIS_Y
		var end: float = minf(next[axis], length)
		var blocker: Entity = _map.get_fire_blocker(cell)
		if _map.is_rock(cell):
			blocked += end - travelled
		elif blocker != null and blocker != target and blocker != ignored:
			if not _passes_over(cell, from, to, (travelled + end) * 0.5 / length):
				blocked += end - travelled
		travelled = end
		cell[axis] += step[axis]
		next[axis] += stride[axis]
	return blocked


## Of een schot hoog genoeg gaat om over de muur op deze cel te komen.
func _passes_over(cell: Vector2i, from: Vector2, to: Vector2, part: float) -> bool:
	if _map.relief == null:
		return false
	var line: float = lerpf(_map.relief.get_height(from), _map.relief.get_height(to), part)
	return line + BODY_HEIGHT > _map.relief.get_height(cell) + WALL_HEIGHT
