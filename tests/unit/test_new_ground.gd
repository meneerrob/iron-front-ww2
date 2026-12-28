extends "res://tests/test_case.gd"
## De regels van de testkaart: trage grond, loopgraven, ontploffingen, veroveren en bruggen.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const RIFLEMAN: UnitType = preload("res://data/units/rifle_infantry.tres")
const GERMAN: UnitType = preload("res://data/units/german_infantry.tres")
const SHERMAN: UnitType = preload("res://data/units/m4_sherman.tres")
const ENGINEER: UnitType = preload("res://data/units/engineer.tres")
const PROFILE: AiProfile = preload("res://data/ai/medium.tres")
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const NEUTRAL: Entity.Team = Entity.Team.NEUTRAL
const BRIDGE: Rect2i = Rect2i(20, 10, 4, 2)

var _simulation: Simulation = Simulation.new(MapData.new(Vector2i(50, 50), load(CATALOG_PATH)))


func test_wet_ground_slows_tanks_the_most() -> void:
	for id: TerrainCatalog.Id in [TerrainCatalog.Id.SHALLOW, TerrainCatalog.Id.MUD]:
		var type: TerrainType = _simulation.map.catalog.get_type(id)
		check(type.get_cost(true) > 1.0, "%s remt een soldaat" % type.display_name)
		check(type.get_cost(false) > type.get_cost(true), "%s remt een wagen meer" % type.display_name)
		check(type.get_cost(false, true) > type.get_cost(false), "%s remt een tank het meest" % type.display_name)


func test_a_tank_needs_longer_through_mud() -> void:
	_simulation.map.fill_terrain(Rect2i(0, 20, 50, 1), TerrainCatalog.Id.MUD)
	var dry: Unit = _add(SHERMAN, Vector2i(2, 5))
	var wet: Unit = _add(SHERMAN, Vector2i(2, 20))
	dry.movement.path.assign(range(3, 13).map(func(x: int) -> Vector2i: return Vector2i(x, 5)))
	wet.movement.path.assign(range(3, 13).map(func(x: int) -> Vector2i: return Vector2i(x, 20)))
	for tank: Unit in [dry, wet]:
		tank.movement.target = tank.movement.path[-1]
		tank.movement.has_target = true
	_run(60)
	var share: float = (wet.position.x - 2.0) / (dry.position.x - 2.0)
	check(share > 0.3 and share < 0.55, "aandeel van de snelheid: %.2f" % share)


func test_a_trench_gives_cover_to_soldiers_only() -> void:
	_simulation.map.set_terrain(Vector2i(10, 10), TerrainCatalog.Id.TRENCH)
	_simulation.map.set_terrain(Vector2i(12, 10), TerrainCatalog.Id.TRENCH)
	check(_simulation.combat.is_in_cover(_add(RIFLEMAN, Vector2i(10, 10))), "soldaat in de loopgraaf")
	check(not _simulation.combat.is_in_cover(_add(SHERMAN, Vector2i(12, 10))), "tank niet")
	check(not _simulation.combat.is_in_cover(_add(RIFLEMAN, Vector2i(14, 10))), "ernaast niet")


func test_an_explosion_hurts_everyone_and_sets_off_the_next() -> void:
	var pumps: Obstacle = _add_house("petrol_pumps", Vector2i(10, 10))
	var gasholder: Obstacle = _add_house("gasholder", Vector2i(13, 9))
	gasholder.combat.health = 60.0
	var friend: Unit = _add(RIFLEMAN, Vector2i(10, 12))
	var enemy: Unit = _add(GERMAN, Vector2i(11, 8))
	var far_away: Unit = _add(RIFLEMAN, Vector2i(30, 30))
	_run(1)
	pumps.combat.health = 0.0
	_simulation.combat.ruined.append(pumps)
	_run(1)
	check(friend.combat.is_dead() and enemy.combat.is_dead(), "raakt vriend en vijand")
	check(gasholder.combat.is_dead(), "de gashouder gaat mee")
	check_equal(far_away.combat.health, RIFLEMAN.max_health, "verderop niets")


