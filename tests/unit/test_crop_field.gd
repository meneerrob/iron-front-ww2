extends "res://tests/test_case.gd"
## Graan staat alleen op akkers en gaat plat waar iets erdoorheen komt.


func test_crops_stand_only_on_wheat() -> void:
	var field: CropField = _create_field(_create_map())
	check(field.count_standing(Vector2i(5, 5)) > 0, "graan op de akker")
	check_equal(field.count_standing(Vector2i(1, 1)), 0, "geen graan op gras")


func test_trampling_flattens_only_nearby() -> void:
	var field: CropField = _create_field(_create_map())
	var before: int = field.count_standing(Vector2i(7, 7))
	field.trample(Vector2(5, 5), 0.8)
	check_equal(field.count_standing(Vector2i(5, 5)), 0, "onder de rupsen ligt alles plat")
	check_equal(field.count_standing(Vector2i(7, 7)), before, "verderop staat het graan nog")


func test_building_clears_the_field() -> void:
	var field: CropField = _create_field(_create_map())
	field.clear(Rect2i(5, 5, 2, 1))
	check_equal(field.count_standing(Vector2i(6, 5)), 0, "geen graan door een gebouw heen")


func test_beach_has_dunes_and_tide_line() -> void:
	var map: MapData = _create_map()
	for y: int in range(12):
		map.set_terrain(Vector2i(0, y), TerrainCatalog.Id.WATER)
		for x: int in range(1, 4):
			map.set_terrain(Vector2i(x, y), TerrainCatalog.Id.SAND)
	check_equal(GroundProps.choose(map, Vector2i(1, 5), 0.0), GroundProps.TIDE, "vloedlijn")
	check_equal(GroundProps.choose(map, Vector2i(2, 5), 0.0), GroundProps.BATTLEFIELD, "strand")
	check_equal(GroundProps.choose(map, Vector2i(3, 1), 0.0), GroundProps.DUNE, "duingras")


func _create_map() -> MapData:
	var map: MapData = MapData.new(Vector2i(12, 12), load("res://data/terrain/terrain_catalog.tres"))
	for cell: Vector2i in MapData.cells_in(Rect2i(4, 4, 5, 5)):
		map.set_terrain(cell, TerrainCatalog.Id.WHEAT)
	return map


func _create_field(map: MapData) -> CropField:
	var layer: Node2D = Node2D.new()
	var field: CropField = CropField.new()
	field.setup(map, [], layer)
	return field
