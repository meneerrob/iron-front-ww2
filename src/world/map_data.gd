class_name MapData
extends RefCounted
## Terrein van een kaart, los van hoe het wordt getekend.

var size: Vector2i
var catalog: TerrainCatalog

var _terrain: PackedByteArray = PackedByteArray()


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
	return is_in_bounds(cell) and get_terrain(cell).walkable


func _index(cell: Vector2i) -> int:
	return cell.y * size.x + cell.x