func test_infantry_captures_a_harbour_for_money() -> void:
	var house: Obstacle = _add_house("harbour_office", Vector2i(20, 20))
	var point: CapturePoint = _simulation.captures.points[0]
	_run(100)
	check_equal(point.holder, NEUTRAL, "eerst van niemand")
	_add(RIFLEMAN, Vector2i(20, 23))
	_run(100)
	check_equal(point.holder, NEUTRAL, "het duurt even")
	_run(80)
	check_equal(point.holder, PLAYER, "veroverd")
	var credits: int = _simulation.teams[PLAYER].credits
	_run(1200)
	check_equal(_simulation.teams[PLAYER].credits - credits, 300, "per minuut")
	house.combat.health = 0.0
	_simulation.combat.ruined.append(house)
	_run(2)
	check(_simulation.captures.points.is_empty(), "een ruïne levert niets op")


func test_a_defender_stops_the_capture() -> void:
	_add_house("harbour_office", Vector2i(20, 20))
	var point: CapturePoint = _simulation.captures.points[0]
	var tank: Unit = _add(SHERMAN, Vector2i(20, 23))
	_run(200)
	check_equal(point.holder, NEUTRAL, "een tank kan niet veroveren")
	tank.combat.health = 0.0
	point.holder = PLAYER
	var guard: Unit = _add(RIFLEMAN, Vector2i(18, 20))
	var raider: Unit = _add(GERMAN, Vector2i(22, 23))
	for i: int in range(200):
		guard.combat.health = 50.0
		raider.combat.health = 50.0
		_run(1)
	check_equal(point.holder, PLAYER, "zolang er iemand verdedigt")


func test_hospital_and_garage_treat_their_own_kind() -> void:
	_add_house("hospital", Vector2i(10, 10))
	_add_house("garage", Vector2i(10, 14))
	for point: CapturePoint in _simulation.captures.points:
		point.holder = PLAYER
	var soldier: Unit = _add(RIFLEMAN, Vector2i(8, 13))
	var tank: Unit = _add(SHERMAN, Vector2i(8, 15))
	var enemy: Unit = _add(ENGINEER, Vector2i(21, 11), ENEMY)
	var far_away: Unit = _add(SHERMAN, Vector2i(40, 40))
	for unit: Unit in [soldier, tank, enemy, far_away]:
		unit.combat.health = 10.0
	_run(100)
	check(absf(soldier.combat.health - 10.0 - CaptureSystem.HEAL_RATE * 5.0) < 0.5, "hospitaal")
	check(absf(tank.combat.health - 10.0 - CaptureSystem.REPAIR_RATE * 5.0) < 0.5, "garage")
	check_equal(enemy.combat.health, 10.0, "de vijand niet")
	check_equal(far_away.combat.health, 10.0, "te ver weg")


func test_the_enemy_sends_a_squad() -> void:
	_add_house("harbour_office", Vector2i(20, 20))
	var squad: Array[Unit] = []
	for i: int in range(4):
		squad.append(_add(GERMAN, Vector2i(35 + i, 30), ENEMY))
	var planner: OutpostPlanner = OutpostPlanner.new(_simulation, ENEMY)
	planner.think(100.0, squad, Vector2(35, 30))
	check(squad.all(func(unit: Unit) -> bool: return unit.movement.is_idle()), "nog te vroeg")
	planner.think(180.0, squad, Vector2(35, 30))
	planner.think(225.0, [squad[3]], Vector2(35, 30))
	check(squad[3].movement.is_idle(), "één groep is genoeg")
	_run(20 * 25)
	check_equal(_simulation.captures.points[0].holder, ENEMY, "ingenomen")


func test_engineers_blow_and_restore_a_bridge() -> void:
	_add_river()
	var engineer: Unit = _add(ENGINEER, Vector2i(12, 10))
	var units: Array[Unit] = [engineer]
	_simulation.execute(BridgeCommand.new(units, BRIDGE))
	_run(40)
	check(not engineer.bridge.has_area(), "mag op deze kaart niet")
	_simulation.bridges.is_enabled = true
	_simulation.execute(BridgeCommand.new(units, BRIDGE))
	_run(20 * 20)
	check_equal(_simulation.blown_bridges, [BRIDGE] as Array[Rect2i], "opgeblazen")
	check(not engineer.combat.is_dead(), "hij stond op de oever")
	check(not _simulation.map.is_walkable(Vector2i(21, 10)), "niemand kan eroverheen")
	check(not engineer.bridge.has_area(), "klaar")
	_simulation.execute(BridgeCommand.new(units, BRIDGE))
	_run(roundi(BridgeSystem.REPAIR_SECONDS) * 20 + 60)
	check(_simulation.blown_bridges.is_empty(), "hersteld")
	check(_simulation.map.is_walkable(Vector2i(21, 10)), "weer begaanbaar")


