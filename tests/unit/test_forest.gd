extends "res://tests/test_case.gd"
## Vechten in het bos, hinderlagen, hospik, halftrack, luchtaanval en missie 5.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const GROVE: ObstacleType = preload("res://data/obstacles/grove_1.tres")
const MEDIC: UnitType = preload("res://data/units/medic.tres")
const HALFTRACK: UnitType = preload("res://data/units/m3_halftrack.tres")
const GREYHOUND: UnitType = preload("res://data/units/m8_greyhound.tres")
const FLAK: BuildingType = preload("res://data/buildings/german_flak.tres")
const AID_POST: BuildingType = preload("res://data/buildings/first_aid_post.tres")
const COMMAND_POST: BuildingType = preload("res://data/buildings/command_post.tres")
const DEPOT: BuildingType = preload("res://data/buildings/ammunition_depot.tres")
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY


## Een bosrand van boven naar beneden op x = 14 en 15.
func test_only_infantry_walks_through_trees() -> void:
	var simulation: Simulation = _create_with_forest()
	var soldier: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2(8, 10))
	var tank: Unit = _add(simulation, TestScenario.SHERMAN, Vector2(8, 14))
	simulation.execute(MoveCommand.new([soldier], Vector2i(20, 10)))
	simulation.execute(MoveCommand.new([tank], Vector2i(20, 14)))
	_advance(simulation, 400)
	check_equal(soldier.get_cell(), Vector2i(20, 10), "soldaat is erdoor")
	check(tank.position.x < 14.0, "tank blijft ervoor: %s" % tank.position)
	simulation.execute(MoveCommand.new([soldier], Vector2i(14, 10)))
	_advance(simulation, 200)
	check(simulation.map.is_forest(soldier.get_cell()), "soldaat staat tussen de bomen")
	check(simulation.combat.is_in_cover(soldier), "en heeft dekking")
	check(not simulation.combat.is_in_cover(tank), "een tank niet")


func test_trees_give_cover_but_not_from_above() -> void:
	var losses: Array[float] = []
	for has_forest: bool in [true, false]:
		var simulation: Simulation = _create_with_forest() if has_forest else _create()
		var victim: Unit = _add(simulation, TestScenario.GERMAN, Vector2(14, 10), ENEMY)
		_add(simulation, TestScenario.RIFLEMAN, Vector2(10, 10))
		victim.combat.health = 1000.0
		_advance(simulation, 200)
		losses.append(1000.0 - victim.combat.health)
	check(losses[1] > 0.0, "er wordt geschoten")
	check(
		is_equal_approx(losses[0], losses[1] * CombatSystem.COVER_SHARE),
		"minder schade: %s" % [losses]
	)


func test_shells_open_a_way_for_tanks() -> void:
	var simulation: Simulation = _create_with_forest()
	var tank: Unit = _add(simulation, TestScenario.SHERMAN, Vector2(8, 15))
	var fallen: Array[Obstacle] = []
	simulation.obstacle_destroyed.connect(fallen.append)
	simulation.bombard(PLAYER, Vector2(14.5, 14.5), 1.0, 12, 2.0)
	_advance(simulation, 120)
	check(not fallen.is_empty(), "bomen vallen om")
	simulation.execute(MoveCommand.new([tank], Vector2i(20, 15)))
	_advance(simulation, 400)
	check(tank.position.x > 16.0, "tank rijdt door het gat: %s" % tank.position)


func test_ambush_waits_until_someone_is_close() -> void:
	var simulation: Simulation = _create_with_forest()
	var group: Array[Unit] = [
		_add(simulation, TestScenario.GERMAN, Vector2(14, 10), ENEMY),
		_add(simulation, TestScenario.GERMAN, Vector2(14, 12), ENEMY),
	]
	for unit: Unit in group:
		unit.combat.is_hidden = true
	var reports: Array[bool] = []
	simulation.combat.ambush.ambush_revealed.connect(
		func(_at: Vector2, is_spotted: bool) -> void: reports.append(is_spotted)
	)
	var soldier: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2(8, 10))
	_advance(simulation, 60)
	check(group[0].combat.is_hidden and soldier.combat.target == null, "niet te zien op 6 cellen")
	check(not group[0].can_be_attacked_by(soldier), "en niet aan te vallen")
	check_equal(soldier.combat.health, soldier.get_max_health(), "ze schieten nog niet")
	simulation.execute(MoveCommand.new([soldier], Vector2i(10, 10)))
	_advance(simulation, 60)
	check(not group[0].combat.is_hidden and not group[1].combat.is_hidden, "hele groep slaat toe")
	check_equal(reports, [false] as Array[bool], "één melding, niet op tijd gezien")


