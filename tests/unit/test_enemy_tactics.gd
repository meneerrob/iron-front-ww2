extends "res://tests/test_case.gd"
## De computer in vrij gevecht: omtrekken, in twee groepen aanvallen, jagen op vrachtwagens en
## zijn geld verdelen.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PROFILE: AiProfile = preload("res://data/ai/medium.tres")
const PANZER: UnitType = preload("res://data/units/panzer_iv.tres")
const SCOUT: UnitType = preload("res://data/units/sdkfz_222.tres")
const TRUCK: UnitType = preload("res://data/units/supply_truck.tres")
const YARD: BuildingType = preload("res://data/buildings/construction_yard.tres")
const GERMAN_YARD: BuildingType = preload("res://data/buildings/german_construction_yard.tres")
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const EAST: int = 0
const WEST: int = 4
const FROM: Vector2i = Vector2i(70, 30)


func test_a_flank_route_stays_away_from_the_base() -> void:
	var simulation: Simulation = _create()
	var planner: FlankPlanner = FlankPlanner.new(simulation, ENEMY)
	check_equal(planner.get_direct_side(FROM), EAST, "komt van het oosten")
	var route: Array = planner.find_route(FROM, [WEST])
	check_equal(route[0], WEST, "de andere kant")
	var points: Array[Vector2i] = route[1]
	var yard: Building = simulation.teams[PLAYER].buildings[0]
	check(points[-1].x < yard.position.x - FlankPlanner.KEEP_AWAY, "eindigt achter de basis")
	for point: Vector2i in points:
		check(yard.distance_from(point) >= FlankPlanner.KEEP_AWAY - 1.0, "ver van de basis: %s" % point)


func test_a_side_that_cannot_be_reached_is_skipped() -> void:
	var simulation: Simulation = _create()
	# Water van boven tot onder: alleen de oostkant blijft over.
	simulation.map.fill_terrain(Rect2i(38, 0, 2, 60), TerrainCatalog.Id.WATER)
	var planner: FlankPlanner = FlankPlanner.new(simulation, ENEMY)
	check(planner.find_route(FROM, [WEST]).is_empty(), "geen route")


func test_sides_are_shuffled_by_the_dice() -> void:
	var first: Array[int] = FlankPlanner.shuffle_sides([EAST], 1)
	check_equal(first.size(), FlankPlanner.SIDE_COUNT - 1, "alle andere kanten")
	check(not first.has(EAST), "niet de overgeslagen kant")
	check_equal(FlankPlanner.shuffle_sides([EAST], 1), first, "zelfde getal, zelfde volgorde")
	var others: Array = range(2, 12).map(
		func(dice: int) -> int: return FlankPlanner.shuffle_sides([EAST], dice)[0]
	)
	check(others.any(func(side: int) -> bool: return side != others[0]), "steeds een andere kant")


func test_the_first_attack_is_direct_and_later_ones_go_around() -> void:
	var simulation: Simulation = _create()
	var army: ArmyCommander = _create_army(simulation, _create_profile())
	_add_group(simulation, 7)
	army.think(PROFILE.first_attack_seconds, FROM, 0)
	check_equal(army.attackers.size(), 7, "vertrokken")
	check(army.marches.is_empty(), "eerste aanval over de kortste weg")
	for unit: Unit in army.attackers:
		unit.combat.health = 0.0
	simulation.tick()
	_add_group(simulation, 9)
	army.think(army.next_attack, FROM, 0)
	check_equal(army.marches.size(), 1, "tweede aanval trekt om de basis")
	check(army.last_side != EAST, "van een andere kant")


func test_a_flank_attack_arrives_from_the_other_side() -> void:
	var simulation: Simulation = _create()
	var army: ArmyCommander = _create_army(simulation, _create_profile())
	army.launches = 1
	army.last_side = 2
	_add_group(simulation, 7)
	var yard: Building = simulation.teams[PLAYER].buildings[0]
	var sides: Array[int] = []
	army.think(PROFILE.first_attack_seconds, FROM, 0)
	for second: int in range(1, 150):
		for i: int in range(20):
			simulation.tick()
		army.think(PROFILE.first_attack_seconds + second, FROM, 0)
		for unit: Unit in army.attackers:
			if sides.is_empty() and yard.distance_from(unit.position) < 9.0:
				sides.append(army.flanks.get_direct_side(unit.position))
	check(not sides.is_empty(), "aangekomen")
	check(not sides.has(EAST), "niet van de kortste kant")
	check(army.marches.is_empty(), "omtrekken is klaar")


func test_an_offensive_comes_from_two_sides() -> void:
	var simulation: Simulation = _create()
	var army: ArmyCommander = _create_army(simulation, _create_profile())
	army.launches = 2
	_add_group(simulation, 14)
	army.think(PROFILE.first_attack_seconds, FROM, 0)
	check_equal(army.marches.size(), 2, "twee groepen")
	check(absi(army.marches[0].units.size() - army.marches[1].units.size()) <= 1, "even groot")
	check(army.marches[0].points[-1] != army.marches[1].points[-1], "elk een eigen kant")


