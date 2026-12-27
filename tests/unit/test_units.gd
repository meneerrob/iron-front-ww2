extends "res://tests/test_case.gd"

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"


func test_facing_index() -> void:
	check_equal(Facing.to_index(Vector2(1, 0), 8), 0, "x-as")
	check_equal(Facing.to_index(Vector2(1, 1), 8), 1, "diagonaal")
	check_equal(Facing.to_index(Vector2(0, 1), 8), 2, "y-as")
	check_equal(Facing.to_index(Vector2(-1, 0), 8), 4, "terug")
	check_equal(Facing.to_index(Vector2(0, -1), 8), 6, "omhoog")
	check_equal(Facing.to_index(Vector2(1, -0.1), 8), 0, "net onder de x-as")
	check_equal(Facing.to_index(Vector2(0, 1), 16), 4, "zestien richtingen")


func test_unit_cell_follows_position() -> void:
	var unit: Unit = Unit.new(TestScenario.RIFLEMAN, Vector2(4.4, 7.6), Vector2.RIGHT)
	check_equal(unit.get_cell(), Vector2i(4, 8), "dichtstbijzijnde cel")


func test_unit_view_shows_position_and_direction() -> void:
	var unit: Unit = Unit.new(TestScenario.SHERMAN, Vector2(3, 5), Vector2(0, 1))
	var view: UnitView = UnitView.new()
	view.setup(unit)
	check_equal(view.position, IsoMath.cell_to_screen(Vector2(3, 5)), "positie")
	var sprite: Sprite2D = view.get_child(0).get_child(0) as Sprite2D
	check_equal(sprite.frame, 8, "frame")
	unit.position = Vector2(4, 5)
	unit.facing = Vector2(1, 0)
	view.refresh()
	check_equal(view.position, IsoMath.cell_to_screen(Vector2(4, 5)), "nieuwe positie")
	check_equal(sprite.frame, 0, "nieuw frame")
	view.free()


func test_soldier_aims_at_a_target_in_range() -> void:
	var soldier: Unit = Unit.new(TestScenario.RIFLEMAN, Vector2(3, 5), Vector2(0, 1))
	var enemy: Unit = Unit.new(
		TestScenario.GERMAN, Vector2(3, 7), Vector2(0, -1), Entity.Team.ENEMY
	)
	var view: UnitView = UnitView.new()
	view.setup(soldier)
	var sprite: Sprite2D = view.get_child(0).get_child(0) as Sprite2D
	check_equal(sprite.frame, 4, "staat stil")
	soldier.combat.target = enemy
	view.refresh()
	check_equal(sprite.frame, 13 * 16 + 4, "richt")
	enemy.position = Vector2(3, 40)
	view.refresh()
	check_equal(sprite.frame, 4, "doel te ver weg")
	var released: Array[Sprite2D] = view.release_sprites()
	check_equal(released[0].frame, 15 * 16 + 4, "begint te vallen")
	released[0].free()
	view.free()


func test_obstacle_blocks_its_footprint() -> void:
	var map: MapData = MapData.new(Vector2i(10, 10), load(CATALOG_PATH))
	var house: Obstacle = Obstacle.new(TestScenario.HOUSE, Vector2i(2, 3))
	check(map.add_obstacle(house), "huis past")
	check(not map.is_walkable(Vector2i(2, 3)), "eerste cel")
	check(not map.is_walkable(Vector2i(4, 4)), "laatste cel")
	check(map.is_walkable(Vector2i(5, 4)), "naast het huis")
	check_equal(map.get_occupant(Vector2i(3, 3)), house as RefCounted, "obstakel op de cel")
	check_equal(CellInfoLabel.describe(map, Vector2i(3, 3)), "Cel 3, 3\nHuis, geblokkeerd", "tekst")


func test_obstacle_needs_free_space() -> void:
	var map: MapData = MapData.new(Vector2i(10, 10), load(CATALOG_PATH))
	map.set_terrain(Vector2i(8, 8), TerrainCatalog.Id.WATER)
	check(map.add_obstacle(Obstacle.new(TestScenario.HOUSE, Vector2i(0, 0))), "eerste huis")
	check(not map.add_obstacle(Obstacle.new(TestScenario.HOUSE, Vector2i(2, 1))), "overlap")
	check(not map.add_obstacle(Obstacle.new(TestScenario.HOUSE, Vector2i(8, 0))), "buiten de kaart")
	check(not map.add_obstacle(Obstacle.new(TestScenario.TREES[0], Vector2i(8, 8))), "op water")
	check(map.is_walkable(Vector2i(3, 1)), "mislukte plaatsing blokkeert niets")


func test_scenario_is_valid() -> void:
	var map: MapData = TestMapBuilder.build(load(CATALOG_PATH))
	for obstacle: Obstacle in TestScenario.new().create_obstacles():
		var label: String = "%s op %s past niet" % [obstacle.type.display_name, obstacle.cell]
		check(map.add_obstacle(obstacle), label)
	var taken: Dictionary[Vector2i, bool] = {}
	for unit: Unit in TestScenario.new().create_units():
		var cell: Vector2i = unit.get_cell()
		check(map.is_walkable(cell), "%s staat vast op %s" % [unit.type.display_name, cell])
		check(not taken.has(cell), "twee units op %s" % cell)
		taken[cell] = true