func test_a_scout_sees_the_ambush_first() -> void:
	var simulation: Simulation = _create_with_forest()
	var hidden: Unit = _add(simulation, TestScenario.GERMAN, Vector2(14, 10), ENEMY)
	hidden.combat.is_hidden = true
	var reports: Array[bool] = []
	simulation.combat.ambush.ambush_revealed.connect(
		func(_at: Vector2, is_spotted: bool) -> void: reports.append(is_spotted)
	)
	_add(simulation, GREYHOUND, Vector2(5, 10))
	_advance(simulation, 5)
	check_equal(reports, [true] as Array[bool], "verkenner ziet ze van ver")


func test_medic_heals_soldiers_but_not_tanks() -> void:
	var simulation: Simulation = _create()
	var medic: Unit = _add(simulation, MEDIC, Vector2(5, 5))
	var soldier: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2(11, 5))
	var tank: Unit = _add(simulation, TestScenario.SHERMAN, Vector2(5, 7))
	soldier.combat.health = 10.0
	tank.combat.health = 100.0
	_advance(simulation, 400)
	check_equal(soldier.combat.health, soldier.get_max_health(), "soldaat is weer gezond")
	check(medic.position.distance_to(soldier.position) <= HealSystem.HEAL_RANGE, "liep erheen")
	check_equal(tank.combat.health, 100.0, "een tank hoort in de werkplaats")
	simulation.execute(AttackMoveCommand.new([medic, soldier], Vector2i(20, 20)))
	_advance(simulation, 300)
	check(medic.position.distance_to(Vector2(20, 20)) < 3.0, "hospik loopt mee bij oprukken")


func test_halftrack_carries_soldiers() -> void:
	var simulation: Simulation = _create()
	var transport: Unit = _add(simulation, HALFTRACK, Vector2(10, 10))
	var squad: Array[Unit] = []
	for i: int in range(10):
		squad.append(_add(simulation, TestScenario.RIFLEMAN, Vector2(3 + i % 5, 4 + i / 5)))
	simulation.execute(BoardCommand.new(squad, transport))
	_advance(simulation, 300)
	check_equal(transport.passengers.size(), 8, "acht plaatsen")
	check_equal(simulation.units.size(), 3, "de rest blijft staan")
	simulation.execute(MoveCommand.new([transport], Vector2i(24, 24)))
	_advance(simulation, 200)
	simulation.execute(UnloadCommand.new([transport]))
	_advance(simulation, 60)
	check(transport.passengers.is_empty() and simulation.units.size() == 11, "iedereen is eruit")
	var cells: Dictionary[Vector2i, bool] = {}
	for unit: Unit in simulation.units:
		cells[unit.get_cell()] = true
	check_equal(cells.size(), 11, "elk op een eigen plek")
	check(squad.any(func(unit: Unit) -> bool: return unit.position.x > 20.0), "ver van het begin")


func test_passengers_escape_a_wreck_wounded() -> void:
	var simulation: Simulation = _create()
	var transport: Unit = _add(simulation, HALFTRACK, Vector2(10, 10))
	var soldier: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2(11, 10))
	simulation.execute(BoardCommand.new([soldier], transport))
	_advance(simulation, 30)
	check(soldier.combat.is_aboard and not simulation.units.has(soldier), "zit erin")
	transport.combat.health = 0.0
	_advance(simulation, 2)
	check(simulation.units.has(soldier) and not soldier.combat.is_aboard, "springt eruit")
	check_equal(soldier.combat.health, soldier.get_max_health() * 0.5, "gewond")