func test_walking_away_keeps_the_work_done() -> void:
	_add_river()
	_simulation.bridges.is_enabled = true
	_simulation.blow_bridge(BRIDGE)
	var engineer: Unit = _add(ENGINEER, Vector2i(18, 10))
	var units: Array[Unit] = [engineer]
	_simulation.execute(BridgeCommand.new(units, BRIDGE))
	_run(200)
	var share: float = _simulation.bridges.get_share(BRIDGE)
	check(share > 0.3, "begonnen: %.2f" % share)
	_simulation.execute(MoveCommand.new(units, Vector2i(5, 5)))
	_run(100)
	check(not engineer.bridge.has_area() and not engineer.is_at_bridge, "nieuw bevel gaat voor")
	check_equal(_simulation.bridges.get_share(BRIDGE), share, "het werk blijft staan")


func test_waiting_enemy_engineers_restore_bridges() -> void:
	_add_river()
	_simulation.bridges.is_enabled = true
	_simulation.blow_bridge(BRIDGE)
	var army: ArmyCommander = ArmyCommander.new(_simulation, ENEMY, PROFILE)
	var engineer: Unit = _add(ENGINEER, Vector2i(28, 10), ENEMY)
	army.think(5.0, Vector2i(28, 10), 0)
	check_equal(engineer.bridge, BRIDGE, "aan het werk")
	army.think(6.0, Vector2i(28, 10), 0)
	check_equal(engineer.bridge, BRIDGE, "en blijft daarbij")


func test_a_loaded_game_keeps_flags_and_bridge_work() -> void:
	var scenario: SkirmishHarbourScenario = SkirmishHarbourScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	check_equal(simulation.captures.points.size(), 3, "haven, hospitaal en garage")
	simulation.captures.points[0].holder = PLAYER
	simulation.captures.points[1].contender = ENEMY
	simulation.captures.points[1].progress = 4.0
	var north: Rect2i = simulation.bridges.find_bridge(Vector2i(75, 44))
	var south: Rect2i = simulation.bridges.find_bridge(Vector2i(75, 84))
	check(north.has_area() and south.has_area(), "twee bruggen")
	simulation.blow_bridge(north)
	var cells: Array[Vector2i] = simulation.find_free_cells(Vector2i(72, 44), 1, true)
	var engineer: Unit = Unit.new(ENGINEER, cells[0], Vector2.RIGHT)
	simulation.add_unit(engineer)
	simulation.execute(BridgeCommand.new([engineer] as Array[Unit], north))
	for i: int in range(100):
		simulation.tick()
	check(simulation.bridges.get_share(north) > 0.05, "bezig")
	var state: Dictionary = SaveGames.decode(
		SaveGames.encode(SimulationWriter.new(simulation).write())
	)
	var copy: Simulation = SimulationReader.new(state).create_simulation(scenario, load(CATALOG_PATH))
	for i: int in range(500):
		simulation.tick()
		copy.tick()
	check(copy.blown_bridges.is_empty(), "de brug komt af")
	check_equal(
		SaveGames.encode(SimulationWriter.new(copy).write()),
		SaveGames.encode(SimulationWriter.new(simulation).write()), "zelfde verloop"
	)


func _add_river() -> void:
	_simulation.map.fill_terrain(Rect2i(20, 0, 4, 50), TerrainCatalog.Id.WATER)
	_simulation.map.restore_bridge(BRIDGE)
	_simulation.map.area_changed.emit(Rect2i(20, 0, 4, 50))


func _add_house(name: String, cell: Vector2i) -> Obstacle:
	var house: Obstacle = Obstacle.new(load("res://data/obstacles/%s.tres" % name), cell)
	check(_simulation.map.add_obstacle(house), "plaats voor %s" % name)
	_simulation.captures.add_houses([house])
	return house


func _add(type: UnitType, cell: Vector2i, team: Entity.Team = PLAYER) -> Unit:
	var is_german: bool = type == GERMAN
	var unit: Unit = Unit.new(type, cell, Vector2.RIGHT, ENEMY if is_german else team)
	check(_simulation.add_unit(unit), "plaats op %s" % cell)
	return unit


func _run(ticks: int) -> void:
	for i: int in range(ticks):
		_simulation.tick()
