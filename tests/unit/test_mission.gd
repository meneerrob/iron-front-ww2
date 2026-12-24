extends "res://tests/test_case.gd"

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY


func test_everything_fits_on_the_maps() -> void:
	for scenario: CountryScenario in _create_scenarios():
		var label: String = scenario.get_map_path()
		var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
		check_equal(simulation.map.obstacles.size(), scenario.create_obstacles().size(), label)
		check_equal(simulation.supply_points.size(), scenario.create_supply_points().size(), label)
		check_equal(simulation.units.size(), scenario.create_units().size(), label)
		var buildings: int = 0
		for state: TeamState in simulation.teams.values():
			buildings += state.buildings.size()
		check_equal(buildings, scenario.create_buildings().size(), label)
		check(simulation.map.size.x >= 90, "%s is te klein" % label)
		check_equal(scenario.get_paint().size(), 3, "%s heeft grondverf" % label)


func test_scenery_matches_the_terrain() -> void:
	for scenario: CountryScenario in _create_scenarios():
		var map: MapData = scenario.create_map(load(CATALOG_PATH))
		for obstacle: Obstacle in scenario.create_scenery():
			if not obstacle.type.strip_depths.is_empty():
				_check_hill(map, obstacle)
				continue
			for cell: Vector2i in MapData.cells_in(obstacle.get_area()):
				if obstacle.type.is_flat:
					check(map.is_walkable(cell), "brug onbegaanbaar op %s" % cell)
				else:
					check_equal(map.get_terrain_id(cell), TerrainCatalog.Id.CLIFF, "klif %s" % cell)


## Een heuvel vult zijn voetafdruk niet helemaal. Elke strook moet sorteren op het
## midden van de geblokkeerde cellen die erin liggen.
func _check_hill(map: MapData, obstacle: Obstacle) -> void:
	if obstacle.get_area().end.y > map.size.y:
		return # De rotskust loopt door buiten de kaart.
	var size: Vector2i = obstacle.type.footprint
	check_equal(obstacle.type.strip_depths.size(), DepthStrips.count(size), "stroken")
	for strip: int in range(DepthStrips.count(size)):
		var back: int = 1000
		var front: int = -1000
		for offset: Vector2i in MapData.cells_in(Rect2i(Vector2i.ZERO, size)):
			var column: int = offset.x - offset.y + size.y
			var cell: Vector2i = obstacle.cell + offset
			if column < strip or column > strip + 1 or not map.is_in_bounds(cell):
				continue
			if map.get_terrain_id(cell) == TerrainCatalog.Id.CLIFF:
				back = mini(back, offset.x + offset.y)
				front = maxi(front, offset.x + offset.y + 2)
		if front > 0:
			var expected: float = (back + front) * IsoMath.HALF_TILE.y * 0.5
			check_equal(obstacle.type.strip_depths[strip], expected, "heuvel op %s" % obstacle.cell)


## Alles wat bereikbaar moet zijn, ligt aan dezelfde route.
func test_every_place_can_be_reached() -> void:
	for scenario: CountryScenario in _create_scenarios():
		var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
		var finder: PathFinder = PathFinder.new(simulation.map)
		var start: Vector2i = scenario.layout.get_yard("player") + Vector2i(4, 4)
		var goals: Array[Vector2i] = [scenario.layout.get_yard("enemy") + Vector2i(-2, 1)]
		for point: SupplyPoint in simulation.supply_points:
			goals.append(point.cell + Vector2i(-1, 0))
		for goal: Vector2i in goals:
			var path: Array[Vector2i] = finder.find_path(start, goal)
			check(not path.is_empty() and path[-1] == goal, "geen route naar %s" % goal)


func test_objectives_are_reached_in_order() -> void:
	var simulation: Simulation = _create()
	var scenario: FirstStrikeScenario = FirstStrikeScenario.new()
	var objectives: Array[Objective] = scenario.create_objectives()
	check_equal(_update(objectives, simulation), 0, "nog niets gehaald")
	var depot: BuildingType = load("res://data/buildings/supply_depot.tres")
	var barracks: BuildingType = load("res://data/buildings/barracks.tres")
	check(simulation.add_building(Building.new(depot, Vector2i(12, 84))), "depot past")
	check(simulation.add_building(Building.new(barracks, Vector2i(18, 91))), "kazerne past")
	check_equal(_update(objectives, simulation), 1, "basis gebouwd")
	check_equal(_update(objectives, simulation), 0, "wordt één keer gemeld")
	for building: Building in simulation.teams[ENEMY].buildings:
		if scenario.get_bridge_guns().has(building.cell):
			building.combat.health = 0.0
	simulation.tick()
	check_equal(_update(objectives, simulation), 1, "brug veroverd")
	for building: Building in simulation.teams[ENEMY].buildings:
		building.combat.health = 0.0
	simulation.tick()
	check_equal(_update(objectives, simulation), 1, "vijand verslagen")


