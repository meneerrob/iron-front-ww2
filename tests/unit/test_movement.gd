extends "res://tests/test_case.gd"

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"


func test_unit_walks_around_the_river() -> void:
	var simulation: Simulation = Simulation.new(_test_map())
	var unit: Unit = _add(simulation, TestScenario.SHERMAN, Vector2i(28, 10))
	_order(simulation, [unit], Vector2i(50, 10))
	_run(simulation, 1200, "rivier")
	check_equal(unit.movement.cell, Vector2i(50, 10), "aangekomen via de brug")


func test_speed_is_equal_in_all_directions() -> void:
	var travelled: Array[float] = []
	for goal: Vector2i in [Vector2i(20, 5), Vector2i(20, 20)]:
		var simulation: Simulation = Simulation.new(_open_map(Vector2i(30, 30)))
		var unit: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2i(5, 5))
		_order(simulation, [unit], goal)
		for i: int in range(40):
			simulation.tick()
		travelled.append(unit.position.distance_to(Vector2(5, 5)))
	check(absf(travelled[0] - travelled[1]) < 0.05, "recht %f, schuin %f" % travelled)


func test_group_gets_separate_cells() -> void:
	var simulation: Simulation = Simulation.new(_open_map(Vector2i(30, 30)))
	var units: Array[Unit] = _add_block(simulation, Rect2i(2, 2, 5, 4))
	_order(simulation, units, Vector2i(20, 20))
	_run(simulation, 1500, "groep")
	for unit: Unit in units:
		var distance: float = Vector2(unit.movement.cell).distance_to(Vector2(20, 20))
		check(distance < 5.0, "te ver van het doel: %s" % unit.movement.cell)


func test_twenty_units_through_the_pass() -> void:
	var simulation: Simulation = Simulation.new(_test_map())
	var units: Array[Unit] = _add_block(simulation, Rect2i(5, 14, 10, 2))
	_order(simulation, units, Vector2i(12, 35))
	_run(simulation, 2000, "doorgang")
	for unit: Unit in units:
		check(unit.movement.cell.y > 26, "niet door de doorgang: %s" % unit.movement.cell)


func test_two_groups_meet_in_the_pass() -> void:
	var simulation: Simulation = Simulation.new(_test_map())
	var north: Array[Unit] = _add_block(simulation, Rect2i(5, 14, 10, 2))
	var south: Array[Unit] = _add_block(simulation, Rect2i(5, 33, 10, 2))
	_order(simulation, north, Vector2i(10, 35))
	_order(simulation, south, Vector2i(10, 14))
	_run(simulation, 4000, "tegemoet")
	for unit: Unit in north:
		check(unit.movement.cell.y > 26, "noord bleef achter: %s" % unit.movement.cell)
	for unit: Unit in south:
		check(unit.movement.cell.y < 24, "zuid bleef achter: %s" % unit.movement.cell)


func test_head_on_in_a_corridor_of_one_cell() -> void:
	var map: MapData = _open_map(Vector2i(20, 5))
	map.fill_terrain(Rect2i(5, 0, 10, 2), TerrainCatalog.Id.CLIFF)
	map.fill_terrain(Rect2i(5, 3, 10, 2), TerrainCatalog.Id.CLIFF)
	var simulation: Simulation = Simulation.new(map)
	var left: Array[Unit] = _add_block(simulation, Rect2i(1, 1, 2, 3))
	var right: Array[Unit] = _add_block(simulation, Rect2i(17, 1, 2, 3))
	_order(simulation, left, Vector2i(17, 2))
	_order(simulation, right, Vector2i(2, 2))
	_run(simulation, 4000, "gang")
	for unit: Unit in left:
		check(unit.movement.cell.x > 14, "links bleef achter: %s" % unit.movement.cell)
	for unit: Unit in right:
		check(unit.movement.cell.x < 5, "rechts bleef achter: %s" % unit.movement.cell)


func test_idle_unit_does_not_close_a_corridor() -> void:
	var map: MapData = _open_map(Vector2i(20, 3))
	map.fill_terrain(Rect2i(5, 0, 10, 1), TerrainCatalog.Id.CLIFF)
	map.fill_terrain(Rect2i(5, 2, 10, 1), TerrainCatalog.Id.CLIFF)
	var simulation: Simulation = Simulation.new(map)
	_add(simulation, TestScenario.SHERMAN, Vector2i(10, 1))
	var unit: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2i(2, 1))
	_order(simulation, [unit], Vector2i(17, 1))
	_run(simulation, 1500, "stilstaande unit")
	check_equal(unit.movement.cell, Vector2i(17, 1), "erlangs gekomen")


