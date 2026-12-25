extends "res://tests/test_case.gd"
## Vechten in het bos, hinderlagen, hospik, halftrack, luchtaanval en missie 5.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const GROVE: ObstacleType = preload("res://data/obstacles/grove_1.tres")
const MEDIC: UnitType = preload("res://data/units/medic.tres")
const HALFTRACK: UnitType = preload("res://data/units/m3_halftrack.tres")
const GREYHOUND: UnitType = preload("res://data/units/m8_greyhound.tres")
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
		check(scenario.get_later_products().has("medic"), "nog geen hospik")
	check(ForestScenario.new().get_later_products().is_empty(), "in het bos wel")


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
		for goal: Vector2i in [Vector2i(50, 60), Vector2i(91, 21), scenario.layout.get_entry("west")]:
			var path: Array[Vector2i] = finder.find_path(home, goal)
			check(not path.is_empty() and path[-1] == goal, "tank komt bij %s" % goal)


func test_the_forest_is_won_without_howitzers() -> void:
	var scenario: ForestScenario = ForestScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	var results: Array[bool] = []
	runner.finished.connect(results.append)
	var salvos: Array[Barrage] = []
	simulation.barrage_added.connect(salvos.append)
	for i: int in range(20 * 152):
		simulation.tick()
		runner.tick()
	check_equal(salvos.size(), 1, "de houwitsers schieten")
	check_equal(salvos[0].places.size(), 12, "drie granaten per kanon")
	for building: Building in simulation.teams[ENEMY].buildings:
		if building.type == ForestScenario.HOWITZER:
			building.combat.health = 0.0
	for i: int in range(10):
		simulation.tick()
		runner.tick()
	check_equal(results, [true] as Array[bool], "missie gewonnen")


func test_flak_protects_the_howitzers() -> void:
	var scenario: ForestScenario = ForestScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	simulation.teams[PLAYER].has_air_support = true
	var guns: Array[Building] = simulation.teams[ENEMY].buildings.filter(
		func(building: Building) -> bool: return building.type == ForestScenario.HOWITZER
	)
	for gun: Building in guns:
		check(not simulation.air.get_defenders(PLAYER, gun.position).is_empty(), "gedekt")
	var crashes: Array[AirStrike] = []
	simulation.air.strike_crashed.connect(crashes.append)
	var target: Building = guns[0]
	simulation.execute(AirStrikeCommand.new(PLAYER, Vector2i(target.position)))
	_advance(simulation, 20 * 7)
	check_equal(crashes.size(), 1, "vliegtuig neergehaald")
	check(simulation.air.strikes.is_empty(), "en weg")
	check_equal(target.combat.health, target.type.max_health, "kanon is heel")
	for flak: Building in simulation.air.get_defenders(PLAYER, target.position):
		flak.combat.health = 0.0
	_advance(simulation, 2)
	simulation.teams[PLAYER].air_wait = 0.0
	simulation.execute(AirStrikeCommand.new(PLAYER, Vector2i(target.position)))
	_advance(simulation, 20 * 7)
	check(target.combat.health < target.type.max_health, "zonder luchtafweer wel geraakt")
	check(not simulation.air.get_defenders(PLAYER, guns[2].position).is_empty(), "rest gedekt")


func test_everything_new_survives_saving() -> void:
	var scenario: ForestScenario = ForestScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var transport: Unit = _find(simulation, HALFTRACK)
	var squad: Array[Unit] = simulation.get_team_units(PLAYER).filter(
		func(unit: Unit) -> bool: return unit.is_on_foot()
	)
	simulation.teams[PLAYER].has_air_support = true
	simulation.execute(BoardCommand.new(squad, transport))
	_advance(simulation, 50)
	simulation.execute(AirStrikeCommand.new(PLAYER, Vector2i(40, 74)))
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
