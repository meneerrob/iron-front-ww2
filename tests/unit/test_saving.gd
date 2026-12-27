extends "res://tests/test_case.gd"
## Opslaan en laden, en de moeilijkheid van de computer.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const HEADER: Dictionary = {
	"scenario": "skirmish", "difficulty": 2, "seconds": 754.0, "date": "2026-12-24 12:50:00",
}


## Het belangrijkste: na laden gaat het spel precies zo verder als zonder laden.
func test_a_loaded_game_continues_exactly_the_same() -> void:
	var scenario: FirstStrikeScenario = FirstStrikeScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var ais: Array[AiPlayer] = _create_ais(simulation, scenario)
	var most_projectiles: int = 0
	for minute: int in [1, 5, 8]:
		while ais[0].ticks < minute * 1200:
			_advance(simulation, ais, 1)
		# Kies een druk moment: met granaten in de lucht.
		for i: int in range(1200):
			if not simulation.combat.projectiles.is_empty():
				break
			_advance(simulation, ais, 1)
		most_projectiles = maxi(most_projectiles, simulation.combat.projectiles.size())
		var started: int = Time.get_ticks_usec()
		var text: String = SaveGames.encode(_snapshot(simulation, ais))
		var spent: float = (Time.get_ticks_usec() - started) / 1000.0
		print("  opslaan: %.1f ms, %d units, %d KB" % [
			spent, simulation.units.size(), text.length() / 1024
		])
		check(spent < 50.0, "opslaan mag het spel niet laten haperen: %.1f ms" % spent)
		var data: Dictionary = SaveGames.decode(text)
		var reader: SimulationReader = SimulationReader.new(data["simulation"])
		var copy: Simulation = reader.create_simulation(scenario, load(CATALOG_PATH))
		var copy_ais: Array[AiPlayer] = _create_ais(copy, scenario)
		for i: int in range(copy_ais.size()):
			reader.restore_ai(copy_ais[i], data["ais"][i], copy)
		_check_same(_snapshot(copy, copy_ais), data, "direct na laden, minuut %d" % minute)
		_advance(simulation, ais, 1200)
		_advance(copy, copy_ais, 1200)
		_check_same(
			_snapshot(copy, copy_ais), _snapshot(simulation, ais), "een minuut later, na %d" % minute
		)
	check(most_projectiles > 0, "er is ook met granaten in de lucht opgeslagen")


func test_marches_and_raids_continue_after_loading() -> void:
	var scenario: SkirmishScenario = SkirmishScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var profile: AiProfile = scenario.get_enemy_profile().duplicate()
	profile.flank_chance = 1.0
	profile.first_attack_seconds = 5.0
	profile.first_raid_seconds = 5.0
	var ai: AiPlayer = AiPlayer.new(simulation, ENEMY, profile)
	ai.army.launches = 1
	ai.army.dice = 7
	# Een klaarstaand leger, en een vrachtwagen ver van huis.
	var places: Array[Vector2i] = simulation.find_free_cells(Vector2i(68, 62), 12)
	for i: int in range(places.size()):
		var type: UnitType = profile.scout if i < 2 else profile.infantry
		simulation.add_unit(Unit.new(type, places[i], Vector2.LEFT, ENEMY))
	var truck: UnitType = load("res://data/units/supply_truck.tres")
	simulation.add_unit(Unit.new(truck, Vector2(45, 30), Vector2.RIGHT, PLAYER))
	_advance(simulation, [ai], 300)
	check(not ai.army.marches.is_empty(), "onderweg om de basis heen")
	check(not ai.army.raids.raiders.is_empty(), "op jacht")
	var data: Dictionary = SaveGames.decode(SaveGames.encode(_snapshot(simulation, [ai])))
	var reader: SimulationReader = SimulationReader.new(data["simulation"])
	var copy: Simulation = reader.create_simulation(scenario, load(CATALOG_PATH))
	var copy_ai: AiPlayer = AiPlayer.new(copy, ENEMY, profile)
	reader.restore_ai(copy_ai, data["ais"][0], copy)
	_check_same(_snapshot(copy, [copy_ai]), data, "direct na laden")
	_advance(simulation, [ai], 1200)
	_advance(copy, [copy_ai], 1200)
	_check_same(_snapshot(copy, [copy_ai]), _snapshot(simulation, [ai]), "een minuut later")


func test_who_rides_along_stays_with_the_attack() -> void:
	var scenario: SkirmishScenario = SkirmishScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var ai: AiPlayer = AiPlayer.new(simulation, ENEMY, scenario.get_enemy_profile())
	var cells: Array[Vector2i] = simulation.find_free_cells(Vector2i(68, 62), 2)
	var halftrack: Unit = Unit.new(
		load("res://data/units/sdkfz_251.tres"), cells[0], Vector2.LEFT, ENEMY
	)
	var soldier: Unit = Unit.new(TestScenario.GERMAN, cells[1], Vector2.LEFT, ENEMY)
	simulation.add_unit(halftrack)
	simulation.add_unit(soldier)
	simulation.transport.take_aboard(soldier, halftrack)
	ai.army.attackers = [soldier, halftrack]
	var data: Dictionary = SaveGames.decode(SaveGames.encode(_snapshot(simulation, [ai])))
	var reader: SimulationReader = SimulationReader.new(data["simulation"])
	var copy: Simulation = reader.create_simulation(scenario, load(CATALOG_PATH))
	var copy_ai: AiPlayer = AiPlayer.new(copy, ENEMY, scenario.get_enemy_profile())
	reader.restore_ai(copy_ai, data["ais"][0], copy)
	check_equal(copy_ai.army.attackers.size(), 2, "beiden horen bij de aanval")
	check_equal(copy_ai.army.attackers[1].passengers, [copy_ai.army.attackers[0]], "samen onderweg")


