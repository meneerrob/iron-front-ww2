extends "res://tests/test_case.gd"
## Missies van de campagne: landing, verloop, uitleg en vrijspelen.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const LANDED: int = 22


func test_everything_on_the_beach_fits_and_can_be_reached() -> void:
	for level: Difficulty.Level in Difficulty.NAMES:
		var scenario: BeachScenario = BeachScenario.new()
		scenario.difficulty = level
		var simulation: Simulation = _create(scenario)
		check_equal(simulation.map.obstacles.size(), scenario.create_obstacles().size(), "decor")
		check_equal(simulation.units.size(), scenario.create_units().size(), "units")
		check_equal(
			simulation.teams[ENEMY].buildings.size(), scenario.create_buildings().size(), "gebouwen"
		)
		var finder: PathFinder = PathFinder.new(simulation.map)
		var starts: Array[Vector2i] = scenario.layout.get_landing_cells()
		starts.append(scenario.layout.get_reinforcement_cell())
		for start: Vector2i in starts:
			check(simulation.map.is_walkable(start), "aanleggen op %s" % start)
			check(not simulation.map.is_walkable(start - Vector2i(2, 0)), "boot ligt in zee")
			for unit: Unit in simulation.units:
				var path: Array[Vector2i] = finder.find_path(start, unit.get_cell())
				var is_reached: bool = not path.is_empty() and path[-1] == unit.get_cell()
				check(is_reached, "geen route van %s naar %s" % [start, unit.get_cell()])


func test_difficulty_changes_the_number_of_enemies() -> void:
	var counts: Array[int] = []
	for level: Difficulty.Level in Difficulty.NAMES:
		var scenario: BeachScenario = BeachScenario.new()
		scenario.difficulty = level
		counts.append(scenario.create_units().size())
	check(counts[0] < counts[1] and counts[1] < counts[2], "steeds meer vijanden: %s" % [counts])


func test_landing_craft_bring_everyone_ashore_and_leave() -> void:
	var simulation: Simulation = _create(BeachScenario.new())
	check(simulation.get_team_units(PLAYER).is_empty(), "nog niemand aan land")
	check_equal(simulation.landing.crafts.size(), 3, "drie boten")
	check(simulation.landing.has_cargo(), "aan boord")
	_advance(simulation, null, 20 * 25)
	check(not simulation.landing.has_cargo(), "iedereen is uitgestapt")
	var landed: int = simulation.get_team_units(PLAYER).size()
	check(landed > LANDED - 5, "bijna iedereen leeft nog: %d" % landed)
	check(simulation.landing.crafts.is_empty(), "boten zijn weer weg")


func test_a_medic_lands_but_cannot_win_alone() -> void:
	var simulation: Simulation = _create(BeachScenario.new())
	_advance(simulation, null, 20 * 15)
	var fighters: Array[Unit] = simulation.get_team_units(PLAYER).filter(
		func(unit: Unit) -> bool: return unit.type.weapon != null
	)
	check_equal(
		simulation.get_team_units(PLAYER).size() - fighters.size(), 2, "één hospik en één engineer aan land"
	)
	for unit: Unit in fighters:
		unit.combat.health = 0.0
	simulation.tick()
	check_equal(
		BeachScenario.new().get_outcome(simulation), Scenario.Outcome.LOST, "alleen hospik en engineer over"
	)


func test_a_ship_fires_on_the_beach_without_a_command_post() -> void:
	var simulation: Simulation = _create(BeachScenario.new())
	check(simulation.artillery.is_ready(PLAYER), "schip ligt klaar")
	check(not simulation.artillery.is_available(ENEMY), "alleen voor de speler")
	var bunker: Building = simulation.teams[ENEMY].buildings.filter(
		func(building: Building) -> bool: return building.type == BeachScenario.BUNKER
	)[0]
	simulation.execute(ArtilleryCommand.new(PLAYER, Vector2i(bunker.position)))
	check_equal(simulation.barrages.size(), 1, "granaten onderweg")
	check(not BeachScenario._is_under_fire(simulation), "geen waarschuwing voor eigen granaten")
	check(not simulation.artillery.is_ready(PLAYER), "daarna eerst laden")
	_advance(simulation, null, 20 * 8)
	check(bunker.combat.health < bunker.type.max_health * 0.7, "bunker heeft flinke schade")
	check(not _create(BridgeheadScenario.new()).artillery.is_available(PLAYER), "alleen in missie 1")


func test_the_beach_is_won_when_every_enemy_is_gone() -> void:
	var simulation: Simulation = _create(BeachScenario.new())
	var runner: MissionRunner = MissionRunner.new(BeachScenario.new(), simulation)
	var results: Array[bool] = []
	runner.finished.connect(results.append)
	_advance(simulation, runner, 20 * 15)
	check(results.is_empty(), "nog bezig")
	_destroy(simulation, ENEMY)
	_advance(simulation, runner, 10)
	check_equal(results, [true] as Array[bool], "één keer gewonnen")
	check(runner.objectives.all(func(goal: Objective) -> bool: return goal.is_done), "doelen")


