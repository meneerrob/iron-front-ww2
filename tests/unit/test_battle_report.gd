extends "res://tests/test_case.gd"
## Gevechtsverslag, uitleg bij de knoppen, wrakken en teruglezen.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const INFANTRY: ProductType.Category = ProductType.Category.INFANTRY
const VEHICLE: ProductType.Category = ProductType.Category.VEHICLE
const BUILDING: ProductType.Category = ProductType.Category.BUILDING


func test_the_report_counts_losses_on_both_sides() -> void:
	var simulation: Simulation = _create()
	var report: BattleReport = BattleReport.new(simulation)
	var tank: Unit = _add(simulation, "m4_sherman", PLAYER)
	for i: int in range(2):
		_add(simulation, "german_infantry", ENEMY).combat.health = 0.0
	tank.combat.health = 0.0
	var building: Building = simulation.teams[ENEMY].buildings[0]
	building.combat.health = 0.0
	simulation.tick()
	check_equal(report.count_losses(PLAYER, VEHICLE), 1, "eigen tank")
	check_equal(report.count_losses(PLAYER, INFANTRY), 0, "geen eigen soldaten")
	check_equal(report.count_losses(ENEMY, INFANTRY), 2, "vijandelijke soldaten")
	check_equal(report.count_losses(ENEMY, BUILDING), 1, "vijandelijk gebouw")
	check_equal(ReportPanel.describe(report, ENEMY), "2 soldaten en 1 gebouw", "samenvatting")
	check_equal(report.get_losses(ENEMY, INFANTRY).values(), [2], "per soort")
	report.close()
	_add(simulation, "german_infantry", ENEMY).combat.health = 0.0
	simulation.tick()
	check_equal(report.count_losses(ENEMY, INFANTRY), 2, "na afloop telt niets meer mee")


func test_the_report_measures_every_half_minute() -> void:
	var simulation: Simulation = _create()
	var report: BattleReport = BattleReport.new(simulation)
	var start: int = report.get_strength(PLAYER)[0]
	_add(simulation, "m4_sherman", PLAYER)
	_add(simulation, "supply_truck", PLAYER)
	for i: int in range(1210):
		simulation.tick()
		report.tick()
	check_equal(Array(report.get_times()), [0, 30, 60], "begin, dertig en zestig seconden")
	check_equal(report.get_strength(PLAYER)[1], start + 800, "alleen wie een wapen heeft telt")
	report.close()
	report.close()
	check_equal(report.samples.size(), 4, "sluiten meet nog één keer")


func test_the_report_survives_saving() -> void:
	var simulation: Simulation = _create()
	var report: BattleReport = BattleReport.new(simulation)
	_add(simulation, "rifle_infantry", PLAYER).combat.health = 0.0
	simulation.tick()
	var state: Dictionary = SaveGames.decode(SaveGames.encode({"report": report.get_state()}))
	var copy: BattleReport = BattleReport.new(simulation)
	copy.restore(state["report"])
	check_equal(copy.get_state(), report.get_state(), "zelfde verslag")
	check(copy.is_complete, "compleet")
	copy.restore({})
	check(not copy.is_complete, "een ouder spel mist het begin")


func test_reports_are_kept_with_the_verdict() -> void:
	var old_path: String = BattleArchive.path
	BattleArchive.path = "user://unit_test_reports.json"
	DirAccess.remove_absolute(BattleArchive.path)
	BattleArchive.judge(BattleArchive.Verdict.RIGHT)
	check(BattleArchive.read().is_empty(), "nog niets om over te oordelen")
	var report: BattleReport = BattleReport.new(_create())
	for i: int in range(BattleArchive.MOST + 2):
		BattleArchive.add({"scenario": "skirmish", "seconds": i}, i % 2 == 0, report)
	BattleArchive.judge(BattleArchive.Verdict.RELAXED)
	var entries: Array = BattleArchive.read()
	check_equal(entries.size(), BattleArchive.MOST, "de oudste gaan weg")
	check_equal(entries[-1]["verdict"], "relaxed", "oordeel bij het laatste gevecht")
	check_equal(entries[-2]["verdict"], "", "en niet bij het vorige")
	check(entries[-1].has_all(["scenario", "has_won", "samples", "enemy_losses"]), "inhoud")
	DirAccess.remove_absolute(BattleArchive.path)
	BattleArchive.path = old_path