func test_air_strike_needs_a_depot_and_time() -> void:
	var simulation: Simulation = _create()
	var target: Unit = _add(simulation, TestScenario.GERMAN, Vector2(20, 20), ENEMY)
	var friend: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2(20, 5))
	var order: AirStrikeCommand = AirStrikeCommand.new(PLAYER, Vector2i(20, 20))
	simulation.execute(order)
	check(simulation.air.strikes.is_empty(), "zonder depot geen vliegtuig")
	simulation.add_building(Building.new(DEPOT, Vector2i(2, 24)))
	simulation.execute(order)
	check_equal(simulation.air.strikes.size(), 1, "vliegtuig komt")
	_advance(simulation, 40)
	check(not target.combat.is_dead(), "nog onderweg")
	_advance(simulation, 60)
	check(target.combat.is_dead(), "doel geraakt")
	check_equal(friend.combat.health, friend.get_max_health(), "de rest niet")
	simulation.execute(order)
	check(not simulation.air.is_ready(PLAYER), "even wachten")
	_advance(simulation, roundi(AirSupport.COOLDOWN * 20))
	check(simulation.air.is_ready(PLAYER), "daarna weer klaar")


func test_older_missions_keep_their_own_rules() -> void:
	for scenario: MissionScenario in [VillageScenario.new(), LastStandScenario.new()]:
		check(not scenario.has_air_support(), "geen luchtsteun in %s" % scenario.get_key())
	check(VillageScenario.new().get_later_products().has("medic"), "nog geen hospik")
	for scenario: MissionScenario in [LastStandScenario.new(), ForestScenario.new()]:
		check(not scenario.get_later_products().has("medic"), "wel in %s" % scenario.get_key())


func test_the_forest_fits_and_can_be_reached() -> void:
	for level: Difficulty.Level in Difficulty.NAMES:
		var scenario: ForestScenario = ForestScenario.new()
		scenario.difficulty = level
		var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
		check_equal(simulation.units.size(), scenario.create_units().size(), "alle units passen")
		check_equal(
			simulation.map.obstacles.size(), scenario.create_obstacles().size(), "alle bomen passen"
		)
		check_equal(simulation.teams[ENEMY].count(ForestScenario.HOWITZER), 4, "vier houwitsers")
		var hidden: Array[Unit] = simulation.units.filter(
			func(unit: Unit) -> bool: return unit.combat.is_hidden
		)
		check(hidden.size() > 20, "hinderlagen: %d" % hidden.size())
		var rockets: int = hidden.filter(
			func(unit: Unit) -> bool: return unit.type == ForestScenario.ROCKET
		).size()
		check_equal(rockets, [0, 9, 18][level], "bazooka's per hinderlaag")
		for unit: Unit in hidden:
			check(simulation.map.is_forest(unit.get_cell()), "tussen de bomen")
		var finder: PathFinder = PathFinder.new(simulation.map)
		var home: Vector2i = scenario.get_home()
		for goal: Vector2i in [Vector2i(64, 72), ForestScenario.GUN_CENTER, Vector2i(72, 28), ForestScenario.CLEARING_CENTER, scenario.layout.get_entry("south"), scenario.layout.get_entry("west")]:
			var path: Array[Vector2i] = finder.find_path(home, goal)
			check(not path.is_empty() and path[-1] == goal, "tank komt bij %s" % goal)


func test_the_forest_is_won_by_taking_the_base() -> void:
	var scenario: ForestScenario = ForestScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	var results: Array[bool] = []
	runner.finished.connect(results.append)
	var salvos: Array[Barrage] = []
	simulation.barrage_added.connect(salvos.append)
	_play(simulation, runner, 152.0)
	check_equal(salvos.size(), 1, "de houwitsers schieten")
	check_equal(salvos[0].places.size(), 12, "drie granaten per kanon")
	var soldier: Unit = Unit.new(TestScenario.RIFLEMAN, Vector2(119, 19), Vector2.RIGHT, PLAYER)
	for unit: Unit in simulation.get_team_units(ENEMY):
		unit.combat.health = 0.0
	_play(simulation, runner, 1.0)
	check(simulation.add_unit(soldier), "soldaat staat in de basis")
	soldier.combat.health = 100000.0
	_play(simulation, runner, 1.0)
	check(results.is_empty(), "eerst moeten de gebouwen weg")
	for building: Building in simulation.teams[ENEMY].buildings:
		if building.type != ForestScenario.HOWITZER:
			building.combat.health = 0.0
	_play(simulation, runner, 1.0)
	check_equal(results, [true] as Array[bool], "missie gewonnen")
	check_equal(simulation.teams[ENEMY].count(ForestScenario.HOWITZER), 4, "houwitsers heel")