func test_reinforcements_come_once_and_then_it_is_over() -> void:
	var simulation: Simulation = _create(BeachScenario.new())
	var runner: MissionRunner = MissionRunner.new(BeachScenario.new(), simulation)
	var results: Array[bool] = []
	runner.finished.connect(results.append)
	_advance(simulation, runner, 20 * 25)
	_destroy(simulation, PLAYER)
	_advance(simulation, runner, 10)
	check(simulation.landing.has_cargo(), "versterking is onderweg")
	check(results.is_empty(), "dus nog niet verloren")
	_advance(simulation, runner, 20 * 15)
	check(simulation.get_team_units(PLAYER).size() > 0, "versterking is geland")
	_destroy(simulation, PLAYER)
	_advance(simulation, runner, 20)
	check_equal(results, [false] as Array[bool], "tweede keer is verloren")


func test_the_counter_attack_leaves_after_the_exit_is_taken() -> void:
	var simulation: Simulation = _create(BeachScenario.new())
	var runner: MissionRunner = MissionRunner.new(BeachScenario.new(), simulation)
	_advance(simulation, runner, 20 * 10)
	for entity: Entity in _get_entities(simulation, ENEMY):
		if entity.position.x < 35.0:
			entity.combat.health = 0.0
	_advance(simulation, runner, 20 * 17)
	var advancing: int = simulation.get_team_units(ENEMY).filter(
		func(unit: Unit) -> bool: return unit.combat.is_assaulting()
	).size()
	check(advancing >= 4, "tegenaanval onderweg: %d" % advancing)


func test_the_first_mission_can_be_won_without_the_extras() -> void:
	var scenario: BeachScenario = BeachScenario.new()
	var simulation: Simulation = _create(scenario)
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	var results: Array[bool] = []
	runner.finished.connect(results.append)
	_advance(simulation, runner, 20 * 15)
	_clear_except(simulation, [BeachScenario.MORTAR_AREA, BeachScenario.SIEGE_FARM])
	_advance(simulation, runner, 10)
	check(results.is_empty(), "er moet iemand bij de commandopost staan")
	simulation.add_unit(Unit.new(TestScenario.SHERMAN, Vector2i(86, 33), Vector2.RIGHT))
	_advance(simulation, runner, 40)
	check_equal(results, [true] as Array[bool], "gewonnen zonder extra doelen")
	check(not runner.objectives[-1].is_done, "extra doel staat nog open")


func test_the_mortars_stop_and_the_paratroopers_join() -> void:
	var scenario: BeachScenario = BeachScenario.new()
	var simulation: Simulation = _create(scenario)
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	_advance(simulation, runner, 20 * 15)
	_clear_except(simulation, [BeachScenario.EAST_POST, BeachScenario.VILLAGE])
	for cell: Vector2i in [Vector2i(74, 11), Vector2i(82, 78)]:
		simulation.add_unit(Unit.new(TestScenario.SHERMAN, cell, Vector2.RIGHT))
	var before: int = simulation.get_team_units(PLAYER).size()
	_advance(simulation, runner, 60)
	var joined: int = simulation.get_team_units(PLAYER).size() - before
	check(joined >= 8, "parachutisten vechten mee: %d" % joined)
	check(simulation.zones[1].is_held(), "mortierstelling is veroverd")
	var shells: Array[Barrage] = []
	simulation.barrage_added.connect(shells.append)
	_advance(simulation, runner, 20 * roundi(BeachScenario.FIRST_SALVO))
	check(shells.is_empty(), "geen granaten meer")


## Ook met boten op zee en gebeurtenissen die nog moeten komen.
func test_a_loaded_mission_continues_exactly_the_same() -> void:
	var scenario: BeachScenario = BeachScenario.new()
	var simulation: Simulation = _create(scenario)
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	for ticks: int in [130, 900]:
		_advance(simulation, runner, ticks)
		var data: Dictionary = SaveGames.decode(SaveGames.encode(_snapshot(simulation, runner)))
		var reader: SimulationReader = SimulationReader.new(data["simulation"])
		var copy: Simulation = reader.create_simulation(scenario, load(CATALOG_PATH))
		var copy_runner: MissionRunner = MissionRunner.new(scenario, copy)
		copy_runner.restore(data["mission"])
		check(_snapshot(copy, copy_runner) == data, "direct na laden, tik %d" % ticks)
		_advance(simulation, runner, 600)
		_advance(copy, copy_runner, 600)
		check(_snapshot(copy, copy_runner) == _snapshot(simulation, runner), "later, %d" % ticks)


func test_the_bridgehead_has_a_short_build_menu() -> void:
	var faction: Faction = load("res://data/factions/usa.tres")
	var names: Array[String] = BridgeheadScenario.new().get_available_products()
	var limited: Faction = faction.limited_to(names)
	check_equal(limited.buildings.size() + limited.units.size(), names.size(), "alles bestaat")
	check(limited.units.size() < faction.units.size(), "minder dan normaal")
	check(not limited.units.has(TestScenario.SHERMAN), "geen zware tanks")
	check(limited.units.has(BridgeheadScenario.HALFTRACK), "wel een halftrack")
	check(not limited.units.has(BridgeheadScenario.MORTAR), "nog geen mortieren te maken")
	var given: Array[Unit] = BridgeheadScenario.new().create_units().filter(
		func(unit: Unit) -> bool: return unit.type == BridgeheadScenario.MORTAR
	)
	check_equal(given.size(), 2, "wel twee bij het begin")
	for later: Scenario in [VillageScenario.new(), LastStandScenario.new()]:
		check(not later.get_later_products().has("m3_halftrack"), "ook in missie 3 en 4")
	check_equal(faction.limited_to([]), faction, "zonder lijst blijft alles beschikbaar")


