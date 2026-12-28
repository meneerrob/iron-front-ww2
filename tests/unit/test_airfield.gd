extends "res://tests/test_case.gd"
## Bombardementen, luchtafweer van de speler, het hek en missie 7.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const GUN: BuildingType = preload("res://data/buildings/anti_air_gun.tres")
const RADAR: BuildingType = preload("res://data/buildings/radar_post.tres")
const FENCE: ObstacleType = preload("res://data/obstacles/airfield_fence_y.tres")
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const WEST: Vector2 = Vector2(-1.0, 0.0)


func test_a_raid_is_announced_and_then_hits() -> void:
	var simulation: Simulation = _create()
	var target: Unit = _add(simulation, AirfieldScenario.MEDIC, Vector2(20, 10))
	var friend: Unit = _add(simulation, AirfieldScenario.GERMAN_MEDIC, Vector2(20, 11), ENEMY)
	var warnings: Array[float] = []
	simulation.air.raid_announced.connect(
		func(_team: Entity.Team, _at: Vector2, seconds: float) -> void: warnings.append(seconds)
	)
	simulation.air.send_raid(ENEMY, Vector2(20, 10), 1, WEST, 5.0)
	check(warnings.size() == 1 and warnings[0] > 7.0, "ruim van tevoren aangekondigd")
	_advance(simulation, floori(warnings[0] * 20.0) - 2)
	check_equal(target.combat.health, target.type.max_health, "tot dan gebeurt er niets")
	_advance(simulation, 20)
	check(target.combat.is_dead(), "geraakt")
	check_equal(friend.combat.health, friend.type.max_health, "eigen troepen blijven heel")
	_advance(simulation, 20 * 10)
	check(simulation.air.strikes.is_empty(), "vliegtuig is weg")


func test_who_runs_from_the_marks_survives() -> void:
	var simulation: Simulation = _create()
	var target: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2(20, 10))
	simulation.air.send_raid(ENEMY, Vector2(20, 10), 1, WEST, 5.0)
	simulation.execute(MoveCommand.new([target], Vector2i(20, 17)))
	_advance(simulation, 20 * 12)
	check_equal(target.combat.health, target.type.max_health, "op tijd weg")


func test_each_gun_downs_one_plane() -> void:
	var simulation: Simulation = _create()
	check(simulation.add_building(Building.new(GUN, Vector2i(22, 12))), "kanon past")
	var downed: Array[AirStrike] = []
	simulation.air.strike_downed.connect(downed.append)
	simulation.air.send_raid(ENEMY, Vector2(20, 10), 3, WEST, 5.0)
	_advance(simulation, 20 * 12)
	check_equal(downed.size(), 1, "één kanon haalt er één neer")
	check(simulation.add_building(Building.new(GUN, Vector2i(18, 6))), "tweede past")
	check(simulation.add_building(Building.new(GUN, Vector2i(25, 6))), "derde past")
	downed.clear()
	simulation.air.send_raid(ENEMY, Vector2(20, 10), 3, WEST, 5.0)
	_advance(simulation, 20 * 12)
	check_equal(downed.size(), 3, "drie kanonnen halen alles neer")
	check(downed.all(func(strike: AirStrike) -> bool: return strike.dropped == 0), "voor de bommen")


func test_anti_air_guns_and_parked_planes_are_no_base() -> void:
	var state: TeamState = TeamState.new()
	state.add_building(Building.new(GUN, Vector2i(2, 2)))
	for type: BuildingType in AirfieldScenario.PLANES.values():
		state.add_building(Building.new(type, Vector2i(6, 2), ENEMY))
	check(not state.has_base(), "geen basis")
	state.add_building(Building.new(RADAR, Vector2i(12, 2)))
	check(state.has_base(), "een radarpost wel")


