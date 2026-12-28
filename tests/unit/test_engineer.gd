extends "res://tests/test_case.gd"
## De engineer en de pionier: repareren, vrijspelen, landen en meerijden met de vijand.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const ENGINEER: UnitType = preload("res://data/units/engineer.tres")
const PIONEER: UnitType = preload("res://data/units/german_engineer.tres")
const PROFILE: AiProfile = preload("res://data/ai/medium.tres")
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY

var _simulation: Simulation = Simulation.new(MapData.new(Vector2i(50, 50), load(CATALOG_PATH)))


func test_repairs_vehicles_but_not_soldiers() -> void:
	var engineer: Unit = _add(ENGINEER, Vector2i(5, 5))
	var tank: Unit = _add(TestScenario.SHERMAN, Vector2i(12, 5))
	var soldier: Unit = _add(TestScenario.RIFLEMAN, Vector2i(5, 7))
	tank.combat.health = 100.0
	soldier.combat.health = 10.0
	_run(20 * 45)
	check_equal(tank.combat.health, tank.get_max_health(), "tank is weer heel")
	check(engineer.position.distance_to(tank.position) <= HealSystem.HEAL_RANGE, "liep erheen")
	check_equal(soldier.combat.health, 10.0, "een gewonde hoort bij de hospik")
	check(engineer.patient == null, "klaar met werken")


func test_leaves_enemy_vehicles_alone() -> void:
	_add(ENGINEER, Vector2i(5, 5))
	var truck: Unit = _add(load("res://data/units/german_truck.tres"), Vector2i(7, 5), ENEMY)
	truck.combat.health = 50.0
	_run(100)
	check_equal(truck.combat.health, 50.0, "niet van ons")


func test_one_engineer_per_vehicle() -> void:
	var tank: Unit = _add(TestScenario.SHERMAN, Vector2i(10, 10))
	tank.combat.health = 100.0
	for i: int in range(3):
		_add(ENGINEER, Vector2i(9 + i, 11))
	_run(100)
	check(absf(tank.combat.health - 100.0 - ENGINEER.repair_rate * 5.0) < 2.0, "niet drie keer zo snel")
	var other: Unit = _add(TestScenario.SHERMAN, Vector2i(12, 10))
	other.combat.health = 100.0
	_run(100)
	check(other.combat.health > 130.0, "de tweede helpt de andere tank")


func test_obeys_orders_first() -> void:
	var engineer: Unit = _add(ENGINEER, Vector2i(5, 5))
	var tank: Unit = _add(TestScenario.SHERMAN, Vector2i(11, 5))
	tank.combat.health = 100.0
	_simulation.execute(StopCommand.new([engineer] as Array[Unit], true))
	_run(60)
	check_equal(engineer.get_cell(), Vector2i(5, 5), "houdt positie")
	_simulation.execute(AttackMoveCommand.new([engineer] as Array[Unit], Vector2i(30, 30)))
	_run(20 * 20)
	check(engineer.position.distance_to(Vector2(30, 30)) < 2.0, "rukt mee op")


func test_the_engineering_centre_unlocks_him() -> void:
	_simulation.teams[PLAYER].credits = 5000
	for place: Array in [
		["construction_yard", 2], ["barracks", 8], ["war_factory", 14], ["ammunition_depot", 20],
	]:
		_build(place[0], Vector2i(place[1], 2))
	check(not _simulation.production.is_unlocked(PLAYER, ENGINEER), "nog op slot")
	_build("engineering_centre", Vector2i(26, 2))
	check(_simulation.production.is_unlocked(PLAYER, ENGINEER), "met het gebouw wel")
	check(_simulation.production.enqueue(PLAYER, ENGINEER), "te bestellen")


func test_missions_offer_him_from_the_forest_on() -> void:
	for scenario: Scenario in [
		ForestScenario.new(), StationScenario.new(),
		AirfieldScenario.new(), CastleScenario.new(), FirstStrikeScenario.new(), SkirmishScenario.new(),
	]:
		for file_name: String in ["engineering_centre", "engineer"]:
			check(not scenario.get_later_products().has(file_name), "%s te bouwen" % file_name)
			check(scenario.get_available_products().is_empty(), "geen beperkt menu")
	for file_name: String in ["engineering_centre", "engineer"]:
		for earlier: Scenario in [
			BridgeheadScenario.new(), VillageScenario.new(), LastStandScenario.new()
		]:
			check(earlier.get_later_products().has(file_name), "nog niet: %s" % earlier.get_title())


func test_he_lands_on_the_beach() -> void:
	var scenario: BeachScenario = BeachScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	check(simulation.landing.crafts.any(
		func(craft: LandingCraft) -> bool: return craft.cargo.has(ENGINEER)
	), "aan boord van een landingsboot")
	for i: int in range(20 * 20):
		simulation.tick()
	check(simulation.get_team_units(PLAYER).any(
		func(unit: Unit) -> bool: return unit.type == ENGINEER
	), "aan land")


func test_enemy_tanks_bring_one_in_place_of_a_soldier() -> void:
	var sizes: Array[int] = []
	for level: Difficulty.Level in Difficulty.NAMES:
		var scenario: VillageScenario = VillageScenario.new()
		scenario.difficulty = level
		var most: int = 0
		for i: int in range(VillageScenario.RAIDS):
			var types: Array[UnitType] = scenario.get_raid_types(i)
			var has_tanks: bool = types.has(VillageScenario.PANZER)
			var expected: int = 1 if has_tanks and level != Difficulty.Level.EASY else 0
			check_equal(types.count(PIONEER), expected, Difficulty.NAMES[level])
			most = maxi(most, types.size())
		sizes.append(most)
	check(sizes[0] < sizes[1] and sizes[1] <= sizes[2], "op Makkelijk de kleinste aanvallen")


func test_the_computer_trains_a_few() -> void:
	for level: Difficulty.Level in Difficulty.NAMES:
		check_equal(
			Difficulty.adjust(PROFILE, level).max_engineers, 1 + int(level), Difficulty.NAMES[level]
		)
	var simulation: Simulation = ScenarioLoader.create_simulation(
		BaseScenario.new(), load(CATALOG_PATH)
	)
	var profile: AiProfile = PROFILE.duplicate()
	profile.howitzer_seconds = 240.0
	var ai: AiPlayer = AiPlayer.new(simulation, ENEMY, profile)
	var most: int = 0
	for i: int in range(20 * 600):
		simulation.teams[ENEMY].credits = maxi(simulation.teams[ENEMY].credits, 2500)
		simulation.tick()
		ai.tick()
		most = maxi(most, simulation.get_team_units(ENEMY).filter(
			func(unit: Unit) -> bool: return unit.type == PIONEER
		).size())
	check(most > 0, "pionier getraind")
	check(most <= profile.max_engineers, "nooit meer dan %d" % profile.max_engineers)


func _add(type: UnitType, cell: Vector2i, team: Entity.Team = PLAYER) -> Unit:
	var unit: Unit = Unit.new(type, cell, Vector2.RIGHT, team)
	check(_simulation.add_unit(unit), "unit past")
	return unit


func _build(file_name: String, cell: Vector2i) -> void:
	var type: BuildingType = load("res://data/buildings/%s.tres" % file_name)
	check(_simulation.add_building(Building.new(type, cell, PLAYER)), "%s past" % file_name)


func _run(ticks: int) -> void:
	for i: int in range(ticks):
		_simulation.tick()