func test_every_weapon_tells_what_it_is_good_against() -> void:
	var expected: Dictionary[String, Array] = {
		"units/rifle_infantry": ["infanterie", "voertuigen, geschut en gebouwen"],
		"units/sniper": ["infanterie", "voertuigen, geschut en gebouwen"],
		"units/bazooka_infantry": ["voertuigen", "infanterie"],
		"units/mortar_infantry": ["groepen infanterie en geschut", "voertuigen"],
		"units/m5_stuart": ["lichte voertuigen", "tanks, geschut en gebouwen"],
		"units/m12_gmc": ["groepen infanterie, geschut en gebouwen", "tanks"],
		"buildings/mg_post": ["infanterie", "voertuigen, geschut en gebouwen"],
		"buildings/gun_turret": ["voertuigen", "geschut en gebouwen"],
	}
	for path: String in expected:
		var lines: PackedStringArray = Matchup.describe(load("res://data/%s.tres" % path))
		check(lines.has(Matchup.GOOD + expected[path][0]), "%s: %s" % [path, lines])
		check(lines.has(Matchup.WEAK + expected[path][1]), "%s: %s" % [path, lines])
	check(Matchup.describe(load("res://data/units/supply_truck.tres")).is_empty(), "geen wapen")
	for file: String in DirAccess.get_files_at("res://data/units"):
		var type: UnitType = load("res://data/units".path_join(file)) as UnitType
		if type != null and type.weapon != null:
			check(Matchup.describe(type)[0].begins_with(Matchup.GOOD), "%s is ergens goed in" % file)


func test_radio_messages_can_be_read_again() -> void:
	var scenario: BeachScenario = BeachScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	for i: int in range(600):
		simulation.tick()
		runner.tick()
	check(not runner.messages.is_empty(), "er is iets gezegd")
	var copy: MissionRunner = MissionRunner.new(scenario, simulation)
	copy.restore(SaveGames.decode(SaveGames.encode({"mission": runner.get_state()}))["mission"])
	check_equal(copy.messages.size(), runner.messages.size(), "ook na laden")
	check_equal(copy.messages[0].text, runner.messages[0].text, "zelfde tekst")
	check_equal(copy.messages[0].seconds, runner.messages[0].seconds, "zelfde tijd")
	var old: Dictionary = runner.get_state()
	old.erase("messages")
	copy.restore(old)
	check(copy.messages.is_empty(), "een ouder spel begint met een lege lijst")


func test_wrecks_stay_until_something_needs_the_place() -> void:
	var wreck: Wreck = Wreck.new()
	wreck.setup(Unit.new(load("res://data/units/m4_sherman.tres"), Vector2(5, 5), Vector2.RIGHT, PLAYER), [])
	check(not wreck.is_settled(), "eerst brandt hij nog")
	for i: int in range(600):
		wreck._process(1.0)
	check(wreck.is_settled() and not wreck.is_vanishing(), "na tien minuten ligt hij er nog")
	wreck.vanish()
	check(wreck.is_vanishing(), "tot hij weg moet")
	wreck.free()


func _create() -> Simulation:
	return ScenarioLoader.create_simulation(SkirmishScenario.new(), load(CATALOG_PATH))


func _add(simulation: Simulation, file: String, team: Entity.Team) -> Unit:
	var cell: Vector2i = simulation.find_free_cells(Vector2i(45, 45), 1)[0]
	var unit: Unit = Unit.new(load("res://data/units/%s.tres" % file), cell, Vector2.RIGHT, team)
	check(simulation.add_unit(unit), "%s staat op de kaart" % file)
	return unit
