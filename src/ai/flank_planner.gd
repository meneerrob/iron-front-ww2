class_name FlankPlanner
extends RefCounted
## Zoekt routes om de basis van de tegenstander heen, zodat een aanval van een andere kant
## komt. Kent alleen de kaart en de gebouwen die iedereen kan zien.

## De kanten waar een aanval vandaan kan komen, met de klok mee vanaf het oosten.
const SIDE_COUNT: int = 8
## Zo ver blijft een groep onderweg van de basis.
const KEEP_AWAY: int = 12
## Zo ver van de rand van de kaart moet er plek zijn om te verzamelen.
const EDGE: int = 3
## Zoveel cellen liggen er tussen twee tussenpunten.
const LEG: int = 20
## Een omweg mag hooguit zoveel keer zo lang zijn als de kortste weg.
const MAX_DETOUR: float = 2.2
## Een route die niet dichter bij het verzamelpunt komt dan dit, telt niet.
const ARRIVAL: float = 2.0
## Zoveel cellen verder kijkt een groep of ze zich op een heuvel kan verzamelen.
const HILL_SEARCH: int = 8

var _simulation: Simulation
var _team: Entity.Team
var _finder: PathFinder


func _init(simulation: Simulation, team: Entity.Team) -> void:
	_simulation = simulation
	_team = team


## De kant waar een groep vanaf deze plek vanzelf aankomt, of -1 zonder basis.
func get_direct_side(from: Vector2) -> int:
	var area: Rect2i = _get_base_area()
	if not area.has_area():
		return -1
	return _get_side(Vector2(from) - Vector2(area.get_center()))


## Tussenpunten naar elke kant die te bereiken is, op volgorde van voorkeur. Geeft de eerste
## kant die lukt, als [kant, punten], of een lege lijst.
func find_route(from: Vector2i, sides: Array[int]) -> Array:
	var area: Rect2i = _get_base_area()
	if not area.has_area():
		return []
	if _finder == null:
		# Voertuigen moeten er ook langs kunnen.
		_finder = PathFinder.new(_simulation.map)
	var closed: Array[Vector2i] = _get_closed_cells()
	var longest: float = MAX_DETOUR * _finder.find_path(from, area.get_center()).size()
	for side: int in sides:
		var goal: Vector2i = _find_staging_cell(area, side, closed)
		if goal == Vector2i.MIN:
			continue
		var path: Array[Vector2i] = _finder.find_path(from, goal, closed)
		if path.is_empty() or path.size() > longest:
			continue
		if Vector2(path[-1]).distance_to(goal) <= ARRIVAL:
			return [side, _thin_out(path)]
	return []


## Alle kanten behalve deze, geschud met dit getal.
static func shuffle_sides(without: Array[int], dice: int) -> Array[int]:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = dice
	var sides: Array[int] = []
	for side: int in range(SIDE_COUNT):
		if not without.has(side):
			sides.insert(random.randi_range(0, sides.size()), side)
	return sides


## Van elke LEG cellen één punt, en altijd het laatste.
static func _thin_out(path: Array[Vector2i]) -> Array[Vector2i]:
	var points: Array[Vector2i] = []
	var count: int = maxi(1, roundi(path.size() / float(LEG)))
	for i: int in range(1, count + 1):
		points.append(path[path.size() * i / count - 1])
	return points


static func _get_side(offset: Vector2) -> int:
	return posmod(roundi(offset.angle() / TAU * SIDE_COUNT), SIDE_COUNT)


## Eerste vrije plek aan deze kant, buiten het gebied rond de basis.
func _find_staging_cell(area: Rect2i, side: int, closed: Array[Vector2i]) -> Vector2i:
	var map: MapData = _simulation.map
	var field: Rect2i = Rect2i(Vector2i.ZERO, map.size).grow(-EDGE)
	var direction: Vector2 = Vector2.from_angle(TAU * side / SIDE_COUNT)
	var is_closed: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in closed:
		is_closed[cell] = true
	var steps: int = maxi(map.size.x, map.size.y)
	var best: Vector2i = Vector2i.MIN
	var best_height: float = -INF
	var searched: int = 0
	for step: int in range(steps):
		var cell: Vector2i = Vector2i((Vector2(area.get_center()) + direction * step).round())
		if not field.has_point(cell) or searched > HILL_SEARCH:
			break
		searched += 1 if best != Vector2i.MIN else 0
		if not is_closed.has(cell) and map.is_area_walkable(Rect2i(cell, Vector2i.ONE).grow(1)):
			if map.relief == null:
				return cell
			# Vanaf een heuvel begint een aanval beter.
			if map.relief.get_height(cell) > best_height:
				best = cell
				best_height = map.relief.get_height(cell)
	return best


func _get_base_area() -> Rect2i:
	var area: Rect2i = Rect2i()
	for building: Building in _get_base():
		area = building.get_area() if not area.has_area() else area.merge(building.get_area())
	return area


## Alles binnen KEEP_AWAY van een gebouw van de basis.
func _get_closed_cells() -> Array[Vector2i]:
	var field: Rect2i = Rect2i(Vector2i.ZERO, _simulation.map.size)
	var seen: Dictionary[Vector2i, bool] = {}
	for building: Building in _get_base():
		for cell: Vector2i in MapData.cells_in(building.get_area().grow(KEEP_AWAY).intersection(field)):
			seen[cell] = true
	return seen.keys()


func _get_base() -> Array[Building]:
	var base: Array[Building] = []
	for team: Entity.Team in _simulation.teams:
		if team != _team:
			base.append_array(_simulation.teams[team].buildings.filter(
				func(building: Building) -> bool: return building.type.is_base()
			))
	return base