func test_blocked_and_unreachable_goals() -> void:
	var map: MapData = _open_map(Vector2i(20, 20))
	map.fill_terrain(Rect2i(10, 10, 7, 7), TerrainCatalog.Id.WATER)
	map.fill_terrain(Rect2i(12, 12, 3, 3), TerrainCatalog.Id.GRASS) # Eiland.
	var simulation: Simulation = Simulation.new(map)
	var units: Array[Unit] = _add_block(simulation, Rect2i(1, 1, 3, 2))
	_order(simulation, units, Vector2i(10, 10)) # Water.
	_run(simulation, 1500, "doel in water")
	_order(simulation, units, Vector2i(13, 13)) # Onbereikbaar.
	_run(simulation, 1500, "eiland")
	_order(simulation, units, Vector2i(-5, 90)) # Buiten de kaart.
	_run(simulation, 1500, "buiten de kaart")
	check(units[0].movement.cell.y > 12, "loopt naar de rand: %s" % units[0].movement.cell)


func test_new_order_during_movement() -> void:
	var simulation: Simulation = Simulation.new(_open_map(Vector2i(30, 30)))
	var units: Array[Unit] = _add_block(simulation, Rect2i(2, 2, 4, 3))
	_order(simulation, units, Vector2i(25, 25))
	for i: int in range(57):
		simulation.tick()
	_order(simulation, units, Vector2i(4, 25))
	_run(simulation, 1500, "nieuw bevel")
	for unit: Unit in units:
		check(unit.movement.cell.x < 9, "volgt het oude bevel: %s" % unit.movement.cell)


func test_hundred_units_cross_the_map() -> void:
	var simulation: Simulation = Simulation.new(_test_map())
	var west: Array[Unit] = _add_block(simulation, Rect2i(1, 45, 10, 5))
	var east: Array[Unit] = _add_block(simulation, Rect2i(50, 18, 10, 5))
	_order(simulation, west, Vector2i(54, 20))
	_order(simulation, east, Vector2i(6, 46))
	var started: int = Time.get_ticks_usec()
	var ticks: int = _run(simulation, 6000, "honderd units")
	var average: float = (Time.get_ticks_usec() - started) / 1000.0 / maxi(ticks, 1)
	print("  METING 100 units: %d tikken, gemiddeld %.2f ms per tik" % [ticks, average])
	for unit: Unit in west:
		check(unit.movement.cell.x > 40, "west bleef achter: %s" % unit.movement.cell)
	for unit: Unit in east:
		check(unit.movement.cell.x < 32, "oost bleef achter: %s" % unit.movement.cell)


## Draait tot iedereen stilstaat en bewaakt dat cellen nooit dubbel bezet zijn.
func _run(simulation: Simulation, max_ticks: int, label: String) -> int:
	for tick: int in range(max_ticks):
		if simulation.is_everyone_idle():
			return tick
		simulation.tick()
		var claimed: Dictionary[Vector2i, bool] = {}
		for unit: Unit in simulation.units:
			var cell: Vector2i = unit.movement.get_upcoming_cell()
			if claimed.has(cell) or not simulation.map.is_walkable(cell, unit.is_on_foot()):
				check(false, "%s: cel %s dubbel bezet of geblokkeerd, tik %d" % [label, cell, tick])
				return tick
			claimed[cell] = true
	var stuck: int = 0
	var example: String = ""
	for unit: Unit in simulation.units:
		if not unit.movement.is_idle():
			stuck += 1
			example = "%s naar %s" % [unit.movement.cell, unit.movement.target]
	check(false, "%s: %d units niet aangekomen, bijvoorbeeld %s" % [label, stuck, example])
	return max_ticks


func _order(simulation: Simulation, units: Array[Unit], goal: Vector2i) -> void:
	simulation.execute(MoveCommand.new(units, goal))


func _add(simulation: Simulation, type: UnitType, cell: Vector2i) -> Unit:
	var unit: Unit = Unit.new(type, cell, Vector2.RIGHT)
	check(simulation.add_unit(unit), "geen plaats op %s" % cell)
	return unit


func _add_block(simulation: Simulation, area: Rect2i) -> Array[Unit]:
	var units: Array[Unit] = []
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var is_tank: bool = (x + y) % 3 == 0
			var type: UnitType = TestScenario.SHERMAN if is_tank else TestScenario.RIFLEMAN
			units.append(_add(simulation, type, Vector2i(x, y)))
	return units


func _open_map(size: Vector2i) -> MapData:
	return MapData.new(size, load(CATALOG_PATH))


func _test_map() -> MapData:
	var map: MapData = TestMapBuilder.build(load(CATALOG_PATH))
	for obstacle: Obstacle in TestScenario.new().create_obstacles():
		map.add_obstacle(obstacle)
	return map