func test_the_bridgehead_sends_new_mortars_for_the_attack() -> void:
	var scenario: BridgeheadScenario = BridgeheadScenario.new()
	for level: Difficulty.Level in Difficulty.NAMES:
		scenario.difficulty = level
		check(scenario.create_enemy_profile().mortar == null, "ook de vijand maakt ze hier niet")
	var simulation: Simulation = _create(scenario)
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	var count: Callable = func() -> int:
		return simulation.get_team_units(PLAYER).filter(
			func(unit: Unit) -> bool: return unit.type == BridgeheadScenario.MORTAR
		).size()
	_advance(simulation, runner, 400)
	check_equal(count.call(), 2, "eerst alleen die van het begin")
	for unit: Unit in simulation.get_team_units(ENEMY):
		unit.combat.health = 0.0
	for cell: Vector2i in simulation.find_free_cells(Vector2i(122, 28), 3):
		simulation.add_unit(Unit.new(TestScenario.RIFLEMAN, cell, Vector2.RIGHT, PLAYER))
	_advance(simulation, runner, 400)
	check_equal(count.call(), 6, "bij de aanval op de basis vier erbij")


func test_every_mission_unlocks_a_little_more() -> void:
	var expected: Dictionary[String, Array] = {
		"beach": [],
		"bridgehead": [
			"power_plant", "supply_depot", "barracks", "war_factory", "mg_post", "rifle_infantry",
			"bazooka_infantry", "m8_greyhound", "m3_halftrack", "supply_truck",
		],
		"village": ["ammunition_depot", "gun_turret", "mortar_infantry", "m5_stuart"],
		"last_stand": ["first_aid_post", "medic", "m4_sherman"],
		"forest": ["engineering_centre", "engineer", "sniper"],
		"station": ["command_post"],
		"airfield": ["anti_air_gun", "m12_gmc"],
		"castle": ["radar_post", "p47"],
	}
	var total: int = 0
	for key: String in expected:
		var names: Array = Campaign.get_new_products(key).map(
			func(product: ProductType) -> String:
				return product.resource_path.get_file().get_basename()
		)
		total += names.size()
		names.sort()
		expected[key].sort()
		check_equal(names, expected[key], key)
	var faction: Faction = Campaign.FACTION
	check_equal(total, faction.buildings.size() + faction.units.size(), "alles komt een keer vrij")
	check(Campaign.get_new_products("skirmish").is_empty(), "niet buiten de campagne")


func test_the_bridgehead_enemy_attacks_without_tanks() -> void:
	var scenario: BridgeheadScenario = BridgeheadScenario.new()
	var simulation: Simulation = _create(scenario)
	var ai: AiPlayer = AiPlayer.new(simulation, ENEMY, scenario.create_enemy_profile(), scenario)
	var sizes: Array[int] = []
	ai.army.attack_launched.connect(sizes.append)
	for i: int in range(20 * 540):
		simulation.tick()
		ai.tick()
	check(not sizes.is_empty(), "valt aan")
	check(ai.base.skipped.is_empty(), "elk gebouw past: %s" % [ai.base.skipped])
	for unit: Unit in simulation.get_team_units(ENEMY):
		check(unit.type.armor != WeaponType.Armor.HEAVY, "geen zware tanks")


func test_everything_at_the_bridgehead_fits_and_can_be_reached() -> void:
	var scenario: BridgeheadScenario = BridgeheadScenario.new()
	var simulation: Simulation = _create(scenario)
	check_equal(simulation.map.obstacles.size(), scenario.create_obstacles().size(), "decor")
	check_equal(simulation.units.size(), scenario.create_units().size(), "units")
	check_equal(
		simulation.teams[ENEMY].buildings.size() + simulation.teams[PLAYER].buildings.size(),
		scenario.create_buildings().size(), "gebouwen"
	)
	var finder: PathFinder = PathFinder.new(simulation.map)
	var start: Vector2i = Vector2i(scenario.get_start_cell())
	for unit: Unit in simulation.units:
		var path: Array[Vector2i] = finder.find_path(start, unit.get_cell())
		if unit.shelter != null:
			check(unit.shelter.distance_from(path[-1]) <= Unit.SHELTER_REACH, "naar het huis van %s" % unit.get_cell())
			continue
		check(not path.is_empty() and path[-1] == unit.get_cell(), "route naar %s" % unit.get_cell())
	var base: Vector2i = scenario.layout.get_yard("enemy") + Vector2i(-2, 4)
	var bridges: Array[bool] = []
	for route: Vector2i in [scenario.NORTH_ROUTE, scenario.SOUTH_ROUTE]:
		var path: Array[Vector2i] = finder.find_path(base, route)
		check(not path.is_empty() and path[-1] == route, "aanvalsroute naar %s" % route)
		bridges.append(path.any(func(cell: Vector2i) -> bool: return cell.x == 75 and cell.y > 45))
	check_equal(bridges, [false, true] as Array[bool], "elke route heeft een eigen brug")


