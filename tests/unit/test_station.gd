extends "res://tests/test_case.gd"
## Treinen en missie 6.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const ROW: int = 10
const STOP: Vector2i = Vector2i(12, ROW)


func test_a_train_unloads_and_leaves_again() -> void:
	var simulation: Simulation = _create()
	check(_send(simulation, 5), "spoor is vrij")
	check(not _send(simulation, 5), "geen tweede trein op hetzelfde spoor")
	check(not simulation.map.is_walkable(Vector2i(30, ROW)), "spoor is dicht")
	check(simulation.map.is_walkable(Vector2i(5, ROW)), "achter het eindpunt niet")
	_advance(simulation, 20 * 15 + 10)
	check_equal(simulation.trains.trains[0].step, Train.Step.HALTED, "staat stil")
	check_equal(simulation.trains.trains[0].position, 12.0, "op de goede plek")
	_advance(simulation, 20 * 30)
	check_equal(simulation.get_team_units(ENEMY).size(), 5, "iedereen is uitgestapt")
	check(simulation.trains.trains.is_empty(), "trein is weg")
	check(simulation.map.is_walkable(Vector2i(30, ROW)), "spoor is weer open")


func test_units_step_off_the_track_in_time() -> void:
	var simulation: Simulation = _create()
	var idle: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2(25, ROW))
	var tank: Unit = _add(simulation, TestScenario.SHERMAN, Vector2(20, ROW))
	var walker: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2(35, ROW))
	simulation.execute(MoveCommand.new([walker], Vector2i(14, ROW)))
	# Deze staat achter het eindpunt; de trein rijdt later vooruit door.
	var west: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2(5, ROW))
	_send(simulation, 0)
	_advance(simulation, 20 * 32)
	check(simulation.trains.trains.is_empty(), "trein is aan de westkant verdwenen")
	for unit: Unit in [idle, tank, walker, west]:
		check(not unit.combat.is_dead(), "%s leeft nog" % unit.type.display_name)
		check(unit.get_cell().y != ROW, "en staat naast het spoor: %s" % unit.get_cell())


func test_a_moving_train_runs_over_what_stays_behind() -> void:
	var simulation: Simulation = _create()
	_send(simulation, 0)
	_advance(simulation, 20 * 7)
	var train: Train = simulation.trains.trains[0]
	check(train.is_moving(), "rijdt")
	var victim: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2(20, ROW + 1))
	victim.position = Vector2(roundi(train.position) + 3, ROW)
	victim.movement.cell = Vector2i(victim.position)
	_advance(simulation, 1)
	check(victim.combat.is_dead(), "overreden")


func test_a_train_is_saved_halfway() -> void:
	var scenario: StationScenario = StationScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	scenario._send_train(simulation, 3)
	for seconds: int in [3, 10, 6]:
		_advance(simulation, 20 * seconds)
		var text: String = SaveGames.encode(SimulationWriter.new(simulation).write())
		var copy: Simulation = SimulationReader.new(SaveGames.decode(text)).create_simulation(
			scenario, load(CATALOG_PATH)
		)
		_advance(simulation, 200)
		_advance(copy, 200)
		check(
			SaveGames.encode(SimulationWriter.new(copy).write())
			== SaveGames.encode(SimulationWriter.new(simulation).write()),
			"gelijk na %d seconden" % seconds
		)


func test_the_station_map_is_complete() -> void:
	for level: Difficulty.Level in Difficulty.NAMES:
		var scenario: StationScenario = StationScenario.new()
		scenario.difficulty = level
		var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
		check_equal(simulation.units.size(), scenario.create_units().size(), "alle units staan er")
		var start: Vector2i = scenario.get_home()
		var finder: PathFinder = PathFinder.new(simulation.map)
		for goal: Vector2i in [
			StationScenario.SQUARE, Vector2i(98, 47), Vector2i(140, 41), Vector2i(140, 39),
			StationScenario.VILLAGE_SQUARE, scenario.layout.get_entry("south"),
			scenario.layout.get_entry("north"), scenario.layout.get_entry("east"),
			scenario.layout.get_entry("southeast"),
		]:
			var path: Array[Vector2i] = finder.find_path(start, goal)
			check(not path.is_empty() and path[-1] == goal, "%s is bereikbaar" % goal)
	for x: int in range(176):
		var cell: Vector2i = Vector2i(x, StationScenario.TRAIN_STOP.y)
		var map: MapData = StationScenario.new().create_map(load(CATALOG_PATH))
		if x % 10 == 0:
			check_equal(map.get_terrain_id(cell), TerrainCatalog.Id.RAIL, "spoor op %s" % cell)
			check(not map.get_terrain(cell).buildable, "niet te bebouwen")


func test_trains_stop_when_the_signal_box_is_taken() -> void:
	var scenario: StationScenario = StationScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	var halts: Array[Train] = []
	simulation.trains.train_halted.connect(halts.append)
	_play(simulation, runner, StationScenario.FIRST_TRAIN + 25.0)
	check_equal(halts.size(), 1, "eerste trein is er")
	_clear(simulation, StationScenario.SIGNAL_AREA)
	var guard: Unit = Unit.new(TestScenario.RIFLEMAN, Vector2(97, 47), Vector2.DOWN, PLAYER)
	check(simulation.add_unit(guard), "man bij het seinhuis")
	_play(simulation, runner, StationScenario.TRAIN_INTERVAL[1] + 30.0)
	check(simulation.trains.is_line_closed, "seinen op rood")
	check(runner.objectives[0].is_done, "eerste doel gehaald")
	check_equal(halts.size(), 1, "geen tweede trein")