## De toren schrapt om en om een salvo, het konvooi elk derde.
func test_extra_goals_silence_the_howitzers() -> void:
	var scenario: ForestScenario = ForestScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	check_equal(_count_salvos(scenario, simulation), 12, "eerst schieten ze altijd")
	for unit: Unit in simulation.get_team_units(ENEMY):
		if ForestScenario.TOWER_AREA.has_point(unit.get_cell()):
			unit.combat.health = 0.0
	for building: Building in simulation.teams[ENEMY].buildings:
		if ForestScenario.TOWER_AREA.has_point(building.cell):
			building.combat.health = 0.0
	_advance(simulation, 2)
	var guard: Unit = Unit.new(TestScenario.RIFLEMAN, Vector2(72, 28), Vector2.DOWN, PLAYER)
	check(simulation.add_unit(guard), "man bij de toren")
	_play(simulation, runner, 3.0)
	check(runner.objectives[3].is_done, "toren is veroverd")
	check_equal(_count_salvos(scenario, simulation), 6, "de helft valt weg")
	check(not ForestScenario._is_convoy_stopped(simulation), "het konvooi moet nog komen")


func test_the_convoy_rests_and_drives_on() -> void:
	var scenario: ForestScenario = ForestScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	scenario._send_convoy(simulation)
	var trucks: Array[Unit] = ForestScenario._find_trucks(simulation)
	check_equal(trucks.size(), ForestScenario.CONVOY_TRUCKS, "alle vrachtwagens zijn er")
	_advance(simulation, 20 * 30)
	for truck: Unit in trucks:
		check(ForestScenario.CLEARING.has_point(truck.get_cell()), "rust op %s" % truck.get_cell())
	scenario._move_convoy(simulation)
	_advance(simulation, 20 * 90)
	for truck: Unit in trucks:
		check(ForestScenario.GUN_AREA.has_point(truck.get_cell()), "komt aan: %s" % truck.get_cell())
		truck.combat.health = 0.0
	_advance(simulation, 20 * 245)
	check(ForestScenario._is_convoy_stopped(simulation), "zonder vrachtwagens gestopt")
	check_equal(_count_salvos(scenario, simulation), 8, "elk derde salvo valt weg")


func _count_salvos(scenario: ForestScenario, simulation: Simulation) -> int:
	return range(12).filter(
		func(i: int) -> bool: return not scenario._is_salvo_skipped(simulation, i)
	).size()


func test_howitzers_cannot_be_damaged() -> void:
	var simulation: Simulation = _create()
	var gun: Building = Building.new(ForestScenario.HOWITZER, Vector2i(12, 8), ENEMY)
	check(simulation.add_building(gun), "houwitser past")
	var tank: Unit = _add(simulation, TestScenario.SHERMAN, Vector2(8, 9))
	check(not gun.can_be_attacked_by(tank), "geen doel")
	simulation.execute(AttackCommand.new([tank], gun))
	simulation.bombard(PLAYER, gun.position, 1.0, 6, 1.0)
	_advance(simulation, 200)
	check(tank.combat.target == null, "tank mikt er niet op")
	check_equal(gun.combat.health, gun.type.max_health, "nog heel")


func test_the_garrison_defends_the_howitzers() -> void:
	var scenario: ForestScenario = ForestScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	scenario.command_enemy(simulation)
	check(_count_assaulting(simulation).is_empty(), "zonder aanval blijft iedereen staan")
	var tank: Unit = Unit.new(TestScenario.SHERMAN, Vector2(118, 9), Vector2.RIGHT, PLAYER)
	check(simulation.add_unit(tank), "tank staat in de basis")
	tank.combat.health = 100000.0
	scenario.command_enemy(simulation)
	var defenders: Array[Unit] = _count_assaulting(simulation)
	check(defenders.size() > 8, "verdedigers komen: %d" % defenders.size())
	check(
		defenders.any(func(unit: Unit) -> bool: return unit.type == TestScenario.PANZER), "ook tanks"
	)
	_advance(simulation, 20 * 25)
	var near: Array[Unit] = simulation.get_team_units(ENEMY).filter(
		func(unit: Unit) -> bool: return unit.position.distance_to(tank.position) < 9.0
	)
	check(near.size() > 6, "en ze zijn er: %d" % near.size())


