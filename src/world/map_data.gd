class_name MapData
extends RefCounted
## Terrein van een kaart en wat er vast op staat, los van hoe het wordt getekend.

## Een gebied is geblokkeerd geraakt of juist vrijgekomen.
signal area_changed(area: Rect2i)

## Tussen bomen gaat lopen langzamer.
const FOREST_COST: float = 1.35
## Een voertuig rijdt liever om dan dwars door een hek.
const CRUSH_COST: float = 20.0

var size: Vector2i
var catalog: TerrainCatalog
var obstacles: Array[Obstacle] = []

var _rocks: Dictionary[Vector2i, bool] = {}

var _terrain: PackedByteArray = PackedByteArray()
## Obstacle, Building, SupplyPoint of Train per cel.
var _occupant_by_cell: Dictionary[Vector2i, RefCounted] = {}


func _init(map_size: Vector2i, terrain_catalog: TerrainCatalog) -> void:
	size = map_size
	catalog = terrain_catalog
	_terrain.resize(size.x * size.y)
	_terrain.fill(TerrainCatalog.Id.GRASS)


## Alle cellen van een gebied, ook buiten de kaart.
static func cells_in(area: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			cells.append(Vector2i(x, y))
	return cells


func is_in_bounds(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell)


func set_terrain(cell: Vector2i, id: TerrainCatalog.Id) -> void:
	if is_in_bounds(cell):
		_terrain[_index(cell)] = id


func fill_terrain(area: Rect2i, id: TerrainCatalog.Id) -> void:
	for cell: Vector2i in cells_in(area):
		set_terrain(cell, id)


## De cel moet binnen de kaart liggen.
func get_terrain_id(cell: Vector2i) -> TerrainCatalog.Id:
	assert(is_in_bounds(cell), "cel buiten de kaart")
	return _terrain[_index(cell)] as TerrainCatalog.Id


func get_terrain(cell: Vector2i) -> TerrainType:
	return catalog.get_type(get_terrain_id(cell))


func is_walkable(cell: Vector2i, on_foot: bool = false) -> bool:
	if not is_in_bounds(cell) or not get_terrain(cell).walkable:
		return false
	return not _occupant_by_cell.has(cell) or (on_foot and is_forest(cell))


## Of hier bomen staan.
func is_forest(cell: Vector2i) -> bool:
	var obstacle: Obstacle = _occupant_by_cell.get(cell) as Obstacle
	return obstacle != null and obstacle.type.is_forest


## Of een voertuig hier dwars doorheen kan.
func is_crushable(cell: Vector2i) -> bool:
	var obstacle: Obstacle = _occupant_by_cell.get(cell) as Obstacle
	return obstacle != null and obstacle.type.is_crushable


func get_movement_cost(cell: Vector2i, is_on_foot: bool = true, is_tank: bool = false) -> float:
	var cost: float = get_terrain(cell).get_cost(is_on_foot, is_tank)
	return cost * (FOREST_COST if is_forest(cell) else 1.0)


## Of infanterie hier minder schade krijgt: tussen bomen of in een loopgraaf.
func gives_cover(cell: Vector2i) -> bool:
	return is_forest(cell) or is_trench(cell)


func is_trench(cell: Vector2i) -> bool:
	return is_in_bounds(cell) and get_terrain(cell).gives_cover


func is_area_walkable(area: Rect2i) -> bool:
	return cells_in(area).all(func(cell: Vector2i) -> bool: return is_walkable(cell))


## Geeft false en verandert niets als het gebied niet helemaal vrij is.
func occupy(area: Rect2i, occupant: RefCounted) -> bool:
	if not is_area_walkable(area):
		return false
	for cell: Vector2i in cells_in(area):
		_occupant_by_cell[cell] = occupant
	area_changed.emit(area)
	return true


func vacate(area: Rect2i) -> void:
	for cell: Vector2i in cells_in(area):
		_occupant_by_cell.erase(cell)
	area_changed.emit(area)


## Van een brug blijft alleen het water over.
func remove_bridge(area: Rect2i) -> void:
	fill_terrain(area, TerrainCatalog.Id.WATER)
	area_changed.emit(area)


## Zet een opgeblazen brug er weer over.
func restore_bridge(area: Rect2i) -> void:
	fill_terrain(area, TerrainCatalog.Id.BRIDGE)
	area_changed.emit(area)


func has_bridge_at(cell: Vector2i) -> bool:
	return is_in_bounds(cell) and get_terrain_id(cell) == TerrainCatalog.Id.BRIDGE


## Het kleinste vlak om de hele brug waar deze cel bij hoort.
func get_bridge_area(cell: Vector2i) -> Rect2i:
	var area: Rect2i = Rect2i(cell, Vector2i.ONE)
	var todo: Array[Vector2i] = [cell]
	var seen: Dictionary[Vector2i, bool] = {cell: true}
	while not todo.is_empty():
		var next: Vector2i = todo.pop_back()
		area = area.merge(Rect2i(next, Vector2i.ONE))
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var near: Vector2i = next + side
			if not seen.has(near) and has_bridge_at(near):
				seen[near] = true
				todo.append(near)
	return area


func add_obstacle(obstacle: Obstacle) -> bool:
	if not occupy(obstacle.get_area(), obstacle):
		return false
	obstacles.append(obstacle)
	return true


## Wat er op een cel staat: Obstacle, Building, SupplyPoint, Train of null.
func get_occupant(cell: Vector2i) -> RefCounted:
	return _occupant_by_cell.get(cell)


## Markeert de rotsen van een heuvel uit de scenery, die schoten tegenhouden.
func add_rocks(area: Rect2i) -> void:
	for cell: Vector2i in cells_in(area):
		if is_in_bounds(cell) and get_terrain_id(cell) == TerrainCatalog.Id.CLIFF:
			_rocks[cell] = true


func is_rock(cell: Vector2i) -> bool:
	return _rocks.has(cell)


## Wat op deze cel schoten tegenhoudt, of null.
func get_fire_blocker(cell: Vector2i) -> Entity:
	var entity: Entity = _occupant_by_cell.get(cell) as Entity
	return entity if entity != null and entity.blocks_fire_at(cell) else null


func _index(cell: Vector2i) -> int:
	return cell.y * size.x + cell.x
