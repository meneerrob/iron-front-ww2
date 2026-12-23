class_name TestMapBuilder
extends RefCounted
## Bouwt de vaste testkaart voor Release 0.1. Altijd dezelfde kaart, zodat
## speeltests vergelijkbaar blijven.

const SIZE: Vector2i = Vector2i(64, 64)
const RIVER_WIDTH: int = 4
const BRIDGE_ROWS: Vector2i = Vector2i(30, 32) # Vanaf, tot (exclusief).
const PASS_COLUMNS: Vector2i = Vector2i(11, 13) # Smalle doorgang in de kliffen.
const BRIDGE: ObstacleType = preload("res://data/obstacles/bridge.tres")
const CLIFF_WEST: ObstacleType = preload("res://data/obstacles/cliff_9x2.tres")
const CLIFF_MIDDLE: ObstacleType = preload("res://data/obstacles/cliff_11x2.tres")
const CLIFF_EAST: ObstacleType = preload("res://data/obstacles/cliff_10x3.tres")
const CLIFF_SOUTH: ObstacleType = preload("res://data/obstacles/cliff_3x8.tres")


static func build(catalog: TerrainCatalog) -> MapData:
	var map: MapData = MapData.new(SIZE, catalog)
	_add_dirt(map)
	_add_river(map)
	_add_cliffs(map)
	_add_roads(map)
	return map


## Wat er bij het terrein getekend wordt. Het terrein zelf bepaalt al waar units
## kunnen komen, dus dit bezet geen cellen.
static func create_scenery() -> Array[Obstacle]:
	return [
		Obstacle.new(BRIDGE, Vector2i(river_start(BRIDGE_ROWS.x) - 1, BRIDGE_ROWS.x)),
		Obstacle.new(CLIFF_WEST, Vector2i(2, 24)),
		Obstacle.new(CLIFF_MIDDLE, Vector2i(13, 24)),
		Obstacle.new(CLIFF_EAST, Vector2i(48, 34)),
		Obstacle.new(CLIFF_SOUTH, Vector2i(20, 50)),
	]


static func river_start(y: int) -> int:
	return 36 + roundi(4.0 * sin(y * 0.16))


static func _add_dirt(map: MapData) -> void:
	_add_disc(map, Vector2i(12, 44), 7)
	_add_disc(map, Vector2i(52, 14), 7)
	_add_disc(map, Vector2i(24, 18), 4)
	_add_disc(map, Vector2i(54, 50), 4)


static func _add_disc(map: MapData, center: Vector2i, radius: int) -> void:
	for y: int in range(center.y - radius, center.y + radius + 1):
		for x: int in range(center.x - radius, center.x + radius + 1):
			var cell: Vector2i = Vector2i(x, y)
			if (cell - center).length_squared() <= radius * radius:
				map.set_terrain(cell, TerrainCatalog.Id.DIRT)


static func _add_river(map: MapData) -> void:
	for y: int in range(SIZE.y):
		map.fill_terrain(Rect2i(river_start(y), y, RIVER_WIDTH, 1), TerrainCatalog.Id.WATER)


static func _add_cliffs(map: MapData) -> void:
	map.fill_terrain(Rect2i(2, 24, 22, 2), TerrainCatalog.Id.CLIFF)
	map.fill_terrain(Rect2i(48, 34, 10, 3), TerrainCatalog.Id.CLIFF)
	map.fill_terrain(Rect2i(20, 50, 3, 8), TerrainCatalog.Id.CLIFF)


static func _add_roads(map: MapData) -> void:
	# Oost-west over de brug, en noord-zuid door de smalle doorgang.
	var bridge_height: int = BRIDGE_ROWS.y - BRIDGE_ROWS.x
	map.fill_terrain(Rect2i(0, BRIDGE_ROWS.x, SIZE.x, bridge_height), TerrainCatalog.Id.ROAD)
	var pass_width: int = PASS_COLUMNS.y - PASS_COLUMNS.x
	map.fill_terrain(Rect2i(PASS_COLUMNS.x, 8, pass_width, 36), TerrainCatalog.Id.ROAD)
	for y: int in range(BRIDGE_ROWS.x, BRIDGE_ROWS.y):
		map.fill_terrain(Rect2i(river_start(y), y, RIVER_WIDTH, 1), TerrainCatalog.Id.BRIDGE)