func test_the_southern_post_closes_a_bridge() -> void:
	var scenario: BridgeheadScenario = BridgeheadScenario.new()
	var simulation: Simulation = _create(scenario)
	var army: ArmyCommander = ArmyCommander.new(simulation, ENEMY, scenario.create_enemy_profile())
	scenario.direct_army(simulation, army)
	check_equal(army.routes.size(), 2, "eerst over beide bruggen")
	for entity: Entity in _get_entities(simulation, ENEMY):
		if BridgeheadScenario.SOUTH_POST.has_point(Vector2i(entity.position)):
			entity.combat.health = 0.0
	_advance(simulation, null, 40)
	check_equal(army.routes.size(), 2, "leeg is nog niet veroverd")
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	simulation.add_unit(Unit.new(TestScenario.RIFLEMAN, Vector2i(79, 56), Vector2.RIGHT, PLAYER))
	_advance(simulation, runner, 60)
	scenario.direct_army(simulation, army)
	check(runner.objectives[3].is_done, "extra doel gehaald")
	check_equal(army.routes.size(), 2, "de versterking is nog onderweg")
	var halftracks: Array[Unit] = simulation.get_team_units(PLAYER).filter(
		func(unit: Unit) -> bool: return unit.type == BridgeheadScenario.HALFTRACK
	)
	check_equal(halftracks.size(), 1, "één halftrack")
	check_equal(halftracks[0].passengers.size(), 8, "acht man aan boord")
	# Halverwege opslaan en laden mag niets veranderen.
	_advance(simulation, runner, 200)
	var data: Dictionary = SimulationWriter.new(simulation).write()
	var copy: Simulation = SimulationReader.new(data).create_simulation(scenario, load(CATALOG_PATH))
	var copy_runner: MissionRunner = MissionRunner.new(scenario, copy)
	copy_runner.restore(runner.get_state())
	for pair: Array in [[simulation, runner], [copy, copy_runner]]:
		_advance(pair[0], pair[1], 20 * 60)
		var men: Array[Unit] = (pair[0] as Simulation).get_team_units(PLAYER).filter(
			func(unit: Unit) -> bool: return unit.shelter != null
		)
		check_equal(men.size(), 8, "acht man in de huizen")
		for unit: Unit in men:
			check(unit.type in [scenario.RIFLEMAN, scenario.BAZOOKA], "alleen geweren en bazooka's")
			check(unit.shelter.occupants.size() == 4, "vier per huis")
		army.routes.clear()
		scenario.direct_army(pair[0], army)
		check_equal(army.routes, [scenario.NORTH_ROUTE] as Array[Vector2i], "alleen nog het noorden")
	var inside: Array[Unit] = simulation.get_team_units(PLAYER).filter(
		func(unit: Unit) -> bool: return unit.shelter != null
	)
	simulation.execute(MoveCommand.new(inside, Vector2i(60, 57)))
	_advance(simulation, runner, 200)
	scenario.direct_army(simulation, army)
	check_equal(army.routes.size(), 2, "zonder bewaking is de brug weer open")
	check(runner.messages[-1].text.contains("zijn leeg"), "waarschuwing")


func test_without_houses_the_relief_holds_the_southern_post() -> void:
	var scenario: BridgeheadScenario = BridgeheadScenario.new()
	var simulation: Simulation = _create(scenario)
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	for entity: Entity in _get_entities(simulation, ENEMY):
		if scenario.SOUTH_HOUSES.merge(scenario.SOUTH_POST).has_point(Vector2i(entity.position)):
			entity.combat.health = 0.0
	for house: Obstacle in BridgeheadScenario._get_south_houses(simulation):
		house.combat.health = 0.0
	var scout: Unit = Unit.new(TestScenario.RIFLEMAN, Vector2i(79, 56), Vector2.RIGHT, PLAYER)
	simulation.add_unit(scout)
	_advance(simulation, runner, 60)
	scout.combat.health = 0.0
	_advance(simulation, runner, 20 * 60)
	check(BridgeheadScenario._get_south_houses(simulation).is_empty(), "alle huizen zijn weg")
	check(BridgeheadScenario._is_south_guarded(simulation), "soldaten bij de post")


func test_without_fuel_no_more_scout_cars() -> void:
	var scenario: BridgeheadScenario = BridgeheadScenario.new()
	var simulation: Simulation = _create(scenario)
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	var ai: AiPlayer = AiPlayer.new(simulation, ENEMY, scenario.create_enemy_profile(), scenario)
	_advance(simulation, runner, 20)
	check(not runner.objectives[4].is_done, "de opslag staat er nog")
	for building: Building in simulation.teams[ENEMY].buildings.duplicate():
		if building.type == BridgeheadScenario.FUEL_DUMP:
			building.combat.health = 0.0
	var scouts: Array[int] = [_count_scouts(simulation), 0]
	for i: int in range(20 * 420):
		simulation.tick()
		runner.tick()
		ai.tick()
		scouts[1] = maxi(scouts[1], _count_scouts(simulation))
	check(runner.objectives[4].is_done, "extra doel gehaald")
	check(simulation.teams[ENEMY].owns(load("res://data/buildings/german_war_factory.tres")), "fabriek")
	check_equal(scouts[1], scouts[0], "geen nieuwe pantserwagens")


