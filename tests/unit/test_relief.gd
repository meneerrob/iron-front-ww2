extends "res://tests/test_case.gd"
## Heuvels: hoogte, klikken, klimmen, schieten en bouwen.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const SHERMAN: UnitType = TestScenario.SHERMAN
const GERMAN: UnitType = TestScenario.GERMAN
const MORTAR: UnitType = preload("res://data/units/mortar_infantry.tres")
const HOUSE: ObstacleType = preload("res://data/obstacles/house.tres")
const PLANT: BuildingType = preload("res://data/buildings/power_plant.tres")
const SIZE: Vector2i = Vector2i(40, 24)
## De top van de proefheuvel, en hoe ver hij naar links en rechts uitloopt.
const TOP: Vector2i = Vector2i(20, 12)
const HEIGHT: float = 3.0
const REACH: float = 8.0


func test_height_follows_the_file() -> void:
	var relief: Relief = _create_relief()
	check(absf(relief.get_height(TOP) - HEIGHT) < 0.1, "top: %f" % relief.get_height(TOP))
	check(absf(relief.get_height(Vector2(16, 12)) - HEIGHT * 0.5) < 0.05, "halverwege")
	check_equal(relief.get_height(Vector2(5, 12)), 0.0, "vlak")
	check(absf(relief.get_slope(Vector2(16, 12)).x - HEIGHT / REACH) < 0.02, "helling")
	check(relief.get_height(Vector2(-3, 4)) == relief.get_height(Vector2(2, 4)), "spiegelbeeld")


func test_every_point_on_screen_is_one_cell() -> void:
	var scenario: SkirmishHillsScenario = SkirmishHillsScenario.new()
	var map: MapData = scenario.create_map(load(CATALOG_PATH) as TerrainCatalog)
	check(map.relief != null, "kaart heeft heuvels")
	check(map.relief.highest > 3.0, "echte heuvels: %f" % map.relief.highest)
	IsoMath.relief = map.relief
	var wrong: int = 0
	for cell: Vector2i in MapData.cells_in(Rect2i(Vector2i.ZERO, map.size)):
		var point: Vector2 = IsoMath.ground_to_screen(cell)
		if IsoMath.screen_to_ground(point).distance_to(cell) > 0.1:
			wrong += 1
		if IsoMath.screen_to_ground_id(point) != cell:
			wrong += 1
	IsoMath.relief = null
	check_equal(wrong, 0, "klikken raakt de cel die je ziet")


func test_a_hill_stops_shots_but_not_shells() -> void:
	var simulation: Simulation = _create()
	var ours: Unit = _add(simulation, SHERMAN, Vector2i(17, 12), PLAYER)
	var theirs: Unit = _add(simulation, GERMAN, Vector2i(23, 12), ENEMY)
	var line: LineOfFire = simulation.combat.line_of_fire
	check(not line.is_clear(ours, theirs), "heuvel ertussen")
	check(not line.is_clear(theirs, ours), "ook andersom")
	var mortar: Unit = _add(simulation, MORTAR, Vector2i(16, 10), PLAYER)
	check(line.is_clear(mortar, theirs), "mortier gaat eroverheen")
	var on_top: Unit = _add(simulation, SHERMAN, TOP, PLAYER)
	check(line.is_clear(on_top, theirs), "van de top naar beneden")
	check(line.is_clear(theirs, on_top), "van beneden naar de top")


func test_a_tank_drives_over_the_hill_to_its_target() -> void:
	var simulation: Simulation = _create()
	var ours: Unit = _add(simulation, SHERMAN, Vector2i(15, 12), PLAYER)
	var theirs: Unit = _add(simulation, GERMAN, Vector2i(24, 12), ENEMY)
	theirs.combat.reload_left = 9999.0
	theirs.is_holding = true
	simulation.execute(AttackCommand.new([ours], theirs))
	for i: int in range(900):
		simulation.tick()
	check(theirs.combat.is_dead(), "doel achter de heuvel uitgeschakeld")


func test_high_ground_gives_one_more_cell() -> void:
	for is_high: bool in [true, false]:
		var simulation: Simulation = _create()
		var place: Vector2i = TOP if is_high else Vector2i(3, 3)
		var ours: Unit = _add(simulation, SHERMAN, place, PLAYER)
		var distance: int = ceili(SHERMAN.weapon.attack_range)
		var theirs: Unit = _add(simulation, GERMAN, place + Vector2i(distance, 0), ENEMY)
		theirs.combat.reload_left = 9999.0
		theirs.is_holding = true
		ours.is_holding = true
		for i: int in range(200):
			simulation.tick()
		check_equal(theirs.combat.health < GERMAN.max_health, is_high, "geraakt: %s" % is_high)