func test_enemy_builds_and_attacks_on_the_mission_map() -> void:
	var simulation: Simulation = _create()
	var ai: AiPlayer = AiPlayer.new(simulation, ENEMY, FirstStrikeScenario.ENEMY_PROFILE)
	var hits: Array[Entity] = []
	simulation.combat.entity_damaged.connect(
		func(victim: Entity) -> void:
			if victim.team == PLAYER:
				hits.append(victim)
	)
	for i: int in range(20 * 290):
		simulation.tick()
		ai.tick()
	check(hits.is_empty(), "rustig begin")
	check(simulation.teams[ENEMY].get_producer(ProductType.Category.VEHICLE) != null, "fabriek")
	for i: int in range(20 * 150):
		simulation.tick()
		ai.tick()
	check(not hits.is_empty(), "aanval bereikt de speler")


func test_minimap_converts_back_and_forth() -> void:
	var camera: RtsCamera = RtsCamera.new()
	var minimap: Minimap = Minimap.new()
	minimap.setup(_create(), camera)
	for cell: Vector2 in [Vector2(0, 0), Vector2(103, 0), Vector2(0, 103), Vector2(103, 103)]:
		var at: Vector2 = minimap.to_minimap(cell)
		check(Rect2(Vector2.ZERO, Minimap.SIZE).has_point(at), "%s valt buiten de minimap" % cell)
		check(minimap.to_cell(at).distance_to(cell) < 0.01, "heen en terug voor %s" % cell)
	minimap.free()
	camera.free()


func test_selection_summary() -> void:
	var units: Array[Unit] = []
	for type: UnitType in [TestScenario.SHERMAN, TestScenario.RIFLEMAN, TestScenario.SHERMAN]:
		units.append(Unit.new(type, Vector2(3, 3), Vector2.RIGHT))
	var counts: Dictionary[UnitType, int] = SelectionPanel.count_types(units)
	check_equal(counts[TestScenario.SHERMAN], 2, "twee tanks")
	units[0].combat.health = 99.4
	check(SelectionPanel.describe(units[0]).begins_with("Conditie 100 / 320"), "conditie afgerond")


func test_settings_survive_bad_input() -> void:
	var broken: Dictionary[String, Variant] = GameSettings.parse("{kapot")
	check_equal(broken["effects_volume"], 0.8, "standaard bij onleesbaar bestand")
	var values: Dictionary[String, Variant] = GameSettings.parse(
		'{"effects_volume": 7, "music_volume": "hard", "is_fullscreen": true, "extra": 1}'
	)
	check_equal(values["effects_volume"], 1.0, "volume begrensd")
	check_equal(values["music_volume"], 0.6, "verkeerd type genegeerd")
	check_equal(values["is_fullscreen"], true, "schermvullend")
	check(not values.has("extra"), "onbekende sleutel genegeerd")


func test_every_weapon_has_a_sound() -> void:
	for file_name: String in DirAccess.get_files_at("res://data/weapons"):
		var weapon: WeaponType = load("res://data/weapons/" + file_name)
		check(not weapon.sounds.is_empty(), "%s is stil" % weapon.display_name)
	check(BattleSound.get_engine_volume(0) < -50.0, "geen motor zonder voertuigen")
	check(BattleSound.get_engine_volume(8) > BattleSound.get_engine_volume(1), "meer is harder")


func _create_scenarios() -> Array[CountryScenario]:
	return [FirstStrikeScenario.new(), SkirmishScenario.new(), BridgeheadScenario.new()]


func _create() -> Simulation:
	return ScenarioLoader.create_simulation(FirstStrikeScenario.new(), load(CATALOG_PATH))


func _update(objectives: Array[Objective], simulation: Simulation) -> int:
	var reached: int = 0
	for objective: Objective in objectives:
		reached += 1 if objective.update(simulation) else 0
	return reached