func test_only_easy_attacks_grow_a_little_more() -> void:
	var sizes: Array[int] = []
	for level: Difficulty.Level in Difficulty.NAMES:
		var scenario: BridgeheadScenario = BridgeheadScenario.new()
		scenario.difficulty = level
		var profile: AiProfile = scenario.create_enemy_profile()
		check(profile.max_army >= profile.max_attack_size, "leger groot genoeg")
		sizes.append(profile.max_attack_size)
	check_equal(sizes, [8, 9, 18] as Array[int], "grootste aanval")


func test_attacks_on_hard_keep_coming() -> void:
	var scenario: BridgeheadScenario = BridgeheadScenario.new()
	scenario.difficulty = Difficulty.Level.HARD
	var simulation: Simulation = _create(scenario)
	var ai: AiPlayer = AiPlayer.new(simulation, ENEMY, scenario.create_enemy_profile(), scenario)
	var sizes: Array[int] = []
	ai.army.attack_launched.connect(sizes.append)
	var fighting: int = 0
	for i: int in range(20 * 860):
		simulation.tick()
		ai.tick()
		# Niemand speelt hier mee: elke aanval wordt na anderhalve minuut afgeslagen.
		if ai.army.attackers.is_empty():
			fighting = 0
		else:
			fighting += 1
		if fighting > 20 * 90:
			for unit: Unit in ai.army.attackers:
				unit.combat.health = 0.0
	check(sizes.size() >= 3, "ook na de tweede aanval gaat het door: %s" % [sizes])


func test_missions_unlock_one_by_one() -> void:
	Campaign.path = "user://unit_test_campaign.json"
	DirAccess.remove_absolute(Campaign.path)
	check(Campaign.is_unlocked(0) and not Campaign.is_unlocked(1), "alleen de eerste missie")
	Campaign.complete("first_strike")
	check(not Campaign.is_unlocked(1), "een losse missie telt niet")
	Campaign.complete("beach")
	Campaign.complete("beach")
	check(Campaign.is_completed("beach") and Campaign.is_unlocked(1), "tweede missie is vrij")
	check_equal(Campaign.get_next("beach"), BridgeheadScenario, "volgende missie")
	check_equal(Campaign.get_next("bridgehead"), VillageScenario, "derde missie")
	check_equal(Campaign.get_next("last_stand"), ForestScenario, "vijfde missie")
	check_equal(Campaign.get_next("station"), AirfieldScenario, "daarna het vliegveld")
	check_equal(Campaign.get_next("airfield"), CastleScenario, "en het kasteel")
	check_equal(Campaign.get_next("castle"), null, "de campagne houdt op")
	check_equal(Campaign.get_next("skirmish"), null, "vrij gevecht hoort er niet bij")
	var file: FileAccess = FileAccess.open(Campaign.path, FileAccess.WRITE)
	file.store_string("{kapot")
	file.close()
	check(not Campaign.is_unlocked(1), "kapot bestand telt als leeg")
	DirAccess.remove_absolute(Campaign.path)
	Campaign.path = "user://campaign.json"


func test_tutorial_follows_what_the_player_does() -> void:
	var simulation: Simulation = _create(BeachScenario.new())
	var selection: Selection = Selection.new()
	var camera: RtsCamera = RtsCamera.new()
	var steps: Array[TutorialStep] = BeachScenario.new().create_tutorial()
	var guide: TutorialGuide = TutorialGuide.new(steps, simulation, selection, camera)
	guide.report_command(MoveCommand.new([], Vector2i.ZERO))
	guide.update()
	check_equal(guide.index, 0, "wacht op de camera")
	camera.position += Vector2(900, 0)
	guide.update()
	check_equal(guide.index, 1, "camera bewogen")
	camera.zoom *= 1.4
	guide.update()
	_advance(simulation, null, 20 * 25)
	selection.replace(simulation.get_team_units(PLAYER))
	guide.update()
	check_equal(guide.index, 3, "soldaten gekozen")
	guide.update()
	check_equal(guide.index, 3, "een eerder bevel telt niet mee")
	guide.report_command(MoveCommand.new([], Vector2i.ZERO))
	guide.update()
	check_equal(guide.index, 4, "bevel gegeven")
	guide.skip()
	check_equal(guide.get_step(), null, "uitleg overgeslagen")
	guide.update()
	camera.free()


func test_the_village_maps_fit_and_can_be_reached() -> void:
	var centers: Dictionary[String, Vector2i] = {
		"village": VillageScenario.SQUARE_CENTER, "last_stand": LastStandScenario.SQUARE_CENTER,
	}
	for level: Difficulty.Level in Difficulty.NAMES:
		for scenario: MissionScenario in [VillageScenario.new(), LastStandScenario.new()]:
			scenario.difficulty = level
			var label: String = scenario.get_key()
			var simulation: Simulation = _create(scenario)
			var placed: int = simulation.teams[PLAYER].buildings.size()
			placed += simulation.teams[ENEMY].buildings.size()
			# In het dorp zitten er daarnaast nog bewakers in de huizen bij het verzet.
			var extra: int = simulation.units.size() - scenario.create_units().size()
			check(extra > 0 if label == "village" else extra == 0, label)
			check_equal(placed, scenario.create_buildings().size(), label)
			check_equal(simulation.map.obstacles.size(), scenario.create_obstacles().size(), label)
			check_equal(simulation.supply_points.size(), 7 if label == "village" else 4, label)
			check(not simulation.teams[PLAYER].has_low_power(), "%s heeft stroom" % label)
			var finder: PathFinder = PathFinder.new(simulation.map)
			for place: String in ["north", "west"] + (["resistance"] if label == "village" else ["east", "south"]):
				var path: Array[Vector2i] = finder.find_path(
					scenario.layout.get_entry(place), centers[label]
				)
				check(path[-1] == centers[label], "%s: route %s" % [label, place])


