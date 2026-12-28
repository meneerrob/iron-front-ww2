class_name BridgeSystem
extends RefCounted
## Engineers blazen vanaf de oever een brug op of leggen hem weer neer. Met meer engineers gaat
## het sneller. Lopen ze weg, dan blijft het werk liggen zoals het is.

## Een klus is klaar: de brug moet weg of moet er weer liggen.
signal job_finished(area: Rect2i, is_repair: bool)

const BLOW_SECONDS: float = 8.0
const REPAIR_SECONDS: float = 24.0
## Zo ver van de brug kan een engineer werken, in cellen.
const REACH: float = 2.4
const SEARCH_INTERVAL: int = 20

## Of engineers in dit gevecht aan bruggen mogen werken.
var is_enabled: bool = false
## Seconden werk per brug waar iemand aan begonnen is.
var progress: Dictionary[Rect2i, float] = {}

var _map: MapData
var _movement: MovementSystem
## Lijst van de simulatie zelf, dus altijd bijgewerkt.
var _blown: Array[Rect2i]


func _init(map: MapData, movement: MovementSystem, blown: Array[Rect2i]) -> void:
	_map = map
	_movement = movement
	_blown = blown


static func can_work(unit: Unit) -> bool:
	return unit.type.repair_rate > 0.0


func is_blown(area: Rect2i) -> bool:
	return _blown.has(area)


## De hele of opgeblazen brug op deze cel, of een leeg vlak.
func find_bridge(cell: Vector2i) -> Rect2i:
	for area: Rect2i in _blown:
		if area.has_point(cell):
			return area
	return _map.get_bridge_area(cell) if _map.has_bridge_at(cell) else Rect2i()


func order(unit: Unit, area: Rect2i) -> void:
	if not is_enabled or not can_work(unit) or not area.has_area():
		return
	_movement.halt(unit)
	unit.bridge = area


func tick(units: Array[Unit], tick_count: int, delta: float) -> void:
	if not is_enabled:
		return
	var finished: Array[Rect2i] = []
	for unit: Unit in units:
		unit.is_at_bridge = false
		if not unit.bridge.has_area() or unit.combat.is_dead():
			continue
		if not unit.movement.is_idle():
			continue
		if not _is_beside(unit):
			if tick_count % SEARCH_INTERVAL == 0:
				_approach(unit)
			continue
		unit.is_at_bridge = true
		unit.facing = unit.position.direction_to(_get_middle(unit.bridge))
		progress[unit.bridge] = progress.get(unit.bridge, 0.0) + delta
		if progress[unit.bridge] >= get_duration(unit.bridge) and not finished.has(unit.bridge):
			finished.append(unit.bridge)
	for area: Rect2i in finished:
		forget(area, units)
		job_finished.emit(area, is_blown(area))


## Bijvoorbeeld als een luchtaanval het werk al deed.
func forget(area: Rect2i, units: Array[Unit]) -> void:
	progress.erase(area)
	for unit: Unit in units:
		if unit.bridge == area:
			unit.bridge = Rect2i()
			unit.is_at_bridge = false


func get_duration(area: Rect2i) -> float:
	return REPAIR_SECONDS if is_blown(area) else BLOW_SECONDS


func get_share(area: Rect2i) -> float:
	return clampf(progress.get(area, 0.0) / get_duration(area), 0.0, 1.0)


## Op de brug zelf werken kan niet, want die gaat de lucht in.
func _is_beside(unit: Unit) -> bool:
	return not unit.bridge.has_point(unit.get_cell()) and _get_distance(
		unit.bridge, unit.position
	) <= REACH


## Loopt naar de dichtstbijzijnde vrije plek naast de brug.
func _approach(unit: Unit) -> void:
	var best: Vector2i = Vector2i.MIN
	var best_distance: float = INF
	for cell: Vector2i in MapData.cells_in(unit.bridge.grow(2)):
		if unit.bridge.has_point(cell) or not _map.is_walkable(cell, true):
			continue
		if _get_distance(unit.bridge, cell) > REACH:
			continue
		var distance: float = unit.position.distance_to(cell)
		if distance < best_distance:
			best = cell
			best_distance = distance
	if best != Vector2i.MIN:
		_movement.set_target(unit, best, 0)


static func _get_distance(area: Rect2i, from: Vector2) -> float:
	var half: Vector2 = Vector2(0.5, 0.5)
	return from.distance_to(from.clamp(Vector2(area.position) - half, Vector2(area.end) - half))


static func _get_middle(area: Rect2i) -> Vector2:
	return Vector2(area.position) + Vector2(area.size - Vector2i.ONE) * 0.5
