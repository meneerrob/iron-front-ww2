extends "res://tests/test_case.gd"
## De M12 GMC en de Hummel, en het Engineering Centre dat ze vrijgeeft.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const M12: UnitType = preload("res://data/units/m12_gmc.tres")
const HUMMEL: UnitType = preload("res://data/units/hummel.tres")
const CENTRE: BuildingType = preload("res://data/buildings/engineering_centre.tres")
const GERMAN_CENTRE: BuildingType = preload("res://data/buildings/german_engineering_centre.tres")
const PROFILE: AiProfile = preload("res://data/ai/medium.tres")
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY

var _simulation: Simulation = Simulation.new(MapData.new(Vector2i(50, 50), load(CATALOG_PATH)))
var _shots: int = 0


func test_both_sides_have_the_same_gun() -> void:
	for property: String in [
		"damage", "attack_range", "min_range", "reload_time", "projectile_speed", "splash_radius",
		"against_none", "against_light", "against_heavy", "against_building", "against_gun",
		"against_dug_in",
	]:
		check_equal(HUMMEL.weapon.get(property), M12.weapon.get(property), property)
	check_equal(HUMMEL.speed, M12.speed, "even snel")
	check_equal(M12.max_health, TestScenario.SHERMAN.max_health * 0.5, "half zo sterk als een M4")


func test_the_engineering_centre_unlocks_the_howitzer() -> void:
	_simulation.teams[PLAYER].credits = 5000
	_build("construction_yard", Vector2i(2, 2))
	_build("barracks", Vector2i(8, 2))
	var factory: Building = _build("war_factory", Vector2i(14, 2))
	check(not _simulation.production.is_unlocked(PLAYER, CENTRE), "eerst een munitiedepot")
	var depot: Building = _build("ammunition_depot", Vector2i(20, 2))
	check(_simulation.production.is_unlocked(PLAYER, CENTRE), "met fabriek en depot wel")
	check(not _simulation.production.is_unlocked(PLAYER, M12), "zonder gebouw geen M12")
	var centre: Building = _build("engineering_centre", Vector2i(26, 2))
	check(_simulation.production.is_unlocked(PLAYER, M12), "met gebouw wel")
	check(_simulation.production.enqueue(PLAYER, M12), "te bestellen")
	check_equal(_simulation.teams[PLAYER].credits, 5000 - 1400, "prijs betaald")
	centre.combat.health = 0.0
	_simulation.tick()
	check(not _simulation.production.is_unlocked(PLAYER, M12), "gebouw weg, geen nieuwe meer")
	check(not factory.combat.is_dead() and not depot.combat.is_dead(), "de rest staat er nog")


func test_turns_its_hull_before_firing() -> void:
	_count_shots()
	var howitzer: Unit = _add(M12, Vector2i(10, 25))
	var target: Unit = _add(TestScenario.GERMAN, Vector2i(2, 25), ENEMY)
	_simulation.execute(StopCommand.new([target], true))
	_run(20)
	check_equal(_shots, 0, "nog aan het draaien")
	check(howitzer.facing.angle_to(Vector2.LEFT) != 0.0, "draait geleidelijk")
	_run(80)
	check_equal(_shots, 1, "daarna het eerste schot")
	check(absf(howitzer.facing.angle_to(Vector2.LEFT)) < 0.2, "staat naar het doel")
	_run(140)
	check_equal(_shots, 1, "acht seconden herladen")
	_run(40)
	check(_shots == 2 or target.combat.is_dead(), "en opnieuw")


func test_does_not_fire_while_driving() -> void:
	_count_shots()
	var howitzer: Unit = _add(M12, Vector2i(10, 25))
	check(_simulation.add_building(
		Building.new(load("res://data/buildings/german_war_factory.tres"), Vector2i(20, 24), ENEMY)
	), "fabriek past")
	_simulation.execute(MoveCommand.new([howitzer], Vector2i(10, 35)))
	_run(60)
	check(not howitzer.movement.is_idle(), "onderweg")
	check_equal(_shots, 0, "schiet niet tijdens het rijden")


func test_is_helpless_up_close() -> void:
	_count_shots()
	_add(M12, Vector2i(10, 25))
	var enemy: Unit = _add(TestScenario.GERMAN, Vector2i(13, 25), ENEMY)
	_run(100)
	check_equal(_shots, 0, "te dichtbij")
	check(not enemy.combat.is_dead(), "vijand leeft nog")


