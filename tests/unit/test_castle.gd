extends "res://tests/test_case.gd"
## Eigen Thunderbolts met bommen en boordwapens, de radar en missie 8.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const PLANE: BuildingType = preload("res://data/buildings/p47.tres")
const FLAK: BuildingType = preload("res://data/buildings/german_flak.tres")
const RADAR: BuildingType = preload("res://data/buildings/radar_post.tres")
const POWER: BuildingType = preload("res://data/buildings/power_plant.tres")


func test_guns_kill_soldiers_and_bombs_kill_tanks() -> void:
	for with_guns: bool in [true, false]:
		var simulation: Simulation = _create_with_planes(3)
		var soldiers: Array[Unit] = []
		for i: int in range(5):
			soldiers.append(_add(simulation, CastleScenario.GERMAN, Vector2(30, 8 + i), ENEMY))
		var tank: Unit = _add(simulation, CastleScenario.PANZER, Vector2(31, 10), ENEMY)
		simulation.execute(AirStrikeCommand.new(PLAYER, Vector2i(30, 10), with_guns))
		_advance(simulation, 20 * 6)
		var lost: float = 1.0 - tank.combat.health / tank.type.max_health
		if with_guns:
			check(soldiers.all(_is_dead), "alle soldaten geraakt")
			check(lost < 0.25, "een tank merkt er weinig van: %.2f" % lost)
		else:
			check(lost > 0.6, "bommen slopen een tank: %.2f" % lost)


func test_own_troops_are_spared() -> void:
	for with_guns: bool in [true, false]:
		var simulation: Simulation = _create_with_planes(1)
		var friend: Unit = _add(simulation, CastleScenario.MEDIC, Vector2(30, 10))
		simulation.execute(AirStrikeCommand.new(PLAYER, Vector2i(30, 10), with_guns))
		_advance(simulation, 20 * 6)
		check_equal(friend.combat.health, friend.type.max_health, "eigen troepen blijven heel")


func test_fewer_planes_make_the_wait_longer() -> void:
	var simulation: Simulation = _create_with_planes(4)
	var state: TeamState = simulation.teams[PLAYER]
	check_equal(simulation.air.get_cooldown(PLAYER), 150.0, "vier is niet sneller dan drie")
	check(simulation.add_building(Building.new(FLAK, Vector2i(33, 10), ENEMY)), "flak past")
	var lost: Array[Building] = []
	simulation.aircraft_lost.connect(lost.append)
	var expected: Array[float] = [150.0, 200.0, 300.0]
	for cooldown: float in expected:
		state.air_wait = 0.0
		simulation.execute(AirStrikeCommand.new(PLAYER, Vector2i(30, 10)))
		_advance(simulation, 20 * 8)
		check_equal(simulation.air.get_cooldown(PLAYER), cooldown, "wachttijd")
		check(absf(state.air_wait - cooldown + 8.0) < 0.2, "geldt meteen: %.1f" % state.air_wait)
	check_equal(lost.size(), 3, "drie toestellen kwijt")
	check_equal(state.count_aircraft(), 1, "één over")
	check(simulation.map.is_walkable(lost[0].cell), "zijn plek is vrij")


func test_planes_are_bought_and_are_no_base() -> void:
	var state: TeamState = TeamState.new()
	state.add_building(Building.new(PLANE, Vector2i(2, 2)))
	check(not state.has_base(), "een toestel is geen basis")
	check(PLANE.cost > 0 and PLANE.category == ProductType.Category.BUILDING, "te bestellen")
	for script: GDScript in Campaign.get_missions() + [SkirmishScenario, FirstStrikeScenario]:
		var scenario: Scenario = script.new()
		for product: String in ["p47", "radar_post"]:
			var is_later: bool = scenario.get_later_products().has(product)
			check_equal(is_later, scenario is not CastleScenario, "%s in %s" % [product, scenario.get_title()])


