class_name FirstStrikeMap
extends RefCounted
## Kaart van Operation First Strike: een rivierdal met twee bruggen, een dorp
## aan de kant van de speler en de Duitse basis in het noordoosten.

const SIZE: Vector2i = Vector2i(72, 72)
const RIVER_WIDTH: int = 4
const ROAD_WIDTH: int = 2
## Bovenste rij van de wegen over de rivier.
const NORTH_ROAD: int = 18
const SOUTH_ROAD: int = 46
const WEST_ROAD: int = 14
const EAST_ROAD: int = 56

const BRIDGE: ObstacleType = preload("res://data/obstacles/bridge.tres")
const CLIFF_9X2: ObstacleType = preload("res://data/obstacles/cliff_9x2.tres")
const CLIFF_11X2: ObstacleType = preload("res://data/obstacles/cliff_11x2.tres")
const CLIFF_10X3: ObstacleType = preload("res://data/obstacles/cliff_10x3.tres")
const CLIFF_3X8: ObstacleType = preload("res://data/obstacles/cliff_3x8.tres")


static func build(catalog: TerrainCatalog) -> MapData:
	var map: MapData = MapData.new(SIZE, catalog)
	for disc: Vector3i in [
		Vector3i(12, 58, 8), Vector3i(60, 12, 8), Vector3i(22, 32, 5), Vector3i(9, 21, 3),
		Vector3i(59, 57, 4), Vector3i(43, 47, 3), Vector3i(47, 18, 3),
	]:
		MapPainter.fill_disc(map, Vector2i(disc.x, disc.y), disc.z, TerrainCatalog.Id.DIRT)
	for y: int in range(SIZE.y):
		map.fill_terrain(Rect2i(river_start(y), y, RIVER_WIDTH, 1), TerrainCatalog.Id.WATER)
	for cliff: Obstacle in _create_cliffs():
		map.fill_terrain(cliff.get_area(), TerrainCatalog.Id.CLIFF)
	for road: Rect2i in [
		Rect2i(0, NORTH_ROAD, SIZE.x, ROAD_WIDTH),
		Rect2i(0, SOUTH_ROAD, SIZE.x, ROAD_WIDTH),
		Rect2i(WEST_ROAD, NORTH_ROAD, ROAD_WIDTH, 35),
		Rect2i(EAST_ROAD, NORTH_ROAD, ROAD_WIDTH, SOUTH_ROAD - NORTH_ROAD),
	]:
		map.fill_terrain(road, TerrainCatalog.Id.ROAD)
	for y: int in [NORTH_ROAD, SOUTH_ROAD]:
		var bridge: Rect2i = Rect2i(river_start(y), y, RIVER_WIDTH, ROAD_WIDTH)
		map.fill_terrain(bridge, TerrainCatalog.Id.BRIDGE)
	return map


static func create_scenery() -> Array[Obstacle]:
	var scenery: Array[Obstacle] = _create_cliffs()
	for y: int in [NORTH_ROAD, SOUTH_ROAD]:
		scenery.append(Obstacle.new(BRIDGE, Vector2i(river_start(y) - 1, y)))
	return scenery


## Eerste watercel van een rij. Onder een brug loopt de rivier recht.
static func river_start(y: int) -> int:
	for road: int in [NORTH_ROAD, SOUTH_ROAD]:
		if y > road and y < road + ROAD_WIDTH:
			y = road
	return 35 + roundi(5.0 * sin(y * 0.11 + 0.6))


static func _create_cliffs() -> Array[Obstacle]:
	return [
		Obstacle.new(CLIFF_11X2, Vector2i(18, 23)),
		Obstacle.new(CLIFF_3X8, Vector2i(5, 30)),
		Obstacle.new(CLIFF_10X3, Vector2i(44, 30)),
		Obstacle.new(CLIFF_9X2, Vector2i(60, 36)),
		Obstacle.new(CLIFF_3X8, Vector2i(50, 54)),
		Obstacle.new(CLIFF_3X8, Vector2i(26, 58)),
		Obstacle.new(CLIFF_9X2, Vector2i(3, 9)),
	]