func test_references_to_destroyed_objects_survive() -> void:
	var scenario: SkirmishScenario = SkirmishScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var shooter: Unit = simulation.units[0]
	var victim: Unit = Unit.new(TestScenario.GERMAN, Vector2(30, 30), Vector2.RIGHT, ENEMY)
	victim.combat.health = 0.0
	shooter.combat.target = victim
	var state: Dictionary = SaveGames.decode(
		SaveGames.encode(SimulationWriter.new(simulation).write())
	)
	var reader: SimulationReader = SimulationReader.new(state)
	var copy: Simulation = reader.create_simulation(scenario, load(CATALOG_PATH))
	check_equal(copy.units.size(), simulation.units.size(), "gesneuvelde komt niet terug")
	check(copy.units[0].combat.target.combat.is_dead(), "doel is nog steeds uitgeschakeld")


func test_files_are_checked_before_loading() -> void:
	SaveGames.folder = "user://unit_test_saves"
	var header: Dictionary = HEADER.duplicate()
	header["map"] = SkirmishScenario.new().get_map_hash()
	var state: Dictionary = {"cell": Vector2i(3, 4), "amount": 7, "ratio": 0.1 + 0.2}
	check(SaveGames.write("1", header, state), "schrijven lukt")
	check(SaveGames.is_usable(SaveGames.read_header("1")), "bruikbaar")
	check_equal(SaveGames.read_state("1"), state, "zelfde inhoud en soorten")
	var text: String = SavePanel.describe(SaveGames.read_header("1"))
	check(text.contains("Moeilijk") and text.contains("12:34"), "beschrijving: %s" % text)

	var path: String = SaveGames.folder.path_join("spel_1.json")
	var content: String = FileAccess.get_file_as_string(path)
	_write(path, content.left(content.length() - 9))
	check(SaveGames.read_state("1").is_empty(), "beschadigd bestand geweigerd")
	_write(path, "{kapot")
	check(SaveGames.read_header("1").is_empty(), "onleesbare beschrijving")
	check(SaveGames.read_state("1").is_empty(), "geen spel zonder beschrijving")
	header["map"] = "andere kaart"
	SaveGames.write("1", header, state)
	check(not SaveGames.is_usable(SaveGames.read_header("1")), "kaart is intussen veranderd")
	DirAccess.remove_absolute(path)
	check(SaveGames.read_header("1").is_empty(), "lege plek")
	SaveGames.folder = "user://saves"


func test_difficulty_changes_the_enemy_but_not_the_profile() -> void:
	for scenario: Scenario in [FirstStrikeScenario.new(), SkirmishScenario.new()]:
		var original: AiProfile = scenario.get_enemy_profile()
		var army: int = original.max_army
		var profiles: Array[AiProfile] = []
		for level: Difficulty.Level in Difficulty.NAMES:
			scenario.difficulty = level
			profiles.append(scenario.create_enemy_profile())
			check_equal(profiles[-1].start_credits, original.start_credits, "zelfde startgeld")
		for i: int in range(2):
			check(profiles[i].max_army < profiles[i + 1].max_army, "leger groeit per stap")
			check(
				profiles[i].first_attack_size < profiles[i + 1].first_attack_size,
				"aanval wordt groter"
			)
		check_equal(profiles[1].max_army, army, "gemiddeld blijft gelijk")
		check_equal(original.max_army, army, "origineel onveranderd")


func _create_ais(simulation: Simulation, scenario: Scenario) -> Array[AiPlayer]:
	return [
		AiPlayer.new(simulation, ENEMY, scenario.get_enemy_profile()),
		AiPlayer.new(simulation, PLAYER, load("res://data/ai/medium.tres")),
	]


func _advance(simulation: Simulation, ais: Array[AiPlayer], ticks: int) -> void:
	for i: int in range(ticks):
		simulation.tick()
		for ai: AiPlayer in ais:
			ai.tick()


func _snapshot(simulation: Simulation, ais: Array[AiPlayer]) -> Dictionary:
	var writer: SimulationWriter = SimulationWriter.new(simulation)
	return {"ais": ais.map(writer.write_ai), "simulation": writer.write()}


## Toont bij verschil alleen de eerste afwijkende plek.
func _check_same(first: Dictionary, second: Dictionary, message: String) -> void:
	if first == second:
		check(true, message)
		return
	var actual: String = var_to_str(first)
	var expected: String = var_to_str(second)
	var at: int = 0
	while at < mini(actual.length(), expected.length()) and actual[at] == expected[at]:
		at += 1
	var from: int = maxi(0, at - 160)
	check(false, "%s\n  is:   %s\n  moet: %s" % [
		message, actual.substr(from, 240), expected.substr(from, 240)
	])


func _write(path: String, content: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(content)
	file.close()


## Vóór 0.18.1 hadden gebouwen geen erf en konden ze strak achter elkaar staan.
func test_old_saves_keep_buildings_without_yards() -> void:
	var scenario: SkirmishScenario = SkirmishScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var state: Dictionary = SimulationWriter.new(simulation).write()
	var yard: Building = simulation.teams[PLAYER].buildings[0]
	for entry: Dictionary in state["entities"]:
		entry.erase("has_yard")
	var copy: Simulation = SimulationReader.new(state).create_simulation(scenario, load(CATALOG_PATH))
	var restored: Building = copy.teams[PLAYER].buildings[0]
	check_equal(restored.get_area(), Rect2i(yard.cell, yard.type.footprint), "geen erf")
	check_equal(copy.map.get_occupant(yard.cell + Vector2i(0, 3)), null, "de grond ervoor blijft vrij")
	check(yard.has_yard and not restored.has_yard, "alleen nieuwe gebouwen krijgen een erf")
