class_name SiteSystem
extends RefCounted
## Stuurt eigen units van een gekozen bouwplek af. Pas als iedereen weg is, begint het
## bouwen. Tot die tijd loopt niemand van die partij de plek nog op.

## De plek kwam niet vrij. Het gebouw blijft klaarstaan voor een andere plek.
signal site_abandoned(site: ConstructionSite)

## Wie er dan nog staat, kan niet weg.
const MAX_SECONDS: float = 20.0

var sites: Array[ConstructionSite] = []

var _map: MapData
var _grid: UnitGrid
var _movement: MovementSystem
## Krijgt een bouwplek; true als die nog mag, los van wie erop staat.
var _is_allowed: Callable
## Krijgt een vrije bouwplek en zet het gebouw neer.
var _build: Callable


func _init(
	map: MapData, grid: UnitGrid, movement: MovementSystem, is_allowed: Callable, build: Callable
) -> void:
	_map = map
	_grid = grid
	_movement = movement
	_is_allowed = is_allowed
	_build = build


## Een nieuwe plek vervangt de vorige van dezelfde partij.
func add(site: ConstructionSite) -> void:
	cancel(site.team)
	sites.append(site)
	_movement.sites = sites


func cancel(team: Entity.Team) -> void:
	sites = sites.filter(func(site: ConstructionSite) -> bool: return site.team != team)
	_movement.sites = sites


func get_site(team: Entity.Team) -> ConstructionSite:
	for site: ConstructionSite in sites:
		if site.team == team:
			return site
	return null


func tick(units: Array[Unit], delta: float) -> void:
	for site: ConstructionSite in sites.duplicate():
		site.time_left -= delta
		if not _is_allowed.call(site) or site.time_left <= 0.0:
			cancel(site.team)
			site_abandoned.emit(site)
		elif _grid.is_free(site.get_area()):
			cancel(site.team)
			_build.call(site)
		else:
			_clear(site, units)


## Wie stilstaat, gaat opzij. Wie loopt, komt er zelf vanaf.
func _clear(site: ConstructionSite, units: Array[Unit]) -> void:
	var area: Rect2i = site.get_area()
	var claimed: Dictionary[Vector2i, bool] = {}
	for unit: Unit in units:
		if unit.movement.has_target:
			claimed[unit.movement.target] = true
	for unit: Unit in units:
		if unit.team != site.team or not area.has_point(unit.movement.cell):
			continue
		if not unit.movement.is_idle():
			continue
		var exit: Vector2i = _find_exit(unit, area, claimed)
		if exit != Vector2i.MIN:
			claimed[exit] = true
			_movement.step_aside(unit, exit)


## De dichtstbijzijnde vrije cel buiten de bouwplek, of Vector2i.MIN.
func _find_exit(unit: Unit, area: Rect2i, claimed: Dictionary[Vector2i, bool]) -> Vector2i:
	var seen: Dictionary[Vector2i, bool] = {unit.movement.cell: true}
	var ring: Array[Vector2i] = [unit.movement.cell]
	while not ring.is_empty():
		var next_ring: Array[Vector2i] = []
		var best: Vector2i = Vector2i.MIN
		for cell: Vector2i in ring:
			for next: Vector2i in GiveWay.get_neighbours(cell, _map, unit.is_on_foot()):
				if seen.has(next):
					continue
				seen[next] = true
				next_ring.append(next)
				if area.has_point(next) or claimed.has(next) or _grid.get_unit(next) != null:
					continue
				if best == Vector2i.MIN or _is_closer(unit, next, best):
					best = next
		if best != Vector2i.MIN:
			return best
		ring = next_ring
	return Vector2i.MIN


static func _is_closer(unit: Unit, cell: Vector2i, than: Vector2i) -> bool:
	return unit.position.distance_squared_to(cell) < unit.position.distance_squared_to(than)
