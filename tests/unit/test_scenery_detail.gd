extends "res://tests/test_case.gd"
## Wrakken, schadebeelden, varianten van bomen en versiering op de grond.

const UNITS: String = "res://data/units/"
const BUILDINGS: String = "res://data/buildings/"
const OBSTACLES: String = "res://data/obstacles/"
const CATALOG: TerrainCatalog = preload("res://data/terrain/terrain_catalog.tres")
const HOUSE: ObstacleType = preload("res://data/obstacles/stone_house_1.tres")
const TREE: ObstacleType = preload("res://data/obstacles/tree_0.tres")


func test_every_vehicle_has_a_wreck() -> void:
	for type: UnitType in _load_all(UNITS):
		check_equal(type.wreck_texture != null, type.is_vehicle(), "wrak van " + type.resource_path)
		if type.wreck_texture == null:
			continue
		var rows: float = float(Wreck.VEHICLE_DIRECTIONS) / Art.COLUMNS
		var frame: Vector2 = type.wreck_texture.get_size() / Vector2(Art.COLUMNS, rows)
		check(
			Rect2(Vector2.ZERO, frame * Art.SCALE).has_point(Wreck.VEHICLE_ANCHOR),
			"anker valt buiten het beeld van " + type.resource_path
		)


# De stroken van het gebouw blijven staan, dus de maat moet gelijk zijn.
func test_damaged_image_has_the_same_size() -> void:
	for type: Resource in _load_all(BUILDINGS) + _load_all(OBSTACLES):
		var damaged: Texture2D = type.get("damaged_texture")
		if damaged != null:
			var whole: Texture2D = type.get("texture")
			check_equal(damaged.get_size(), whole.get_size(), "maat van " + type.resource_path)


func test_lights_fit_the_building() -> void:
	for type: BuildingType in _load_all(BUILDINGS):
		if type.lights_texture != null:
			check_equal(
				type.lights_texture.get_size(), type.texture.get_size() * Art.SCALE,
				"licht van " + type.resource_path
			)


func test_variants_match_their_shadow_and_size() -> void:
	for type: ObstacleType in _load_all(OBSTACLES):
		check_equal(type.variants.size(), type.variant_shadows.size(), type.resource_path)
		for variant: Texture2D in type.variants:
			check_equal(variant.get_size(), type.texture.get_size(), "variant van " + type.resource_path)


func test_look_depends_only_on_the_cell() -> void:
	var seen: Dictionary[int, bool] = {}
	for cell: Vector2i in MapData.cells_in(Rect2i(-3, -3, 12, 12)):
		var look: int = TREE.get_look(cell)
		check(look >= 0 and look <= TREE.variants.size(), "bestaande variant op %s" % cell)
		check_equal(look, TREE.get_look(cell), "steeds dezelfde boom op %s" % cell)
		seen[look] = true
	check_equal(seen.size(), TREE.variants.size() + 1, "alle varianten komen voor")


# Met een simpele som stond er om de cel dezelfde boom, in rechte rijen.
func test_looks_do_not_form_rows() -> void:
	for step: Vector2i in [Vector2i(2, 0), Vector2i(0, 2), Vector2i(2, 2)]:
		var same: int = 0
		var cells: Array[Vector2i] = MapData.cells_in(Rect2i(0, 0, 20, 20))
		for cell: Vector2i in cells:
			same += int(TREE.get_look(cell) == TREE.get_look(cell + step))
		check(same < cells.size() / 2, "te veel herhaling met stap %s" % step)


func test_building_breaks_below_half_health() -> void:
	check(not DamageView.is_broken_at(0.5), "op de helft staat het dak er nog")
	check(DamageView.is_broken_at(0.49), "daaronder is het ingestort")


func test_ground_props_follow_the_terrain() -> void:
	var map: MapData = MapData.new(Vector2i(16, 16), CATALOG)
	map.fill_terrain(Rect2i(0, 0, 16, 3), TerrainCatalog.Id.WATER)
	map.fill_terrain(Rect2i(0, 14, 16, 2), TerrainCatalog.Id.ROAD)
	map.occupy(Rect2i(Vector2i(6, 7), HOUSE.footprint), Obstacle.new(HOUSE, Vector2i(6, 7)))
	map.occupy(Rect2i(Vector2i(13, 8), TREE.footprint), Obstacle.new(TREE, Vector2i(13, 8)))
	check_equal(GroundProps.choose(map, Vector2i(4, 3), 0.0), GroundProps.REEDS, "riet aan de oever")
	check_equal(GroundProps.choose(map, Vector2i(4, 2), 0.0), GroundProps.LILIES, "lelies in het water")
	check_equal(GroundProps.choose(map, Vector2i(5, 9), 0.0), GroundProps.VEGETABLES, "moestuin bij huis")
	check_equal(GroundProps.choose(map, Vector2i(13, 8), 0.0), GroundProps.WOODLAND, "varens onder bomen")
	check_equal(GroundProps.choose(map, Vector2i(1, 11), 0.0), GroundProps.MEADOW, "bloemen in het veld")
	check(GroundProps.choose(map, Vector2i(6, 7), 0.0).is_empty(), "niets onder een huis")
	check(GroundProps.choose(map, Vector2i(4, 14), 0.0).is_empty(), "niets op de weg")


func test_welding_is_seen_through_the_door() -> void:
	var count: int = 0
	for type: BuildingType in _load_all("res://data/buildings/"):
		if type.weld_point == Vector3.ZERO:
			continue
		count += 1
		check(type.weld_point.x < type.weld_door_from.x, "%s: lassen gebeurt binnen" % type.display_name)
		var door: PackedVector2Array = BuildingLife.get_door(type)
		var point: Vector2 = BuildingLife.to_screen(type.weld_point)
		check(Geometry2D.is_point_in_polygon(point, door), "%s: zichtbaar door de poort" % type.display_name)
	check_equal(count, 2, "fabrieken met laswerk")


func test_wind_leaves_the_foot_in_place() -> void:
	var foot: float = Wind.get_foot(Vector2(88, 150), Vector2i.ONE)
	check(foot > 0.7 and foot < 0.8, "voet van een boom ligt laag in het beeld")


func _load_all(folder: String) -> Array[Resource]:
	var found: Array[Resource] = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".tres"):
			found.append(load(folder + file))
	return found