func test_tanks_crush_the_fence_and_soldiers_walk_around() -> void:
	var simulation: Simulation = _create()
	for y: int in range(0, 20, 4):
		check(simulation.map.add_obstacle(Obstacle.new(FENCE, Vector2i(20, y))), "hek past")
	var soldier: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2(15, 10))
	simulation.execute(MoveCommand.new([soldier], Vector2i(25, 10)))
	_advance(simulation, 20 * 12)
	check(soldier.get_cell().x < 20, "een soldaat komt er niet door")
	var gone: Array[Obstacle] = []
	simulation.obstacle_destroyed.connect(gone.append)
	var tank: Unit = _add(simulation, TestScenario.SHERMAN, Vector2(14, 5))
	simulation.execute(MoveCommand.new([tank], Vector2i(26, 5)))
	_advance(simulation, 20 * 15)
	check_equal(tank.get_cell(), Vector2i(26, 5), "een tank wel")
	check_equal(gone.size(), 1, "één stuk hek is plat")
	simulation.execute(MoveCommand.new([soldier], Vector2i(25, 10)))
	_advance(simulation, 20 * 15)
	check_equal(soldier.get_cell(), Vector2i(25, 10), "door het gat kan iedereen")


func test_planes_land_and_the_runway_is_cleared() -> void:
	var simulation: Simulation = _create()
	var runway: Rect2i = Rect2i(5, 8, 40, 5)
	var idle: Unit = _add(simulation, TestScenario.SHERMAN, Vector2(20, 10))
	var landings: Array[PlaneLanding] = [
		PlaneLanding.create(Vector2(8, 10), Vector2(40, 10), 0.0),
		PlaneLanding.create(Vector2(8, 10), Vector2(32, 10), 3.0),
	]
	simulation.air.land(runway, landings)
	_advance(simulation, 20 * 4)
	check(not landings[0].has_touched_down(), "nog in de lucht")
	check(not runway.has_point(idle.get_cell()), "de tank is van de baan af")
	_advance(simulation, 20 * 12)
	check(landings.all(func(plane: PlaneLanding) -> bool: return plane.is_halted()), "staan stil")
	check(landings[0].get_position().distance_to(Vector2(40, 10)) < 0.01, "op hun plek")
	check_equal(landings[0].get_height(), 0.0, "op de grond")


func test_the_airfield_map_is_complete() -> void:
	for level: Difficulty.Level in Difficulty.NAMES:
		var scenario: AirfieldScenario = _load(level)
		var simulation: Simulation = _start(scenario)
		check_equal(simulation.units.size(), scenario.create_units().size(), "alle units staan er")
		check_equal(
			simulation.teams[ENEMY].buildings.size() + 1, scenario.create_buildings().size(),
			"alle gebouwen staan er"
		)
		check_equal(simulation.trains.trains.size(), 1, "trein komt eraan")
	var scenario: AirfieldScenario = _load(Difficulty.Level.NORMAL)
	var simulation: Simulation = _start(scenario)
	var finder: PathFinder = PathFinder.new(simulation.map, true)
	for goal: Vector2i in [
		AirfieldScenario.CENTER, AirfieldScenario.VILLAGE_SQUARE, Vector2i(111, 21),
		Vector2i(128, 59), Vector2i(161, 83), scenario.layout.get_entry("north"),
		scenario.layout.get_entry("south"), scenario.layout.get_entry("southeast"),
		scenario.layout.get_entry("village"),
	]:
		var path: Array[Vector2i] = finder.find_path(scenario.get_home(), goal)
		check(not path.is_empty() and path[-1] == goal, "%s is te voet bereikbaar" % goal)


func test_the_train_brings_the_platoon() -> void:
	var scenario: AirfieldScenario = _load(Difficulty.Level.NORMAL)
	var simulation: Simulation = _start(scenario)
	var before: int = simulation.get_team_units(PLAYER).size()
	_advance(simulation, 20 * 35)
	check_equal(simulation.get_team_units(PLAYER).size(), before + 11, "iedereen is uitgestapt")
	check(simulation.trains.trains[0].cargo.is_empty(), "trein is leeg en blijft staan")