func test_fires_over_buildings() -> void:
	_count_shots()
	_add(M12, Vector2i(10, 25), PLAYER)
	check(_simulation.add_building(
		Building.new(load("res://data/buildings/barracks.tres"), Vector2i(14, 24), PLAYER)
	), "kazerne past")
	var gun: Building = Building.new(
		load("res://data/buildings/german_gun.tres"), Vector2i(23, 25), ENEMY
	)
	check(_simulation.add_building(gun), "geschut past")
	_run(60)
	check_equal(_shots, 1, "schiet over de kazerne heen")
	_run(60)
	check(gun.combat.health < gun.type.max_health, "en raakt")


func test_hits_a_whole_group() -> void:
	_add(M12, Vector2i(10, 25))
	var group: Array[Unit] = []
	for i: int in range(4):
		group.append(_add(TestScenario.GERMAN, Vector2i(22 + i % 2, 25 + i / 2), ENEMY))
	_simulation.execute(StopCommand.new(group, true))
	_run(80)
	for unit: Unit in group:
		check(unit.combat.health < unit.type.max_health, "iedereen geraakt")


func test_only_free_battles_and_the_castle_offer_it() -> void:
	for scenario: Scenario in [
		SkirmishScenario.new(), SkirmishCoastScenario.new(), SkirmishRiverScenario.new(),
		FirstStrikeScenario.new(), CastleScenario.new(),
	]:
		for file_name: String in ["engineering_centre", "m12_gmc"]:
			check(not scenario.get_later_products().has(file_name), "%s te bouwen" % file_name)
	for scenario: Scenario in [
		BeachScenario.new(), BridgeheadScenario.new(), VillageScenario.new(),
		LastStandScenario.new(), ForestScenario.new(), StationScenario.new(),
		AirfieldScenario.new(),
	]:
		for file_name: String in ["engineering_centre", "m12_gmc"]:
			check(scenario.get_later_products().has(file_name), "%s nog niet" % file_name)


func test_the_computer_owns_a_few_later_on() -> void:
	for level: Difficulty.Level in Difficulty.NAMES:
		check_equal(
			Difficulty.adjust(PROFILE, level).max_howitzers, 1 + int(level), Difficulty.NAMES[level]
		)
	check(PROFILE.howitzer_seconds >= 600.0, "pas later in het gevecht")
	check(PROFILE.build_order.has(GERMAN_CENTRE), "bouwt het gebouw ervoor")


func test_the_computer_saves_up_for_its_howitzers() -> void:
	var simulation: Simulation = ScenarioLoader.create_simulation(
		BaseScenario.new(), load(CATALOG_PATH)
	)
	var profile: AiProfile = PROFILE.duplicate()
	profile.howitzer_seconds = 300.0
	var ai: AiPlayer = AiPlayer.new(simulation, ENEMY, profile)
	var added: Array[Unit] = []
	simulation.unit_added.connect(
		func(unit: Unit) -> void:
			if unit.type == HUMMEL:
				added.append(unit)
	)
	var most: int = 0
	for i: int in range(20 * 600):
		if i % 20 == 0:
			simulation.teams[ENEMY].credits += 25
		simulation.tick()
		ai.tick()
		if i == 20 * 300 - 1:
			check(added.is_empty(), "niet voor de afgesproken tijd")
		most = maxi(most, added.filter(
			func(unit: Unit) -> bool: return not unit.combat.is_dead()
		).size())
	check(most > 0, "Hummel gebouwd")
	check(most <= profile.max_howitzers, "nooit meer dan %d" % profile.max_howitzers)


func _count_shots() -> void:
	_simulation.combat.shot_fired.connect(
		func(shooter: Entity, _target: Entity) -> void:
			if shooter is Unit and (shooter as Unit).type == M12:
				_shots += 1
	)


func _build(file_name: String, cell: Vector2i) -> Building:
	var building: Building = Building.new(load("res://data/buildings/%s.tres" % file_name), cell)
	check(_simulation.add_building(building), "%s past" % file_name)
	return building


func _add(type: UnitType, cell: Vector2i, team: Entity.Team = PLAYER) -> Unit:
	var unit: Unit = Unit.new(type, Vector2(cell), Vector2.RIGHT, team)
	check(_simulation.add_unit(unit), "%s past" % type.display_name)
	return unit


func _run(ticks: int) -> void:
	for i: int in range(ticks):
		_simulation.tick()