func test_the_mission_is_won_when_our_train_arrives() -> void:
	var scenario: StationScenario = StationScenario.new()
	scenario.difficulty = Difficulty.Level.EASY
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	var results: Array[bool] = []
	runner.finished.connect(results.append)
	_clear(simulation, Rect2i(0, 0, 200, 200))
	simulation.add_unit(Unit.new(TestScenario.RIFLEMAN, Vector2(97, 47), Vector2.DOWN, PLAYER))
	simulation.add_unit(Unit.new(TestScenario.RIFLEMAN, Vector2(140, 41), Vector2.DOWN, PLAYER))
	var waves: Array[int] = [0]
	simulation.unit_added.connect(
		func(unit: Unit) -> void:
			waves[0] += int(unit.team == ENEMY)
			# Tegenaanvallers meteen weg: hier gaat het om het verloop.
			if unit.team == ENEMY:
				unit.combat.health = 0.0
	)
	_play(simulation, runner, StationScenario.HOLD_SECONDS[0] + 6.0)
	check(waves[0] > 10, "er waren tegenaanvallen: %d" % waves[0])
	check(results.is_empty(), "nog niet klaar")
	_play(simulation, runner, 55.0)
	check_equal(results, [true] as Array[bool], "gewonnen")


func test_the_village_raids_until_it_is_free() -> void:
	var scenario: StationScenario = StationScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var before: int = simulation.units.size()
	scenario._send_raid(simulation, 0)
	check(simulation.units.size() > before, "aanval uit het dorp")
	_clear(simulation, StationScenario.VILLAGE_SURROUNDINGS)
	_advance(simulation, 2)
	var guard: Unit = Unit.new(TestScenario.RIFLEMAN, Vector2(59, 58), Vector2.DOWN, PLAYER)
	check(simulation.add_unit(guard), "man op het plein")
	var friends: int = simulation.get_team_units(PLAYER).size()
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	_play(simulation, runner, 3.0)
	check(runner.objectives[3].is_done, "Valcourt is vrij")
	check_equal(simulation.get_team_units(PLAYER).size(), friends + 9, "peloton sluit aan")
	before = simulation.units.size()
	scenario._send_raid(simulation, 1)
	check_equal(simulation.units.size(), before, "geen aanvallen meer")


func test_the_wagons_make_the_last_attack_smaller() -> void:
	for blows_up: bool in [false, true]:
		var scenario: StationScenario = StationScenario.new()
		var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
		var runner: MissionRunner = MissionRunner.new(scenario, simulation)
		if blows_up:
			for cell: Vector2i in StationScenario.WAGONS:
				simulation.bombard(PLAYER, Vector2(cell + Vector2i(1, 0)), 1.0, 12, 1.0)
		_play(simulation, runner, 6.0)
		check_equal(runner.objectives[4].is_done, blows_up, "wagons weg: %s" % blows_up)
		var full: int = scenario._get_counter_attacks()[2].types.size()
		var before: int = simulation.get_team_units(ENEMY).size()
		scenario._send_counter_attack(simulation, 2)
		var arrived: int = simulation.get_team_units(ENEMY).size() - before
		check_equal(arrived, ceili(full / 2.0) if blows_up else full, "laatste aanval")


## De basis ligt aan de rand van het bos uit missie 5.
func test_the_base_lies_at_the_edge_of_the_forest() -> void:
	var scenario: StationScenario = StationScenario.new()
	var map: MapData = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH)).map
	var home: Vector2i = scenario.get_home()
	var trees: Dictionary[bool, int] = {false: 0, true: 0}
	for y: int in range(home.y - 22, home.y + 22):
		for x: int in range(0, home.x + 34):
			trees[x > home.x + 14] += int(map.is_forest(Vector2i(x, y)))
	check(trees[false] > trees[true] * 2, "bos in het westen, veld in het oosten: %s" % [trees])


func _create() -> Simulation:
	return Simulation.new(MapData.new(Vector2i(50, 20), load(CATALOG_PATH)))


func _send(simulation: Simulation, soldiers: int) -> bool:
	var cargo: Array[UnitType] = []
	for i: int in range(soldiers):
		cargo.append(TestScenario.GERMAN)
	return simulation.trains.send(
		ENEMY, PackedStringArray(StationScenario.GERMAN_TRAIN), STOP, cargo, Vector2i(5, 15)
	)


func _add(simulation: Simulation, type: UnitType, at: Vector2) -> Unit:
	var unit: Unit = Unit.new(type, at, Vector2.RIGHT, PLAYER)
	check(simulation.add_unit(unit), "%s past op %s" % [type.display_name, at])
	return unit


func _clear(simulation: Simulation, area: Rect2i) -> void:
	for unit: Unit in simulation.get_team_units(ENEMY):
		if area.has_point(unit.get_cell()):
			unit.combat.health = 0.0
	for building: Building in simulation.teams[ENEMY].buildings:
		if area.has_point(building.cell):
			building.combat.health = 0.0


func _advance(simulation: Simulation, ticks: int) -> void:
	for i: int in range(ticks):
		simulation.tick()


func _play(simulation: Simulation, runner: MissionRunner, seconds: float) -> void:
	for i: int in range(roundi(seconds / Simulation.TICK_SECONDS)):
		simulation.tick()
		runner.tick()