func test_climbing_is_a_quarter_slower() -> void:
	var up: int = _drive(Vector2i(12, 12), TOP)
	var down: int = _drive(TOP, Vector2i(28, 12))
	var flat: int = _drive(Vector2i(2, 2), Vector2i(10, 2))
	check(absf(up / float(flat) - 4.0 / 3.0) < 0.08, "omhoog %d, vlak %d" % [up, flat])
	check(absf(down / float(flat) - 1.0) < 0.05, "omlaag %d, vlak %d" % [down, flat])


func test_buildings_need_level_ground() -> void:
	var map: MapData = _create().map
	check(map.is_level(Rect2i(Vector2i(2, 2), PLANT.footprint)), "vlak")
	check(not map.is_level(Rect2i(Vector2i(14, 12), PLANT.footprint)), "helling")


func test_houses_in_the_valley_do_not_stop_shots_from_the_top() -> void:
	var simulation: Simulation = _create()
	check(simulation.map.add_obstacle(Obstacle.new(HOUSE, Vector2i(21, 11))), "huis")
	var line: LineOfFire = simulation.combat.line_of_fire
	check(line.get_blocked_length(Vector2(20, 12), Vector2(28, 12)) > 0.5, "vlak bij de top wel")
	simulation = _create()
	check(simulation.map.add_obstacle(Obstacle.new(HOUSE, Vector2i(27, 11))), "huis")
	line = simulation.combat.line_of_fire
	check_equal(line.get_blocked_length(Vector2(20, 12), Vector2(33, 12)), 0.0, "van de top wel")
	check(line.get_blocked_length(Vector2(26, 12), Vector2(33, 12)) > 0.5, "vanuit het dal niet")


func test_rock_hills_stop_shots() -> void:
	var scenario: SkirmishRiverScenario = SkirmishRiverScenario.new()
	var map: MapData = scenario.create_map(load(CATALOG_PATH) as TerrainCatalog)
	var line: LineOfFire = LineOfFire.new(map)
	var rocks: int = 0
	for hill: Obstacle in scenario.create_scenery():
		if not hill.type.blocks_fire:
			continue
		var area: Rect2 = Rect2(hill.get_area())
		var middle: float = area.get_center().y
		rocks += 1
		check(
			line.get_blocked_length(
				Vector2(area.position.x - 1.0, middle), Vector2(area.end.x + 1.0, middle)
			) > 2.0,
			"dwars door de rots"
		)
	check(rocks > 3, "rotsheuvels: %d" % rocks)


func test_computer_waits_on_a_hilltop() -> void:
	var simulation: Simulation = _create()
	var planner: HillPlanner = HillPlanner.new(simulation, ENEMY)
	var idle: Array[Unit] = []
	for i: int in range(6):
		idle.append(_add(simulation, GERMAN, Vector2i(33, 6 + i), ENEMY))
	check(simulation.map.relief.get_height(planner.find_top(Vector2i(33, 12))) > 2.5, "top gevonden")
	check_equal(planner.think(idle, Vector2i(33, 12)).size(), 2, "een op de drie")
	simulation.map.relief = null
	check(planner.think(idle, Vector2i(33, 12)).is_empty(), "niets op een vlakke kaart")


func _drive(from: Vector2i, to: Vector2i) -> int:
	var simulation: Simulation = _create()
	var unit: Unit = _add(simulation, SHERMAN, from, PLAYER)
	unit.facing = Vector2.RIGHT
	simulation.execute(MoveCommand.new([unit], to))
	for i: int in range(2000):
		simulation.tick()
		if unit.position.distance_to(to) < 0.05:
			return i
	return -1


## Een rug van achter naar voren over de hele kaart, met een rechte helling aan beide kanten.
static func _create_relief() -> Relief:
	var image: Image = Image.create_empty(
		SIZE.x * Relief.SAMPLES, SIZE.y * Relief.SAMPLES, false, Image.FORMAT_RF
	)
	for x: int in range(image.get_width()):
		var at: float = (x + 0.5) / Relief.SAMPLES - 0.5
		var height: float = HEIGHT * maxf(0.0, 1.0 - absf(at - TOP.x) / REACH)
		for y: int in range(image.get_height()):
			image.set_pixel(x, y, Color(height, 0.0, 0.0))
	var relief: Relief = Relief.new()
	relief.set_heights(SIZE, image)
	return relief


func _create() -> Simulation:
	var map: MapData = MapData.new(SIZE, load(CATALOG_PATH) as TerrainCatalog)
	map.relief = _create_relief()
	return Simulation.new(map)


func _add(simulation: Simulation, type: UnitType, cell: Vector2i, team: Entity.Team) -> Unit:
	var unit: Unit = Unit.new(type, cell, Vector2.RIGHT, team)
	check(simulation.add_unit(unit), "past op %s" % cell)
	return unit