func test_the_village_is_won_by_holding_the_square() -> void:
	var scenario: VillageScenario = VillageScenario.new()
	var simulation: Simulation = _create(scenario)
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	var results: Array[bool] = []
	runner.finished.connect(results.append)
	_destroy(simulation, ENEMY)
	_advance(simulation, runner, 20 * 5)
	check_equal(runner.get_status(), null, "nog niemand op het plein")
	var group: Array[UnitType] = []
	for i: int in range(24):
		group.append(TestScenario.SHERMAN)
	simulation.spawn_group(PLAYER, group, Vector2i(63, 73), Vector2i(63, 73))
	_advance(simulation, runner, 20 * 6)
	check(simulation.zones[0].elapsed > 1.0, "klok loopt")
	check(runner.get_status() != null, "teller in beeld")
	for i: int in range(20 * 150):
		if not results.is_empty():
			break
		_advance(simulation, runner, 1)
	check_equal(results, [true] as Array[bool], "gewonnen na de tegenaanval")


func test_a_zone_pauses_when_contested_and_resets_when_left() -> void:
	var simulation: Simulation = _create(VillageScenario.new())
	_destroy(simulation, ENEMY)
	_destroy(simulation, PLAYER)
	simulation.tick()
	var zone: ZoneHold = simulation.zones[0]
	var spot: Vector2 = VillageScenario.SQUARE_CENTER
	var holder: Unit = Unit.new(TestScenario.RIFLEMAN, spot, Vector2.RIGHT, PLAYER)
	simulation.add_unit(holder)
	_advance(simulation, null, 40)
	var before: float = zone.elapsed
	check(before > 1.8, "loopt: %.2f" % before)
	var enemy: Unit = Unit.new(TestScenario.GERMAN, Vector2(62, 53), Vector2.RIGHT, ENEMY)
	simulation.add_unit(enemy)
	_advance(simulation, null, 20)
	check_equal(zone.elapsed, before, "vijand in het dorp zet de klok stil")
	enemy.combat.health = 0.0
	holder.combat.health = 0.0
	_advance(simulation, null, 2)
	check_equal(zone.elapsed, 0.0, "verlaten plein begint opnieuw")


func test_waves_arrive_and_the_square_can_be_lost() -> void:
	var scenario: LastStandScenario = LastStandScenario.new()
	var simulation: Simulation = _create(scenario)
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	var results: Array[bool] = []
	runner.finished.connect(results.append)
	var observers: int = count_enemies(simulation)
	_advance(simulation, runner, 20 * 65)
	check_equal(count_enemies(simulation), observers, "rust in de voorbereiding")
	check(runner.get_status().text.contains("0:1"), "telt af: %s" % runner.get_status().text)
	_advance(simulation, runner, 20 * 11)
	check_equal(count_enemies(simulation) - observers, scenario.get_waves()[0].types.size(), "eerste golf")
	for unit: Unit in simulation.get_team_units(PLAYER):
		unit.combat.health = 0.0
	for building: Building in simulation.teams[PLAYER].buildings:
		if building.type.weapon != null:
			building.combat.health = 0.0
	for i: int in range(20 * 150):
		if not results.is_empty():
			break
		_advance(simulation, runner, 1)
	check_equal(results, [false] as Array[bool], "verloren als niemand het plein verdedigt")


func test_the_last_stand_is_won_after_the_last_wave() -> void:
	var scenario: LastStandScenario = LastStandScenario.new()
	var simulation: Simulation = _create(scenario)
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	var results: Array[bool] = []
	runner.finished.connect(results.append)
	var relief: Array[Unit] = []
	var spawned: Array[Unit] = []
	simulation.unit_added.connect(
		func(unit: Unit) -> void:
			if unit.team == ENEMY:
				spawned.append(unit)
			elif unit.type == TestScenario.SHERMAN:
				relief.append(unit)
	)
	for second: int in range(1600):
		_destroy(simulation, ENEMY)
		_advance(simulation, runner, 20)
		if not results.is_empty():
			break
	var expected: int = 0
	for wave: EnemyWave in scenario.get_waves():
		expected += wave.types.size()
	check_equal(spawned.size(), expected, "alle golven zijn gekomen")
	check(relief.size() >= 3, "de Shermans zijn er")
	check_equal(results, [true] as Array[bool], "gewonnen")