func test_three_planes_is_the_most_you_can_order() -> void:
	var simulation: Simulation = _create_with_planes(2)
	var state: TeamState = simulation.teams[PLAYER]
	state.credits = 9000
	for product: BuildingType in [CastleScenario.YARD, CastleScenario.DEPOT]:
		state.add_building(Building.new(product, Vector2i(30, 2)))
	check(not simulation.production.is_at_limit(PLAYER, PLANE), "er is plaats voor een derde")
	check(simulation.production.enqueue(PLAYER, PLANE), "de derde is te bestellen")
	check(simulation.production.is_at_limit(PLAYER, PLANE), "wat in aanbouw is telt mee")
	simulation.production.cancel(PLAYER, PLANE)
	check(simulation.add_building(Building.new(PLANE, Vector2i(20, 1))), "derde toestel")
	check(not simulation.production.enqueue(PLAYER, PLANE), "een vierde niet")
	check_equal(state.credits, 9000, "en dat kost niets")
	simulation.teams[PLAYER].get_aircraft()[0].combat.health = 0.0
	_advance(simulation, 1)
	check(simulation.production.enqueue(PLAYER, PLANE), "na een verlies weer wel")


func test_the_castle_map_is_complete() -> void:
	for level: Difficulty.Level in Difficulty.NAMES:
		var scenario: CastleScenario = _load(level)
		var simulation: Simulation = _start(scenario)
		check_equal(
			simulation.units.size(), scenario.create_units().size() + CastleScenario.TRUCKS,
			"alle units staan er"
		)
		check_equal(
			simulation.teams[ENEMY].buildings.size() + simulation.teams[PLAYER].buildings.size(),
			scenario.create_buildings().size(), "alle gebouwen staan er"
		)
		check(simulation.air.is_ready(PLAYER), "luchtsteun vanaf het begin")
		check(not simulation.artillery.is_available(PLAYER), "geen houwitsers")
	var scenario: CastleScenario = _load(Difficulty.Level.NORMAL)
	var simulation: Simulation = _start(scenario)
	for on_foot: bool in [true, false]:
		var finder: PathFinder = PathFinder.new(simulation.map, on_foot)
		for goal: Vector2i in [
			CastleScenario.TOWN_SQUARE, CastleScenario.COURTYARD, CastleScenario.CLEARING,
			CastleScenario.AIRFIELD_GOAL, CastleScenario.AIRFIELD_DETOUR[0],
			CastleScenario.AIRFIELD_DETOUR[1], CastleScenario.NORTH_FLANK, CastleScenario.PLATOON_ENTRY,
			Vector2i(171, 101), Vector2i(198, 102), scenario.layout.get_entry("northeast"),
			scenario.layout.get_entry("castle"), scenario.layout.get_entry("town"),
		]:
			var path: Array[Vector2i] = finder.find_path(scenario.get_home(), goal)
			check(not path.is_empty() and path[-1] == goal, "%s is bereikbaar" % goal)


func test_the_castle_can_be_reached_without_the_bridges() -> void:
	var scenario: CastleScenario = _load(Difficulty.Level.NORMAL)
	var simulation: Simulation = _start(scenario)
	for bridge: Vector2i in [Vector2i(160, 59), Vector2i(160, 15)]:
		var cells: Array[Vector2i] = MapData.cells_in(Rect2i(bridge, Vector2i.ONE).grow(8)).filter(
			func(cell: Vector2i) -> bool:
				return simulation.map.get_terrain_id(cell) == TerrainCatalog.Id.BRIDGE
		)
		check(not cells.is_empty(), "er ligt een brug bij %s" % bridge)
		var area: Rect2i = Rect2i(cells[0], Vector2i.ONE)
		for cell: Vector2i in cells:
			area = area.expand(cell).merge(Rect2i(cell, Vector2i.ONE))
		simulation.blow_bridge(area)
	var path: Array[Vector2i] = PathFinder.new(simulation.map).find_path(
		scenario.get_home(), CastleScenario.COURTYARD
	)
	check(not path.is_empty() and path[-1] == CastleScenario.COURTYARD, "via de ondiepte")


