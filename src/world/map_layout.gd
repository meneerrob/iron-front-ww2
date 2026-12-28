class_name MapLayout
extends RefCounted
## Leest een kaart uit data/maps. Die bestanden komen uit tools/maps/make_maps.py.

const PAINT_PATH: String = "res://assets/maps/%s_%s.png"
const OBSTACLE_PATH: String = "res://data/obstacles/%s.tres"
const TERRAIN: Dictionary[String, TerrainCatalog.Id] = {
	"grass": TerrainCatalog.Id.GRASS,
	"dirt": TerrainCatalog.Id.DIRT,
	"road": TerrainCatalog.Id.ROAD,
	"water": TerrainCatalog.Id.WATER,
	"cliff": TerrainCatalog.Id.CLIFF,
	"bridge": TerrainCatalog.Id.BRIDGE,
	"wheat": TerrainCatalog.Id.WHEAT,
	"plough": TerrainCatalog.Id.PLOUGHED,
	"sand": TerrainCatalog.Id.SAND,
	"rail": TerrainCatalog.Id.RAIL,
	"shallow": TerrainCatalog.Id.SHALLOW,
	"mud": TerrainCatalog.Id.MUD,
	"heath": TerrainCatalog.Id.HEATH,
	"trench": TerrainCatalog.Id.TRENCH,
}

var _data: Dictionary = {}
var _name: String


func _init(path: String) -> void:
	var resource: JSON = load(path) as JSON
	assert(resource != null, "Kaart ontbreekt: %s" % path)
	_data = resource.data
	_name = path.get_file().get_basename()


func get_hash() -> String:
	return JSON.stringify(_data).md5_text()


func create_map(catalog: TerrainCatalog) -> MapData:
	var map: MapData = MapData.new(_to_cell(_data["size"]), catalog)
	for entry: Array in _data["terrain"]:
		map.fill_terrain(
			Rect2i(int(entry[1]), int(entry[2]), int(entry[3]), int(entry[4])), TERRAIN[entry[0]]
		)
	for obstacle: Obstacle in create_scenery():
		if obstacle.type.blocks_fire:
			map.add_rocks(obstacle.get_area())
	return map


## De lagen grondverf; de vijfde alleen op kaarten met moeras, heide of sintels. Zie terrain.gdshader.
func get_paint() -> Array[Texture2D]:
	var paint: Array[Texture2D] = []
	for layer: String in ["a", "b", "c", "d"]:
		paint.append(load(PAINT_PATH % [_name, layer]) as Texture2D)
	if ResourceLoader.exists(PAINT_PATH % [_name, "e"]):
		paint.append(load(PAINT_PATH % [_name, "e"]) as Texture2D)
	return paint


## Of er alleen meertjes zijn: die golven minder dan rivieren en zee.
func has_calm_water() -> bool:
	return _data.get("calm_water", false)


func create_scenery() -> Array[Obstacle]:
	return _create_obstacles("scenery")


func create_obstacles() -> Array[Obstacle]:
	return _create_obstacles("obstacles")


func create_supply_points() -> Array[SupplyPoint]:
	var points: Array[SupplyPoint] = []
	for entry: Array in _data["supplies"]:
		points.append(SupplyPoint.new(Vector2i(int(entry[0]), int(entry[1])), int(entry[2])))
	return points


## Cel van de Construction Yard van "player" of "enemy".
func get_yard(side: String) -> Vector2i:
	return _to_cell(_data[side]["yard"])


## Cellen van een groep, zoals "guns" of "soldiers".
func get_cells(side: String, group: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for entry: Array in (_data[side] as Dictionary).get(group, []):
		cells.append(_to_cell(entry))
	return cells


## Waar de landingsboten bij het begin aanleggen.
func get_landing_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for entry: Array in _data["landing"]:
		cells.append(_to_cell(entry))
	return cells


## Waar de versterking aanlegt.
func get_reinforcement_cell() -> Vector2i:
	return _to_cell(_data["reinforcement"])


## Plek aan de rand waar troepen de kaart op komen, zoals "north".
func get_entry(place: String) -> Vector2i:
	return _to_cell(_data["entries"][place])


func _create_obstacles(key: String) -> Array[Obstacle]:
	var obstacles: Array[Obstacle] = []
	for entry: Array in _data[key]:
		var type: ObstacleType = load(OBSTACLE_PATH % entry[0])
		obstacles.append(Obstacle.new(type, Vector2i(int(entry[1]), int(entry[2]))))
	return obstacles


func _to_cell(entry: Array) -> Vector2i:
	return Vector2i(int(entry[0]), int(entry[1]))