func test_an_aid_post_slowly_heals_infantry() -> void:
	var simulation: Simulation = _create()
	var soldier: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2(5, 5))
	var tank: Unit = _add(simulation, TestScenario.SHERMAN, Vector2(5, 8))
	var german: Unit = _add(simulation, TestScenario.GERMAN, Vector2(27, 27), ENEMY)
	for unit: Unit in [soldier, tank, german] as Array[Unit]:
		unit.combat.health = 10.0
	_advance(simulation, 100)
	check_equal(soldier.combat.health, 10.0, "zonder hulppost geen herstel")
	check(simulation.add_building(Building.new(AID_POST, Vector2i(10, 5))), "hulppost past")
	_advance(simulation, 200)
	check(is_equal_approx(soldier.combat.health, 15.0), "langzaam: %s" % soldier.combat.health)
	check_equal(tank.combat.health, 10.0, "voertuigen niet")
	check_equal(german.combat.health, 10.0, "de vijand heeft er zelf een nodig")
	check(
		simulation.add_building(Building.new(ForestScenario.AID_POST, Vector2i(22, 22), ENEMY)),
		"Duitse hulppost past"
	)
	_advance(simulation, 200)
	check(is_equal_approx(german.combat.health, 15.0), "vijand herstelt ook")
	_add(simulation, MEDIC, Vector2(6, 5))
	_advance(simulation, 40)
	check(soldier.combat.health > 30.0, "met een hospik sneller: %s" % soldier.combat.health)


func test_medics_need_an_aid_post() -> void:
	var simulation: Simulation = _create()
	var barracks: BuildingType = load("res://data/buildings/barracks.tres")
	check(simulation.add_building(Building.new(barracks, Vector2i(5, 5))), "barracks past")
	check(not simulation.production.is_unlocked(PLAYER, MEDIC), "nog op slot")
	check(simulation.add_building(Building.new(AID_POST, Vector2i(10, 5))), "hulppost past")
	check(simulation.production.is_unlocked(PLAYER, MEDIC), "nu wel")


func test_a_command_post_calls_the_howitzers() -> void:
	var simulation: Simulation = _create()
	check(not simulation.artillery.is_available(PLAYER), "niet zonder Command Post")
	check(not simulation.production.is_unlocked(PLAYER, COMMAND_POST), "op slot")
	var yard: BuildingType = load("res://data/buildings/construction_yard.tres")
	check(simulation.add_building(Building.new(yard, Vector2i(24, 2))), "yard past")
	check(simulation.add_building(Building.new(DEPOT, Vector2i(2, 2))), "depot past")
	check(simulation.production.is_unlocked(PLAYER, COMMAND_POST), "vrij na het munitiedepot")
	_advance(simulation, 1)
	check(simulation.add_building(Building.new(COMMAND_POST, Vector2i(2, 8))), "post past")
	check(simulation.artillery.is_available(PLAYER), "de knop is er meteen")
	check(not simulation.artillery.is_ready(PLAYER), "maar eerst aftellen")
	_advance(simulation, roundi(ArtillerySupport.COOLDOWN * 20.0) - 20)
	check(not simulation.artillery.is_ready(PLAYER), "bijna klaar")
	_advance(simulation, 40)
	check(simulation.artillery.is_ready(PLAYER), "klaar na de hele wachttijd")
	var victim: Unit = _add(simulation, TestScenario.GERMAN, Vector2(20, 20), ENEMY)
	victim.combat.health = 1000.0
	var salvos: Array[Barrage] = []
	simulation.barrage_added.connect(salvos.append)
	simulation.execute(ArtilleryCommand.new(PLAYER, Vector2i(20, 20)))
	simulation.execute(ArtilleryCommand.new(PLAYER, Vector2i(20, 20)))
	check_equal(salvos.size(), 1, "daarna eerst wachten")
	_advance(simulation, 200)
	check(victim.combat.health < 1000.0, "granaten raken")
	check(not simulation.artillery.is_ready(PLAYER), "nog bezig met laden")
	_advance(simulation, roundi(ArtillerySupport.COOLDOWN * 20.0) - 190)
	check(simulation.artillery.is_ready(PLAYER), "weer klaar")