func test_radar_and_wrecked_planes_reduce_the_raids() -> void:
	var scenario: AirfieldScenario = _load(Difficulty.Level.NORMAL)
	var simulation: Simulation = _start(scenario)
	check_equal(scenario.get_raid_size(simulation, 0), 1, "de eerste keer één")
	check_equal(scenario.get_raid_size(simulation, 8), 3, "later drie")
	check(scenario.get_status(simulation) == null, "zonder radar geen voorspelling")
	scenario._send_air_raid(simulation, 1)
	check_equal(simulation.air.strikes.size(), 2, "aanval")
	simulation.air.strikes.clear()
	simulation.zones[1].elapsed = simulation.zones[1].required
	scenario._send_air_raid(simulation, 1)
	check(simulation.air.strikes.is_empty(), "deze gaat niet meer door")
	scenario._send_air_raid(simulation, 3)
	check(not simulation.air.strikes.is_empty(), "deze wel")
	check(simulation.air.strikes[0].get_seconds_left() > 14.0, "en is eerder te zien")
	simulation.air.strikes.clear()
	check(scenario.get_status(simulation) != null, "de radar voorspelt")
	var planes: Array[Building] = simulation.teams[ENEMY].buildings.filter(
		func(building: Building) -> bool: return building.type.is_bystander
	)
	check_equal(planes.size(), 9, "negen toestellen")
	var defeats: Array[Entity.Team] = []
	simulation.team_defeated.connect(defeats.append)
	for i: int in range(planes.size()):
		planes[i].combat.health = 0.0
		if i == 5:
			_advance(simulation, 1)
			check_equal(scenario.get_raid_size(simulation, 8), 1, "nog maar één")
	_advance(simulation, 1)
	scenario._send_air_raid(simulation, 4)
	check(simulation.air.strikes.is_empty(), "niets meer om mee te vliegen")
	check(defeats.is_empty(), "daarmee is de missie nog niet gewonnen")


func test_the_mission_is_won_when_our_planes_have_landed() -> void:
	var scenario: AirfieldScenario = _load(Difficulty.Level.EASY)
	var simulation: Simulation = _start(scenario)
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	var results: Array[bool] = []
	runner.finished.connect(results.append)
	for unit: Unit in simulation.get_team_units(ENEMY):
		unit.combat.health = 0.0
	for building: Building in simulation.teams[ENEMY].buildings:
		if building.type.weapon != null:
			building.combat.health = 0.0
	_add(simulation, TestScenario.RIFLEMAN, Vector2(162, 64))
	var waves: Array[int] = [0]
	simulation.unit_added.connect(
		func(unit: Unit) -> void:
			waves[0] += int(unit.team == ENEMY)
			# Tegenaanvallers meteen weg: hier gaat het om het verloop.
			if unit.team == ENEMY:
				unit.combat.health = 0.0
	)
	_play(simulation, runner, 5.0)
	check(runner.objectives[0].is_done, "vliegveld is leeg")
	_play(simulation, runner, AirfieldScenario.HOLD_SECONDS[0] + 1.0)
	check(waves[0] > 20, "er waren tegenaanvallen: %d" % waves[0])
	check(runner.objectives[1].is_done, "vastgehouden")
	check(results.is_empty(), "nog niet klaar")
	_play(simulation, runner, 28.0)
	check_equal(results, [true] as Array[bool], "gewonnen")


func test_raids_and_landings_are_saved_halfway() -> void:
	var scenario: AirfieldScenario = _load(Difficulty.Level.NORMAL)
	var simulation: Simulation = _start(scenario)
	check(simulation.add_building(Building.new(GUN, Vector2i(30, 93))), "kanon past")
	simulation.air.send_raid(ENEMY, Vector2(32, 91), 3, WEST, 5.0)
	AirfieldScenario._send_planes(simulation)
	for seconds: float in [2.0, 5.7, 3.0, 4.0]:
		_advance(simulation, roundi(seconds * 20.0))
		var text: String = SaveGames.encode(SimulationWriter.new(simulation).write())
		var copy: Simulation = SimulationReader.new(SaveGames.decode(text)).create_simulation(
			scenario, load(CATALOG_PATH)
		)
		_advance(copy, 60)
		var original: Simulation = SimulationReader.new(SaveGames.decode(text)).create_simulation(
			scenario, load(CATALOG_PATH)
		)
		check_equal(
			original.air.strikes.size(), simulation.air.strikes.size(), "zelfde vliegtuigen"
		)
		_advance(simulation, 60)
		check(
			SaveGames.encode(SimulationWriter.new(copy).write())
			== SaveGames.encode(SimulationWriter.new(simulation).write()),
			"gelijk na %.1f seconden" % seconds
		)


func test_only_this_mission_offers_the_anti_air_gun() -> void:
	for script: GDScript in Campaign.get_missions() + [SkirmishScenario, FirstStrikeScenario]:
		var scenario: Scenario = script.new()
		var is_later: bool = scenario.get_later_products().has("anti_air_gun")
		check_equal(is_later, scenario is not AirfieldScenario, scenario.get_title())