func test_attacks_follow_the_town_and_the_fuel() -> void:
	var scenario: CastleScenario = _load(Difficulty.Level.NORMAL)
	var simulation: Simulation = _start(scenario)
	check(_count_tanks(scenario.get_attack(9, true)) == 3, "met brandstof drie tanks")
	check(_count_tanks(scenario.get_attack(9, false)) == 0, "zonder brandstof geen")
	check(
		scenario.get_attack(0, true).size() > scenario.get_attack(4, true).size(),
		"de eerste aanval is de grootste van het begin"
	)
	var places: Array[Vector2] = []
	simulation.unit_added.connect(func(unit: Unit) -> void: places.append(unit.position))
	scenario._send_attack(simulation, 1)
	check(places[0].distance_to(CastleScenario.TOWN_SQUARE) < 10.0, "uit Montreval")
	simulation.zones[1].elapsed = simulation.zones[1].required
	places.clear()
	scenario._send_attack(simulation, 2)
	check(places[0].distance_to(CastleScenario.COURTYARD) < 10.0, "daarna uit het kasteel")
	places.clear()
	_add(simulation, TestScenario.SHERMAN, Vector2(222, 72))
	places.clear()
	scenario._send_attack(simulation, 4)
	check(places.is_empty(), "wie het kasteel bestormt, houdt iedereen daar")


func test_enemies_reach_the_airfield() -> void:
	for has_town: bool in [true, false]:
		var scenario: CastleScenario = _load(Difficulty.Level.NORMAL)
		var simulation: Simulation = _start(scenario)
		if not has_town:
			simulation.zones[1].elapsed = simulation.zones[1].required
		check(not scenario._is_airfield_threatened(simulation), "nog niet")
		scenario._send_attack(simulation, 2)
		var group: Array[Unit] = simulation.units.filter(
			func(unit: Unit) -> bool: return unit.tag == CastleScenario.AIRFIELD_TAG
		)
		check(group.size() > 4 and scenario._is_airfield_threatened(simulation), "onderweg")
		# De snelle voertuigen zijn er eerder dan de soldaten.
		var arrived: Dictionary[Unit, bool] = {}
		for second: int in range(150):
			_advance(simulation, 20)
			scenario.command_enemy(simulation)
			for unit: Unit in group:
				if CastleScenario.AIRFIELD.has_point(unit.get_cell()):
					arrived[unit] = true
			if arrived.size() == group.size() and simulation.teams[PLAYER].count_aircraft() < 3:
				break
		check(arrived.size() >= group.size() - 1, "%d van %d komen aan" % [arrived.size(), group.size()])
		check(simulation.teams[PLAYER].count_aircraft() < 3, "en ze schieten een toestel kapot")


func test_the_radar_announces_attacks() -> void:
	var scenario: CastleScenario = _load(Difficulty.Level.NORMAL)
	var simulation: Simulation = _start(scenario)
	var alarms: Array[Vector2] = []
	simulation.attack_detected.connect(alarms.append)
	scenario._warn(simulation, 0)
	check(scenario.get_status(simulation) == null and alarms.is_empty(), "zonder radar niets")
	var state: TeamState = simulation.teams[PLAYER]
	for i: int in range(3):
		state.add_building(Building.new(POWER, Vector2i(2, 2)))
	state.add_building(Building.new(RADAR, Vector2i(5, 2)))
	scenario._warn(simulation, 0)
	check_equal(alarms.size(), 1, "alarm")
	check(scenario.get_status(simulation).text.contains("Montreval"), "waarvandaan")
	for i: int in range(20):
		state.add_building(Building.new(RADAR, Vector2i(5, 2)))
	check(not state.has_radar(), "zonder genoeg stroom ziet hij niets")


func test_a_lost_airfield_stops_the_planes() -> void:
	var scenario: CastleScenario = _load(Difficulty.Level.NORMAL)
	var simulation: Simulation = _start(scenario)
	var enemy: Unit = _add(simulation, CastleScenario.GERMAN, Vector2(66, 58), ENEMY)
	scenario.command_enemy(simulation)
	check(not simulation.air.is_available(PLAYER), "bezet")
	check(scenario.get_status(simulation).is_warning, "en dat is te zien")
	var soldier: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2(12, 58))
	scenario.command_enemy(simulation)
	check(simulation.air.is_available(PLAYER), "er vecht nog iemand")
	soldier.combat.health = 0.0
	enemy.combat.health = 0.0
	_advance(simulation, 1)
	scenario.command_enemy(simulation)
	check(simulation.air.is_available(PLAYER), "heroverd")
	for plane: Building in simulation.teams[PLAYER].get_aircraft():
		plane.combat.health = 0.0
	_advance(simulation, 1)
	scenario.command_enemy(simulation)
	check(not simulation.air.is_available(PLAYER), "zonder toestellen niet")