func test_support_per_mission() -> void:
	for scenario: Scenario in [SkirmishScenario.new(), StationScenario.new()] as Array[Scenario]:
		check(scenario.has_artillery_support(), "houwitsers in %s" % scenario.get_key())
		check(not scenario.has_air_support(), "geen vliegtuigen in %s" % scenario.get_key())
		check(not scenario.get_later_products().has("command_post"), "post te bouwen")
	var forest: ForestScenario = ForestScenario.new()
	check(not forest.has_artillery_support(), "in het bos nog niet")
	check(forest.get_later_products().has("command_post"), "ook geen Command Post")
	check(not forest.get_later_products().has("first_aid_post"), "wel een hulppost")


## Vliegtuigen en luchtafweer zijn bewaard voor latere missies.
func test_flak_shoots_planes_down() -> void:
	var simulation: Simulation = _create()
	simulation.teams[PLAYER].has_air_support = true
	var target: Building = Building.new(DEPOT, Vector2i(14, 14), ENEMY)
	var flak: Building = Building.new(FLAK, Vector2i(19, 14), ENEMY)
	check(simulation.add_building(target) and simulation.add_building(flak), "alles past")
	var crashes: Array[AirStrike] = []
	simulation.air.strike_crashed.connect(crashes.append)
	simulation.execute(AirStrikeCommand.new(PLAYER, Vector2i(target.position)))
	_advance(simulation, 20 * 7)
	check_equal(crashes.size(), 1, "vliegtuig neergehaald")
	check_equal(target.combat.health, target.type.max_health, "doel is heel")
	flak.combat.health = 0.0
	_advance(simulation, 2)
	simulation.teams[PLAYER].air_wait = 0.0
	simulation.execute(AirStrikeCommand.new(PLAYER, Vector2i(target.position)))
	_advance(simulation, 20 * 7)
	check(target.combat.health < target.type.max_health, "zonder luchtafweer wel geraakt")


func test_everything_new_survives_saving() -> void:
	var scenario: ForestScenario = ForestScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var transport: Unit = _find(simulation, HALFTRACK)
	var squad: Array[Unit] = simulation.get_team_units(PLAYER).filter(
		func(unit: Unit) -> bool: return unit.is_on_foot()
	)
	simulation.teams[PLAYER].has_air_support = true
	simulation.teams[PLAYER].artillery_wait = 42.0
	simulation.execute(BoardCommand.new(squad, transport))
	_advance(simulation, 50)
	simulation.execute(AirStrikeCommand.new(PLAYER, Vector2i(40, 94)))
	_advance(simulation, 45)
	check(not transport.passengers.is_empty(), "er zit iemand in")
	var state: Dictionary = SaveGames.decode(
		SaveGames.encode(SimulationWriter.new(simulation).write())
	)
	var copy: Simulation = SimulationReader.new(state).create_simulation(
		scenario, load(CATALOG_PATH)
	)
	check(SimulationWriter.new(copy).write() == state, "gelijk na laden")
	for run: Simulation in [simulation, copy]:
		_advance(run, 60)
		run.execute(UnloadCommand.new([_find(run, HALFTRACK)]))
		_advance(run, 200)
	check(
		SimulationWriter.new(copy).write() == SimulationWriter.new(simulation).write(),
		"en verloopt daarna hetzelfde"
	)


func _count_assaulting(simulation: Simulation) -> Array[Unit]:
	return simulation.get_team_units(ENEMY).filter(
		func(unit: Unit) -> bool: return unit.combat.is_assaulting()
	)


func _play(simulation: Simulation, runner: MissionRunner, seconds: float) -> void:
	for i: int in range(roundi(seconds * 20.0)):
		simulation.tick()
		runner.tick()


func _find(simulation: Simulation, type: UnitType) -> Unit:
	for unit: Unit in simulation.units:
		if unit.type == type:
			return unit
	return null


func _create() -> Simulation:
	return Simulation.new(MapData.new(Vector2i(30, 30), load(CATALOG_PATH)))


func _create_with_forest() -> Simulation:
	var simulation: Simulation = _create()
	for y: int in range(0, 30, 2):
		check(simulation.map.add_obstacle(Obstacle.new(GROVE, Vector2i(14, y))), "bosje past")
	return simulation


func _add(
	simulation: Simulation, type: UnitType, at: Vector2, team: Entity.Team = PLAYER
) -> Unit:
	var unit: Unit = Unit.new(type, at, Vector2.RIGHT, team)
	check(simulation.add_unit(unit), "%s past op %s" % [type.display_name, at])
	return unit


func _advance(simulation: Simulation, ticks: int) -> void:
	for i: int in range(ticks):
		simulation.tick()
