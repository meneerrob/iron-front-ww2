extends "res://tests/test_case.gd"
## Aankleding rond gebouwen: alleen op vrije grond en nooit in de weg.

const BUILDINGS: String = "res://data/buildings/"
const CATALOG: TerrainCatalog = preload("res://data/terrain/terrain_catalog.tres")
const FACTORY: BuildingType = preload("res://data/buildings/war_factory.tres")
const BARRACKS: BuildingType = preload("res://data/buildings/barracks.tres")
const RIFLES: UnitType = preload("res://data/units/rifle_infantry.tres")
const AT: Vector2i = Vector2i(8, 8)


func test_dressing_stays_on_free_ground() -> void:
	var map: MapData = _create_map(FACTORY)
	map.fill_terrain(Rect2i(0, 0, 24, 8), TerrainCatalog.Id.WATER)
	var planned: Dictionary[Vector2i, int] = BaseDressing.plan(map, FACTORY, AT)
	check(not planned.is_empty(), "er staat iets")
	for cell: Vector2i in planned:
		check_equal(map.get_occupant(cell), null, "vrije cel %s" % cell)
		check_equal(map.get_terrain_id(cell), TerrainCatalog.Id.GRASS, "geen water op %s" % cell)
		check(planned[cell] < BaseDressing.FRAME_COUNT, "bestaand frame")


func test_edge_of_the_map_is_safe() -> void:
	var map: MapData = MapData.new(Vector2i(4, 4), CATALOG)
	for cell: Vector2i in BaseDressing.plan(map, FACTORY, Vector2i.ZERO):
		check(map.is_in_bounds(cell), "binnen de kaart: %s" % cell)


func test_only_flat_things_lie_before_the_gate() -> void:
	var planned: Dictionary[Vector2i, int] = BaseDressing.plan(_create_map(FACTORY), FACTORY, AT)
	var gate: Vector2i = AT + Vector2i(FACTORY.footprint.x, 1)
	check(planned.has(gate), "sporen voor de poort")
	check(planned[gate] >= BaseDressing.FIRST_FLAT, "niets rechtop voor de poort")


func test_same_place_looks_the_same() -> void:
	var map: MapData = _create_map(BARRACKS)
	check_equal(
		BaseDressing.plan(map, BARRACKS, AT), BaseDressing.plan(map, BARRACKS, AT), "steeds gelijk"
	)


func test_both_sides_get_the_same() -> void:
	for file: String in DirAccess.get_files_at(BUILDINGS):
		var path: String = BUILDINGS + file.trim_suffix(".remap")
		var other: String = BUILDINGS + "german_" + path.get_file()
		if ResourceLoader.exists(other):
			check_equal(load(path).get("dressing"), load(other).get("dressing"), path)


func test_dressing_gives_way() -> void:
	var map: MapData = _create_map(BARRACKS)
	var ground: Node2D = Node2D.new()
	var dressing: BaseDressing = BaseDressing.new()
	dressing.setup(map, ground)
	var building: Building = Building.new(BARRACKS, AT, Entity.Team.PLAYER)
	dressing.add(building, false)
	var tent: Vector2i = AT + Vector2i(-1, BARRACKS.footprint.y)
	check(dressing.has_item(tent), "tent naast de barakken")
	check(map.is_walkable(tent), "de cel blijft gewoon begaanbaar")
	dressing.update([Unit.new(RIFLES, Vector2(tent), Vector2.UP, Entity.Team.PLAYER)])
	check(dressing.is_cleared(tent), "gaat opzij voor een soldaat")
	map.occupy(Rect2i(tent, Vector2i.ONE), RefCounted.new())
	dressing.update([])
	check(not dressing.has_item(tent), "verdwijnt waar gebouwd wordt")
	dressing.free()
	ground.free()


func _create_map(type: BuildingType) -> MapData:
	var map: MapData = MapData.new(Vector2i(24, 24), CATALOG)
	map.occupy(Rect2i(AT, type.footprint), RefCounted.new())
	return map