func test_the_column_rests_and_then_joins_the_castle() -> void:
	var scenario: CastleScenario = _load(Difficulty.Level.NORMAL)
	var simulation: Simulation = _start(scenario)
	scenario._send_column(simulation)
	var column: Array[Unit] = simulation.units.filter(
		func(unit: Unit) -> bool: return unit.tag == CastleScenario.COLUMN_TAG
	)
	check_equal(column.size(), 4, "drie tanks en een Luchs")
	_advance(simulation, 20 * 60)
	check(
		column.all(func(unit: Unit) -> bool: return CastleScenario.CLEARING_AREA.has_point(unit.get_cell())),
		"ze rusten op de open plek"
	)
	scenario._move_column(simulation)
	_advance(simulation, 20 * 75)
	check(
		column.all(func(unit: Unit) -> bool: return CastleScenario.PARK.has_point(unit.get_cell())),
		"ze staan bij het kasteel"
	)


func test_the_mission_is_won_when_the_park_is_clear() -> void:
	var scenario: CastleScenario = _load(Difficulty.Level.EASY)
	var simulation: Simulation = _start(scenario)
	var runner: MissionRunner = MissionRunner.new(scenario, simulation)
	var results: Array[bool] = []
	runner.finished.connect(results.append)
	for entity: Entity in simulation.get_team_units(ENEMY) + simulation.teams[ENEMY].buildings:
		if CastleScenario.PARK.has_point(Vector2i(entity.position)):
			entity.combat.health = 0.0
	_play(simulation, runner, 3.0)
	check(results.is_empty(), "er moet iemand staan")
	_add(simulation, TestScenario.RIFLEMAN, Vector2(223, 62))
	_play(simulation, runner, 3.0)
	check_equal(results, [true] as Array[bool], "gewonnen")


func test_the_mission_is_saved_halfway() -> void:
	var scenario: CastleScenario = _load(Difficulty.Level.NORMAL)
	var simulation: Simulation = _start(scenario)
	scenario._send_column(simulation)
	simulation.execute(AirStrikeCommand.new(PLAYER, Vector2i(140, 60), true))
	for seconds: float in [2.9, 3.0]:
		_advance(simulation, roundi(seconds * 20.0))
		var text: String = SaveGames.encode(SimulationWriter.new(simulation).write())
		var copy: Simulation = SimulationReader.new(SaveGames.decode(text)).create_simulation(
			scenario, load(CATALOG_PATH)
		)
		check(CastleScenario._has_column(copy), "de colonne is nog bekend")
		_advance(copy, 60)
		_advance(simulation, 60)
		check(
			SaveGames.encode(SimulationWriter.new(copy).write())
			== SaveGames.encode(SimulationWriter.new(simulation).write()),
			"gelijk na %.1f seconden" % seconds
		)


static func _is_dead(unit: Unit) -> bool:
	return unit.combat.is_dead()


func _count_tanks(types: Array[UnitType]) -> int:
	return types.count(CastleScenario.PANZER)


func _load(level: Difficulty.Level) -> CastleScenario:
	var scenario: CastleScenario = CastleScenario.new()
	scenario.difficulty = level
	return scenario


func _start(scenario: CastleScenario) -> Simulation:
	return ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))


func _create_with_planes(count: int) -> Simulation:
	var simulation: Simulation = Simulation.new(MapData.new(Vector2i(50, 20), load(CATALOG_PATH)))
	simulation.teams[PLAYER].has_air_support = true
	for i: int in range(count):
		check(simulation.add_building(Building.new(PLANE, Vector2i(1 + 4 * i, 1))), "toestel past")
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


func _play(simulation: Simulation, runner: MissionRunner, seconds: float) -> void:
	for i: int in range(roundi(seconds / Simulation.TICK_SECONDS)):
		simulation.tick()
		runner.tick()


func test_the_castle_wall_has_no_mirror_image() -> void:
	for kind: String in ["castle", "castle_wall", "castle_wall_y", "wall_tower", "gate_tower"]:
		var type: ObstacleType = load("res://data/obstacles/%s.tres" % kind)
		check(type.is_landmark, "%s staat ook buiten de kaart" % kind)
