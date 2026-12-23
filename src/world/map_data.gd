class_name MapData
extends RefCounted
## Terrein en obstakels van een kaart, los van hoe ze worden getekend.

var size: Vector2i
var catalog: TerrainCatalog

var _terrain: PackedByteArray = PackedByteArray()
var _obstacle_by_cell: Dictionary[Vector2i, Obstacle] = {}


func _init(map_size: Vector2i, terrain_catalog: TerrainCatalog) -> void:
	size = map_size
	catalog = terrain_catalog
	_terrain.resize(size.x * size.y)
	_terrain.fill(TerrainCatalog.Id.GRASS)


func is_in_bounds(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell)


func set_terrain(cell: Vector2i, id: TerrainCatalog.Id) -> void:
	if is_in_bounds(cell):
		_terrain[_index(cell)] = id


func fill_terrain(area: Rect2i, id: TerrainCatalog.Id) -> void:
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			set_terrain(Vector2i(x, y), id)


## De cel moet binnen de kaart liggen.
func get_terrain_id(cell: Vector2i) -> TerrainCatalog.Id:
	assert(is_in_bounds(cell), "cel buiten de kaart")
	return _terrain[_index(cell)] as TerrainCatalog.Id


func get_terrain(cell: Vector2i) -> TerrainType:
	return catalog.get_type(get_terrain_id(cell))


func is_walkable(cell: Vector2i) -> bool:
	return is_in_bounds(cell) and get_terrain(cell).walkable and not _obstacle_by_cell.has(cell)


## Geeft false en verandert niets als de voetafdruk niet helemaal vrij is.
func add_obstacle(obstacle: Obstacle) -> bool:
	var cells: Array[Vector2i] = []
	var area: Rect2i = obstacle.get_area()
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			cells.append(Vector2i(x, y))
	if not cells.all(is_walkable):
		return false
	for cell: Vector2i in cells:
		_obstacle_by_cell[cell] = obstacle
	return true


## Het obstakel op een cel, of null.
func get_obstacle(cell: Vector2i) -> Obstacle:
	return _obstacle_by_cell.get(cell)


func _index(cell: Vector2i) -> int:
	return cell.y * size.x + cell.x