func _load(level: Difficulty.Level) -> AirfieldScenario:
	var scenario: AirfieldScenario = AirfieldScenario.new()
	scenario.difficulty = level
	return scenario


func _start(scenario: AirfieldScenario) -> Simulation:
	return ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))


func _create() -> Simulation:
	return Simulation.new(MapData.new(Vector2i(50, 20), load(CATALOG_PATH)))


func _add(
	simulation: Simulation, type: UnitType, at: Vector2, team: Entity.Team = PLAYER
) -> Unit:
	var unit: Unit = Unit.new(type, at, Vector2.RIGHT, team)
	check(simulation.add_unit(unit), "%s past op %s" % [type.display_name, at])
	return unit


func _advance(simulation: Simulation, ticks: int) -> void:
	for i: int in range(ticks):
		simulation.tick()


func _play(simulation: Simulation, runner: MissionRunner, seconds: float) -> void:
	for i: int in range(roundi(seconds / Simulation.TICK_SECONDS)):
		simulation.tick()
		runner.tick()


func test_autumn_pictures_fit_the_normal_ones() -> void:
	var folder: String = Season.SPRITES + Season.FOLDERS[Season.Kind.AUTUMN]
	var names: Array = Array(ResourceLoader.list_directory(folder))
	check(names.size() > 15, "herfstbeelden gevonden: %d" % names.size())
	for file: String in names:
		var normal: Texture2D = load(Season.SPRITES + file)
		check(normal.get_size() == (load(folder + file) as Texture2D).get_size(), "%s is even groot" % file)


func test_autumn_is_in_the_right_battles() -> void:
	var tree: Texture2D = load("res://assets/sprites/tree_0.png")
	var pine: Texture2D = load("res://assets/sprites/tree_4.png")
	for script: GDScript in Campaign.get_missions():
		var scenario: Scenario = script.new()
		var is_airfield: bool = scenario is AirfieldScenario
		check((scenario.get_season() == Season.Kind.AUTUMN) == is_airfield, scenario.get_title())
	for script: GDScript in [FirstStrikeScenario, SkirmishRiverScenario]:
		check((script.new() as Scenario).get_season() == Season.Kind.AUTUMN, "Najaar bij de drie bruggen")
	for script: GDScript in [SkirmishScenario, SkirmishCoastScenario]:
		check((script.new() as Scenario).get_season() == Season.Kind.SUMMER, "Zomer op de andere kaarten")
	Season.change_to(Season.Kind.AUTUMN)
	check(Season.dress(tree).resource_path.contains("/autumn/"), "loofboom kleurt")
	check(Season.dress(pine) == pine, "naaldboom blijft groen")
	Season.change_to(Season.Kind.WINTER)
	check(Season.dress(tree).resource_path.contains("/snow/"), "daarna sneeuw")
	Season.change_to(Season.Kind.SUMMER)
	check(Season.dress(tree) == tree, "en weer zomer")


func test_anti_air_guns_are_as_large_as_other_guns() -> void:
	for pair: Array in [["anti_air_gun", "gun_turret"], ["german_flak", "german_gun"]]:
		var gun: BuildingType = load("res://data/buildings/%s.tres" % pair[0])
		var other: BuildingType = load("res://data/buildings/%s.tres" % pair[1])
		check_equal(gun.footprint, other.footprint, "%s neemt evenveel plaats in" % pair[0])
		check(gun.lamp != Vector3.ZERO, "%s heeft een zoeklicht" % pair[0])


func test_the_searchlight_points_at_a_plane() -> void:
	check_equal(SearchlightBeam.get_lean(Vector2(0, -300)), 0.0, "recht erboven")
	check(absf(SearchlightBeam.get_lean(Vector2(200, -200)) - PI / 4.0) < 0.001, "schuin rechts")
	check_equal(SearchlightBeam.get_lean(Vector2(-300, 50)), -SearchlightBeam.MAX_LEAN, "niet de grond in")
	check_equal(FlakLamp.get_frame(-FlakLamp.MAX_LEAN), 0, "eerste stand wijst naar links")
	check_equal(FlakLamp.get_frame(FlakLamp.MAX_LEAN), FlakLamp.FRAMES - 1, "laatste naar rechts")
