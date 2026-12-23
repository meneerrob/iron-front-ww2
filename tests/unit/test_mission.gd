extends "res://tests/test_case.gd"

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY


func test_everything_fits_on_the_mission_map() -> void:
	var scenario: FirstStrikeScenario = FirstStrikeScenario.new()
	var simulation: Simulation = _create()
	check_equal(simulation.map.obstacles.size(), scenario.create_obstacles().size(), "obstakels")
	check_equal(simulation.supply_points.size(), scenario.create_supply_points().size(), "voorraden")
	check_equal(simulation.units.size(), scenario.create_units().size(), "units")
	var buildings: int = 0
	for state: TeamState in simulation.teams.values():
		buildings += state.buildings.size()
	check_equal(buildings, scenario.create_buildings().size(), "gebouwen")
	check(simulation.map.obstacles.size() > 60, "bos: %d" % simulation.map.obstacles.size())


func test_mission_scenery_matches_the_terrain() -> void:
	var map: MapData = FirstStrikeMap.build(load(CATALOG_PATH))
	for obstacle: Obstacle in FirstStrikeMap.create_scenery():
		for cell: Vector2i in MapData.cells_in(obstacle.get_area()):
			if obstacle.type.is_flat:
				check(map.is_walkable(cell), "brug onbegaanbaar op %s" % cell)
			else:
				check_equal(map.get_terrain_id(cell), TerrainCatalog.Id.CLIFF, "klif op %s" % cell)


## Alles wat bereikbaar moet zijn, ligt aan dezelfde route.
func test_every_place_can_be_reached() -> void:
	var simulation: Simulation = _create()
	var finder: PathFinder = PathFinder.new(simulation.map)
	var start: Vector2i = Vector2i(18, 56)
	for goal: Vector2i in [
		Vector2i(9, 60), Vector2i(21, 36), Vector2i(11, 22), Vector2i(62, 8), Vector2i(58, 59),
		Vector2i(57, 15), Vector2i(45, 46), Vector2i(48, 18),
	]:
		var path: Array[Vector2i] = finder.find_path(start, goal)
		check(not path.is_empty() and path[-1] == goal, "geen route naar %s" % goal)


func test_objectives_are_reached_in_order() -> void:
	var simulation: Simulation = _create()
	var objectives: Array[Objective] = FirstStrikeScenario.new().create_objectives()
	check_equal(_update(objectives, simulation), 0, "nog niets gehaald")
	var depot: BuildingType = load("res://data/buildings/supply_depot.tres")
	var barracks: BuildingType = load("res://data/buildings/barracks.tres")
	check(simulation.add_building(Building.new(depot, Vector2i(8, 53))), "depot past")
	check(simulation.add_building(Building.new(barracks, Vector2i(8, 57))), "kazerne past")
	check_equal(_update(objectives, simulation), 1, "basis gebouwd")
	check_equal(_update(objectives, simulation), 0, "wordt één keer gemeld")
	for building: Building in simulation.teams[ENEMY].buildings:
		if FirstStrikeScenario.BRIDGE_GUNS.has(building.cell):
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
	for cell: Vector2 in [Vector2(0, 0), Vector2(71, 0), Vector2(0, 71), Vector2(71, 71)]:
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


func _create() -> Simulation:
	return ScenarioLoader.create_simulation(FirstStrikeScenario.new(), load(CATALOG_PATH))


func _update(objectives: Array[Objective], simulation: Simulation) -> int:
	var reached: int = 0
	for objective: Objective in objectives:
		reached += 1 if objective.update(simulation) else 0
	return reached
