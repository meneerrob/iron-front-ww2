extends "res://tests/test_case.gd"
## Huizen op de kaart die beschadigd en verwoest kunnen worden, en het munitiedepot.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const HOUSE: ObstacleType = preload("res://data/obstacles/stone_house_1.tres")
const TREE: ObstacleType = preload("res://data/obstacles/tree_0.tres")
const MORTAR: UnitType = preload("res://data/units/mortar_infantry.tres")
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY


func test_units_ignore_houses_until_ordered() -> void:
	var simulation: Simulation = _create()
	var house: Obstacle = _add_house(simulation)
	var tank: Unit = _add_unit(simulation, TestScenario.SHERMAN, Vector2(6, 11))
	_advance(simulation, 100)
	check_equal(house.combat.health, house.get_max_health(), "blijft heel")
	check(not house.is_enemy_of(tank), "een huis is geen vijand")
	simulation.execute(AttackCommand.new([tank], house))
	_advance(simulation, 100)
	check(house.combat.health < house.get_max_health(), "schade op bevel")
	check(simulation.map.get_occupant(house.cell) == house, "staat er nog")


func test_a_ruined_house_can_be_crossed() -> void:
	var simulation: Simulation = _create()
	var house: Obstacle = _add_house(simulation)
	var tank: Unit = _add_unit(simulation, TestScenario.SHERMAN, Vector2(6, 11))
	var gone: Array[Obstacle] = []
	simulation.obstacle_destroyed.connect(gone.append)
	house.combat.health = 20.0
	simulation.execute(AttackCommand.new([tank], house))
	_advance(simulation, 200)
	check_equal(gone, [house] as Array[Obstacle], "één keer gemeld")
	check(simulation.map.is_area_walkable(house.get_area()), "puin is begaanbaar")
	simulation.execute(MoveCommand.new([tank], house.cell))
	_advance(simulation, 300)
	check_equal(tank.get_cell(), house.cell, "tank rijdt over het puin")


func test_shells_nearby_damage_houses_but_not_trees() -> void:
	var simulation: Simulation = _create()
	var house: Obstacle = _add_house(simulation)
	var tree: Obstacle = Obstacle.new(TREE, Vector2i(14, 13))
	simulation.map.add_obstacle(tree)
	check(not tree.is_destructible(), "bomen blijven staan")
	simulation.bombard(ENEMY, Vector2(13, 12), 0.5, 3, 1.0)
	_advance(simulation, 100)
	check(house.combat.health < house.get_max_health(), "huis is geraakt")
	check(simulation.map.get_occupant(tree.cell) == tree, "boom staat nog")


func test_damage_survives_saving() -> void:
	var scenario: VillageScenario = VillageScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var houses: Array[Obstacle] = simulation.map.obstacles.filter(
		func(obstacle: Obstacle) -> bool: return obstacle.type.rubble_texture != null
	)
	check(houses.size() > 20, "genoeg huizen: %d" % houses.size())
	houses[0].combat.health = 100.0
	simulation.units[0].combat.target = houses[0]
	simulation.bombard(ENEMY, houses[1].position, 1.0, 30, 2.0)
	_advance(simulation, 40)
	var state: Dictionary = SaveGames.decode(
		SaveGames.encode(SimulationWriter.new(simulation).write())
	)
	var copy: Simulation = SimulationReader.new(state).create_simulation(
		scenario, load(CATALOG_PATH)
	)
	check(SimulationWriter.new(copy).write() == state, "gelijk na laden, met granaten onderweg")
	_advance(simulation, 200)
	_advance(copy, 200)
	check(houses[1].combat.is_dead(), "tweede huis is verwoest")
	check(
		SimulationWriter.new(copy).write() == SimulationWriter.new(simulation).write(),
		"en verloopt daarna hetzelfde"
	)


func test_every_house_leaves_rubble() -> void:
	for file_name: String in DirAccess.get_files_at("res://data/obstacles"):
		var type: ObstacleType = load("res://data/obstacles/" + file_name.trim_suffix(".remap"))
		var is_house: bool = type.footprint.x * type.footprint.y >= 4 and type.max_health >= 400.0
		if is_house:
			check(type.rubble_texture != null, "%s laat puin achter" % file_name)


func test_ammunition_depot_unlocks_heavy_weapons() -> void:
	var simulation: Simulation = _create()
	simulation.teams[PLAYER].credits = 5000
	for file_name: String in ["construction_yard", "power_plant", "barracks", "war_factory"]:
		var type: BuildingType = load("res://data/buildings/%s.tres" % file_name)
		var cell: Vector2i = Vector2i(2 + 5 * simulation.teams[PLAYER].buildings.size(), 2)
		check(simulation.add_building(Building.new(type, cell)), file_name)
	for type: UnitType in [MORTAR, TestScenario.SHERMAN]:
		check(not simulation.production.is_unlocked(PLAYER, type), "%s nog niet" % type.display_name)
	var depot: Building = Building.new(
		load("res://data/buildings/ammunition_depot.tres"), Vector2i(2, 20)
	)
	simulation.add_building(depot)
	for type: UnitType in [MORTAR, TestScenario.SHERMAN]:
		check(simulation.production.is_unlocked(PLAYER, type), "%s nu wel" % type.display_name)
	depot.combat.health = 0.0
	simulation.tick()
	check(not simulation.production.is_unlocked(PLAYER, MORTAR), "depot weg, mortier weg")


func test_computer_builds_an_ammunition_depot() -> void:
	for file_name: String in ["medium", "first_strike", "bridgehead"]:
		var profile: AiProfile = load("res://data/ai/%s.tres" % file_name)
		var has_depot: bool = profile.build_order.any(
			func(type: BuildingType) -> bool: return type.resource_path.contains("ammunition")
		)
		check(has_depot, "%s bouwt een munitiedepot" % file_name)


func _create() -> Simulation:
	return Simulation.new(MapData.new(Vector2i(30, 30), load(CATALOG_PATH)))


func _add_house(simulation: Simulation) -> Obstacle:
	var house: Obstacle = Obstacle.new(HOUSE, Vector2i(11, 11))
	check(simulation.map.add_obstacle(house), "huis past")
	return house


func _add_unit(simulation: Simulation, type: UnitType, at: Vector2) -> Unit:
	var unit: Unit = Unit.new(type, at, Vector2.RIGHT, PLAYER)
	check(simulation.add_unit(unit), "unit past")
	return unit


func _advance(simulation: Simulation, ticks: int) -> void:
	for i: int in range(ticks):
		simulation.tick()
