extends "res://tests/test_case.gd"

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const TILE_SET_PATH: String = "res://data/terrain/terrain_tileset.tres"


func test_catalog_matches_ids() -> void:
	var catalog: TerrainCatalog = load(CATALOG_PATH)
	check_equal(catalog.types.size(), TerrainCatalog.Id.size(), "aantal terreinsoorten")
	for type: TerrainType in catalog.types:
		check(not type.display_name.is_empty(), "terrein zonder naam")
		check(type.movement_cost >= 1.0, "bewegingskosten onder 1: %s" % type.display_name)
	check(catalog.get_type(TerrainCatalog.Id.GRASS).walkable, "gras is begaanbaar")
	check(not catalog.get_type(TerrainCatalog.Id.WATER).walkable, "water is geblokkeerd")
	check(not catalog.get_type(TerrainCatalog.Id.CLIFF).walkable, "klif is geblokkeerd")


func test_map_bounds() -> void:
	var map: MapData = MapData.new(Vector2i(4, 3), load(CATALOG_PATH))
	check(map.is_in_bounds(Vector2i(0, 0)), "eerste cel")
	check(map.is_in_bounds(Vector2i(3, 2)), "laatste cel")
	check(not map.is_in_bounds(Vector2i(4, 0)), "voorbij x")
	check(not map.is_in_bounds(Vector2i(0, 3)), "voorbij y")
	check(not map.is_walkable(Vector2i(-1, 0)), "buiten de kaart is niet begaanbaar")


func test_setting_terrain_changes_only_that_cell() -> void:
	var map: MapData = MapData.new(Vector2i(4, 3), load(CATALOG_PATH))
	map.set_terrain(Vector2i(1, 2), TerrainCatalog.Id.WATER)
	map.set_terrain(Vector2i(9, 9), TerrainCatalog.Id.WATER) # Buiten de kaart: genegeerd.
	var water: int = 0
	for y: int in range(3):
		for x: int in range(4):
			if map.get_terrain_id(Vector2i(x, y)) == TerrainCatalog.Id.WATER:
				water += 1
	check_equal(water, 1, "aantal watercellen")
	check(not map.is_walkable(Vector2i(1, 2)), "watercel is geblokkeerd")


func test_test_map_has_a_bridge_and_a_pass() -> void:
	var map: MapData = TestMapBuilder.build(load(CATALOG_PATH))
	check_equal(map.size, Vector2i(64, 64), "kaartgrootte")
	for x: int in range(map.size.x):
		check(map.is_walkable(Vector2i(x, TestMapBuilder.BRIDGE_ROWS.x)), "brug onderbroken bij %d" % x)
	var pass_x: int = TestMapBuilder.PASS_COLUMNS.x
	check(map.is_walkable(Vector2i(pass_x, 24)), "doorgang is open")
	check(not map.is_walkable(Vector2i(pass_x - 1, 24)), "klif links van de doorgang")
	check(not map.is_walkable(Vector2i(TestMapBuilder.PASS_COLUMNS.y, 24)), "klif rechts")
	check(not map.is_walkable(Vector2i(TestMapBuilder.river_start(5), 5)), "rivier blokkeert")


func test_drawn_tiles_match_the_grid() -> void:
	var map: MapData = TestMapBuilder.build(load(CATALOG_PATH))
	var layer: TerrainLayer = TerrainLayer.new()
	layer.tile_set = load(TILE_SET_PATH)
	layer.show_map(map)
	check_equal(layer.get_used_cells().size(), map.size.x * map.size.y, "aantal tegels")
	check_equal(layer.tile_set.tile_size, IsoMath.TILE_SIZE, "tegelmaat")

	var source: TileSetAtlasSource = layer.tile_set.get_source(TerrainLayer.ATLAS_SOURCE_ID)
	for cell: Vector2i in layer.get_used_cells():
		var drawn_at: Vector2 = layer.position + layer.map_to_local(cell)
		if not drawn_at.is_equal_approx(IsoMath.cell_to_screen(cell)):
			check(false, "cel %s wordt op %s getekend" % [cell, drawn_at])
			break
		if not source.has_tile(layer.get_cell_atlas_coords(cell)):
			check(false, "tegel ontbreekt in de atlas voor cel %s" % cell)
			break
	layer.free()


func test_cell_description() -> void:
	var map: MapData = MapData.new(Vector2i(2, 2), load(CATALOG_PATH))
	check_equal(CellInfoLabel.describe(map, Vector2i(1, 0)), "Cel 1, 0\nGras, begaanbaar", "cel")
	check_equal(CellInfoLabel.describe(map, Vector2i(5, 5)), "Buiten de kaart", "buiten")


func test_maps_without_paint_get_the_same_channels() -> void:
	var map: MapData = MapData.new(Vector2i(4, 1), load(CATALOG_PATH))
	map.set_terrain(Vector2i(1, 0), TerrainCatalog.Id.ROAD)
	map.set_terrain(Vector2i(2, 0), TerrainCatalog.Id.WHEAT)
	var ground: Image = TerrainLayer.create_terrain_map(map).get_image()
	var fields: Image = TerrainLayer.create_field_map(map).get_image()
	check_equal(ground.get_pixel(1, 0), Color(0, 1, 0, 0), "weg in groen")
	check_equal(fields.get_pixel(2, 0), Color(1, 0, 0, 0), "graan in rood")
	check_equal(fields.get_pixel(1, 0).a, 0.0, "geen kasseien")
	check_equal(TerrainLayer.create_path_map().get_image().get_pixel(0, 0), Color.BLACK, "geen paadjes")


func test_scenery_covers_the_right_terrain() -> void:
	var map: MapData = TestMapBuilder.build(load(CATALOG_PATH))
	for obstacle: Obstacle in TestMapBuilder.create_scenery():
		var is_bridge: bool = obstacle.type.is_flat
		for cell: Vector2i in MapData.cells_in(obstacle.get_area()):
			if is_bridge:
				check(map.is_walkable(cell), "brug onbegaanbaar op %s" % cell)
			else:
				check_equal(map.get_terrain_id(cell), TerrainCatalog.Id.CLIFF, "klif op %s" % cell)
	var bridge_cell: Vector2i = Vector2i(33, 30)
	check_equal(map.get_terrain_id(bridge_cell), TerrainCatalog.Id.BRIDGE, "brug over de rivier")
	check(not Simulation.new(map).is_cell_buildable(bridge_cell), "niet bouwen op de brug")
