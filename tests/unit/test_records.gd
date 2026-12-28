extends "res://tests/test_case.gd"
## Medailles en beste tijden, en de kaarten van het vrije gevecht.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const EASY: Difficulty.Level = Difficulty.Level.EASY
const HARD: Difficulty.Level = Difficulty.Level.HARD


func test_the_best_result_per_level_is_kept() -> void:
	_use_test_file()
	check_equal(MissionRecords.get_best_level("beach"), -1, "nog niets gewonnen")
	check(MissionRecords.add("beach", EASY, 700.0, 2), "eerste keer is altijd de snelste")
	check(not MissionRecords.add("beach", EASY, 900.0, 1), "langzamer")
	check(MissionRecords.add("beach", EASY, 600.0, 0), "sneller")
	var record: Dictionary = MissionRecords.get_record("beach", EASY)
	check_equal(record, {"seconds": 600.0, "extras": 2}, "beste tijd en meeste extra doelen")
	MissionRecords.add("beach", HARD, 1500.0, 0)
	check_equal(MissionRecords.get_best_level("beach"), int(HARD), "het zwaarste niveau telt")
	check_equal(MissionRecords.get_record("beach", EASY), record, "makkelijk blijft staan")
	check_equal(MissionRecords.get_best_level("castle"), -1, "andere missie")
	var file: FileAccess = FileAccess.open(MissionRecords.path, FileAccess.WRITE)
	file.store_string("{kapot")
	file.close()
	check_equal(MissionRecords.get_best_level("beach"), -1, "kapot bestand telt als leeg")
	_restore_file()


func test_a_victory_counts_the_extra_goals() -> void:
	_use_test_file()
	var scenario: BeachScenario = BeachScenario.new()
	scenario.difficulty = HARD
	var goals: Array[Objective] = scenario.create_objectives()
	for goal: Objective in goals:
		goal.is_done = true
	goals[-1].is_done = false
	check(goals[-1].is_extra() and not goals[0].is_extra(), "extra doelen staan achteraan")
	var result: MissionResult = MissionResult.save(scenario, goals, 500.0)
	check_equal([result.extras, result.extra_count], [1, 2], "één van de twee")
	check(result.is_fastest and result.level == HARD, "nieuwe beste tijd op dit niveau")
	check_equal(MissionResult.save(TestScenario.new(), goals, 5.0), null, "de testkaart telt niet")
	_restore_file()


func test_every_mission_has_extra_goals() -> void:
	for script: GDScript in Campaign.get_missions():
		var scenario: Scenario = script.new()
		check(scenario.count_extra_objectives() >= 2, scenario.get_title())


func test_each_free_battle_map_works() -> void:
	var keys: Array[String] = []
	for script: GDScript in SkirmishScenario.get_maps():
		var scenario: SkirmishScenario = script.new()
		keys.append(scenario.get_key())
		check_equal(GameSession.find_scenario(scenario.get_key()), script, "opgeslagen spel")
		check(scenario.get_briefing_map() != null, "plaatje van %s" % scenario.get_map_name())
		var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
		check_equal(simulation.units.size(), scenario.create_units().size(), "alle units passen")
		for team: Entity.Team in simulation.teams:
			check(simulation.teams[team].has_base(), "beide partijen hebben een basis")
		var yards: Array[Vector2i] = [
			scenario.layout.get_yard("player") + Vector2i(1, 5),
			scenario.layout.get_yard("enemy") + Vector2i(1, 5),
		]
		var path: Array[Vector2i] = PathFinder.new(simulation.map).find_path(yards[0], yards[1])
		check(not path.is_empty() and path[-1] == yards[1], "tanks kunnen elkaar bereiken")
	check_equal(
		keys,
		["skirmish", "skirmish_river", "skirmish_coast", "skirmish_harbour"] as Array[String], "namen"
	)


func _use_test_file() -> void:
	MissionRecords.path = "user://unit_test_records.json"
	DirAccess.remove_absolute(MissionRecords.path)


func _restore_file() -> void:
	DirAccess.remove_absolute(MissionRecords.path)
	MissionRecords.path = "user://records.json"