func test_the_crossroads_and_the_resistance_help_in_the_village() -> void:
	var scenario: VillageScenario = VillageScenario.new()
	var simulation: Simulation = _create(scenario)
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	for entity: Entity in _get_entities(simulation, ENEMY):
		if not VillageScenario.VILLAGE.has_point(Vector2i(entity.position)):
			entity.combat.health = 0.0
	simulation.tick()
	for place: String in ["north", "resistance"]:
		var cell: Vector2i = scenario.layout.get_entry(place)
		if place == "north":
			cell = VillageScenario.CROSSROADS.get_center()
		simulation.spawn_group(PLAYER, [TestScenario.SHERMAN] as Array[UnitType], cell, cell)
	var mortars: Callable = func() -> int:
		return simulation.get_team_units(ENEMY).filter(
			func(unit: Unit) -> bool: return unit.type == VillageScenario.MORTAR
		).size()
	var before: int = mortars.call()
	_advance(simulation, runner, 20 * 15)
	check(simulation.zones[1].is_held() and simulation.zones[2].is_held(), "beide plekken bezet")
	check(simulation.teams[PLAYER].credits >= 5000 + VillageScenario.RESISTANCE_CREDITS, "voorraad")
	check(mortars.call() < before, "mortieren geraakt: %d van %d" % [mortars.call(), before])
	var count: int = count_enemies(simulation)
	scenario._refill(simulation, 1)
	check_equal(count_enemies(simulation), count, "geen verse troepen meer")


func test_the_houses_around_the_resistance_are_held() -> void:
	for level: Difficulty.Level in Difficulty.NAMES:
		var scenario: VillageScenario = VillageScenario.new()
		scenario.difficulty = level
		var simulation: Simulation = _create(scenario)
		var houses: Array[Obstacle] = VillageScenario.get_guard_houses(simulation)
		check_equal(houses.size(), VillageScenario.GUARD_HOUSES, "vier huizen")
		for house: Obstacle in houses:
			check_equal(house.team, ENEMY, "van de vijand")
			check(house.occupants.size() >= VillageScenario.HOUSE_GUARDS[level], "bezetting")
			check(
				not house.type.resource_path.contains(VillageScenario.RESISTANCE_HOUSE),
				"niet de hoeve van het verzet"
			)
		for unit: Unit in simulation.get_team_units(ENEMY):
			if unit.shelter == null and VillageScenario.RESISTANCE_FARM.has_point(unit.get_cell()):
				unit.combat.health = 0.0
		var cell: Vector2i = scenario.layout.get_entry("resistance")
		var friend: Unit = Unit.new(TestScenario.RIFLEMAN, cell, Vector2.RIGHT, PLAYER)
		check(simulation.add_unit(friend), "eigen soldaat bij de hoeve")
		_advance(simulation, null, 5)
		check(not simulation.zones[2].is_held(), "eerst de huizen leeg")


func test_the_village_keeps_attacking_until_it_is_empty() -> void:
	var scenario: VillageScenario = VillageScenario.new()
	var simulation: Simulation = _create(scenario)
	check(scenario.get_later_products().has("m4_sherman"), "geen Sherman te bouwen")
	check(
		simulation.units.all(func(unit: Unit) -> bool: return unit.type != TestScenario.SHERMAN),
		"en ook niet aan het begin"
	)
	check(not LastStandScenario.new().get_later_products().has("m4_sherman"), "wel in missie 4")
	check(
		scenario.get_raid_types(2).size() > scenario.get_raid_types(3).size(), "derde is een offensief"
	)
	for i: int in [0, 2, 30]:
		var before: int = simulation.get_team_units(ENEMY).size()
		scenario._send_raid(simulation, i)
		var group: Array[Unit] = simulation.get_team_units(ENEMY).slice(before)
		var count: int = group.size()
		for unit: Unit in group:
			count += unit.passengers.size()
		check_equal(count, scenario.get_raid_types(i).size(), "aanval %d is er" % i)
		check(
			group.filter(func(unit: Unit) -> bool: return not unit.combat.is_aboard).all(
				func(unit: Unit) -> bool: return unit.movement.march_id > 0
			), "blijft bij elkaar"
		)
	for entity: Entity in _get_entities(simulation, ENEMY):
		if VillageScenario.VILLAGE.has_point(Vector2i(entity.position)):
			entity.combat.health = 0.0
	simulation.tick()
	var left: int = simulation.get_team_units(ENEMY).size()
	scenario._send_raid(simulation, 4)
	check_equal(simulation.get_team_units(ENEMY).size(), left, "daarna niet meer")


func test_the_eastern_bridge_can_be_blown() -> void:
	var scenario: LastStandScenario = LastStandScenario.new()
	var simulation: Simulation = _create(scenario)
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	var finder: PathFinder = PathFinder.new(simulation.map)
	var east: Vector2i = scenario.layout.get_entry("east")
	var length: int = finder.find_path(east, LastStandScenario.SQUARE_CENTER).size()
	var holder: Unit = Unit.new(
		TestScenario.RIFLEMAN, LastStandScenario.BRIDGE.position, Vector2.RIGHT, PLAYER
	)
	check(simulation.add_unit(holder), "soldaat op de brug")
	simulation.zones[1].elapsed = LastStandScenario.BRIDGE_SECONDS - 0.1
	_advance(simulation, runner, 20 * 5)
	check(simulation.blown_bridges.is_empty(), "eerst de lont")
	_advance(simulation, runner, 20 * 5)
	check_equal(simulation.blown_bridges.size(), 1, "brug is weg")
	check(not holder.combat.is_dead(), "soldaat is op tijd van de brug")
	var route: Array[Vector2i] = finder.find_path(east, LastStandScenario.SQUARE_CENTER)
	check(route[-1] == LastStandScenario.SQUARE_CENTER, "omweg bestaat")
	check(route.size() > length + 10, "en is langer: %d in plaats van %d" % [route.size(), length])
	var data: Dictionary = SaveGames.decode(SaveGames.encode(_snapshot(simulation, runner)))
	var copy: Simulation = SimulationReader.new(data["simulation"]).create_simulation(
		scenario, load(CATALOG_PATH)
	)
	check(not copy.map.is_walkable(LastStandScenario.BRIDGE.position), "ook weg na laden")