func test_raiders_hunt_an_unguarded_truck_and_return() -> void:
	var simulation: Simulation = _create()
	var truck: Unit = _add(simulation, TRUCK, Vector2(52, 50), PLAYER)
	truck.harvest.step = HarvestState.Step.PAUSED
	var scouts: Array[Unit] = [
		_add(simulation, SCOUT, Vector2(66, 40)), _add(simulation, SCOUT, Vector2(66, 43)),
	]
	var raids: RaidPlanner = RaidPlanner.new(simulation, ENEMY, PROFILE)
	raids.think(PROFILE.first_raid_seconds - 1.0, scouts, FROM)
	check(raids.raiders.is_empty(), "nog te vroeg")
	for second: int in range(60):
		raids.think(PROFILE.first_raid_seconds + second, scouts, FROM)
		for i: int in range(20):
			simulation.tick()
	check(truck.combat.is_dead(), "vrachtwagen uitgeschakeld")
	check(raids.raiders.is_empty(), "de overval is voorbij")
	check(raids.next_raid > PROFILE.first_raid_seconds + 60.0, "de volgende komt later")


func test_a_guarded_truck_is_left_alone() -> void:
	var simulation: Simulation = _create()
	var truck: Unit = _add(simulation, TRUCK, Vector2(52, 50), PLAYER)
	_add(simulation, TestScenario.BAZOOKA, Vector2(54, 50), PLAYER)
	var scouts: Array[Unit] = [
		_add(simulation, SCOUT, Vector2(66, 40)), _add(simulation, SCOUT, Vector2(66, 43)),
	]
	var raids: RaidPlanner = RaidPlanner.new(simulation, ENEMY, PROFILE)
	raids.think(PROFILE.first_raid_seconds, scouts, FROM)
	check(raids.raiders.is_empty(), "geen overval op een bewaakte vrachtwagen")
	check(not truck.combat.is_dead(), "vrachtwagen rijdt nog")


func test_the_army_grows_while_money_is_left_over() -> void:
	var seconds: float = 300.0
	var limit: int = PROFILE.get_army_limit(seconds)
	check_equal(PROFILE.get_army_limit(seconds, PROFILE.surplus_credits), limit, "gewoon leger")
	check_equal(
		PROFILE.get_army_limit(seconds, PROFILE.surplus_credits + 1), limit + PROFILE.surplus_army,
		"groter leger"
	)


func test_easy_stays_gentle_and_missions_do_not_change() -> void:
	for script: GDScript in SkirmishScenario.get_maps():
		var easy: AiProfile = _get_profile(script, Difficulty.Level.EASY)
		var normal: AiProfile = _get_profile(script, Difficulty.Level.NORMAL)
		var hard: AiProfile = _get_profile(script, Difficulty.Level.HARD)
		check(easy.flank_chance < normal.flank_chance, "minder omtrekken")
		check(normal.flank_chance < hard.flank_chance, "vaker omtrekken")
		check(not easy.splits_offensives and normal.splits_offensives, "geen tangbeweging")
		check(easy.raid_size < normal.raid_size and normal.raid_size < hard.raid_size, "overvallen")
		check(easy.first_raid_seconds > normal.first_raid_seconds, "eerste overval later")
		check_equal(easy.surplus_army + easy.extra_trucks, 0, "geen extra leger of vrachtwagens")
	for script: GDScript in [FirstStrikeScenario, BridgeheadScenario]:
		for level: Difficulty.Level in Difficulty.NAMES:
			var profile: AiProfile = _get_profile(script, level)
			check_equal(profile.flank_chance, 0.0, "missie valt aan zoals altijd")
			check_equal(profile.raid_size + profile.extra_trucks + profile.surplus_army, 0, "niets extra")


func _get_profile(script: GDScript, level: Difficulty.Level) -> AiProfile:
	var scenario: Scenario = script.new()
	scenario.difficulty = level
	return scenario.create_enemy_profile()


## Zo gaat elke aanval na de eerste om de basis heen.
func _create_profile() -> AiProfile:
	var profile: AiProfile = PROFILE.duplicate()
	profile.flank_chance = 1.0
	profile.raid_size = 0
	return profile


func _create_army(simulation: Simulation, profile: AiProfile) -> ArmyCommander:
	return ArmyCommander.new(simulation, ENEMY, profile)


## Alleen infanterie, want zo vroeg rijden er nog geen voertuigen mee.
func _add_group(simulation: Simulation, count: int) -> void:
	for i: int in range(count):
		_add(simulation, TestScenario.GERMAN, Vector2(FROM) + Vector2(i % 4, i / 4))


## Open veld met de speler in het midden en de computer rechts.
func _create() -> Simulation:
	var simulation: Simulation = Simulation.new(MapData.new(Vector2i(90, 60), load(CATALOG_PATH)))
	simulation.add_building(Building.new(YARD, Vector2i(38, 28)))
	simulation.add_building(Building.new(GERMAN_YARD, Vector2i(80, 28), ENEMY))
	return simulation


func _add(
	simulation: Simulation, type: UnitType, at: Vector2, team: Entity.Team = ENEMY
) -> Unit:
	var unit: Unit = Unit.new(type, at, Vector2.RIGHT, team)
	simulation.add_unit(unit)
	return unit