func test_without_observers_every_other_barrage_is_dropped() -> void:
	var scenario: LastStandScenario = LastStandScenario.new()
	var simulation: Simulation = _create(scenario)
	simulation.zones[2].elapsed = 1.0
	for wave: int in LastStandScenario.BARRAGE_WAVES:
		scenario._start_barrage(simulation, wave)
	check_equal(simulation.barrages.size(), 4, "vier van de zeven")


func test_a_loaded_last_stand_continues_exactly_the_same() -> void:
	var scenario: LastStandScenario = LastStandScenario.new()
	var simulation: Simulation = _create(scenario)
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	_advance(simulation, runner, 20 * 224)
	var data: Dictionary = SaveGames.decode(SaveGames.encode(_snapshot(simulation, runner)))
	var reader: SimulationReader = SimulationReader.new(data["simulation"])
	var copy: Simulation = reader.create_simulation(scenario, load(CATALOG_PATH))
	var copy_runner: MissionRunner = MissionRunner.new(scenario, copy)
	copy_runner.restore(data["mission"])
	check(_snapshot(copy, copy_runner) == data, "direct na laden")
	_advance(simulation, runner, 20 * 100)
	_advance(copy, copy_runner, 20 * 100)
	check(_snapshot(copy, copy_runner) == _snapshot(simulation, runner), "ook na een nieuwe golf")


func test_artillery_warns_and_hits_the_largest_group() -> void:
	var simulation: Simulation = _create(LastStandScenario.new())
	var place: Vector2 = LastStandScenario.find_cluster(simulation)
	var near: int = simulation.get_team_units(PLAYER).filter(
		func(unit: Unit) -> bool: return unit.position.distance_to(place) <= 4.0
	).size()
	check(near >= 4, "grootste groep gevonden: %d" % near)
	var warnings: Array[Vector2] = []
	var hits: Array[Vector2] = []
	simulation.bombard(ENEMY, place, 4.0, 10, 5.0)
	simulation.barrages[0].shell_announced.connect(
		func(at: Vector2, _seconds: float) -> void: warnings.append(at)
	)
	simulation.combat.shell_landed.connect(
		func(at: Vector2, _weapon: WeaponType) -> void: hits.append(at)
	)
	_advance(simulation, null, 20)
	check(not warnings.is_empty() and hits.is_empty(), "eerst een waarschuwing")
	var health: float = _get_total_health(simulation)
	_advance(simulation, null, 20 * 8)
	check_equal(hits.size(), 10, "alle granaten zijn gevallen")
	check(_get_total_health(simulation) < health, "ze richten schade aan")
	check(simulation.barrages.is_empty(), "beschieting is voorbij")


func _get_total_health(simulation: Simulation) -> float:
	var total: float = 0.0
	for unit: Unit in simulation.get_team_units(PLAYER):
		total += unit.combat.health
	return total


func count_enemies(simulation: Simulation) -> int:
	return simulation.get_team_units(ENEMY).size()


func _create(scenario: Scenario) -> Simulation:
	return ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))


func _advance(simulation: Simulation, runner: MissionRunner, ticks: int) -> void:
	for i: int in range(ticks):
		simulation.tick()
		if runner != null:
			runner.tick()


func _destroy(simulation: Simulation, team: Entity.Team) -> void:
	for entity: Entity in _get_entities(simulation, team):
		entity.combat.health = 0.0


func _get_entities(simulation: Simulation, team: Entity.Team) -> Array[Entity]:
	var entities: Array[Entity] = []
	entities.append_array(simulation.get_team_units(team))
	entities.append_array(simulation.teams[team].buildings)
	return entities


func _snapshot(simulation: Simulation, runner: MissionRunner) -> Dictionary:
	return {"mission": runner.get_state(), "simulation": SimulationWriter.new(simulation).write()}


## Haalt elke vijand weg, behalve in deze gebieden.
func _clear_except(simulation: Simulation, areas: Array[Rect2i]) -> void:
	for entity: Entity in _get_entities(simulation, ENEMY):
		var cell: Vector2i = Vector2i(entity.position)
		if not areas.any(func(area: Rect2i) -> bool: return area.has_point(cell)):
			entity.combat.health = 0.0


func _count_scouts(simulation: Simulation) -> int:
	return simulation.get_team_units(ENEMY).filter(
		func(unit: Unit) -> bool: return unit.type == CountryScenario.SCOUT
	).size()
