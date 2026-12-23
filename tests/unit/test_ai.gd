extends "res://tests/test_case.gd"

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const PROFILE: AiProfile = preload("res://data/ai/medium.tres")


func test_attack_move_fights_and_then_continues() -> void:
	var simulation: Simulation = Simulation.new(_open_map())
	var units: Array[Unit] = []
	for i: int in range(5):
		units.append(Unit.new(TestScenario.RIFLEMAN, Vector2(3, 10 + i), Vector2.RIGHT))
		simulation.add_unit(units[i])
	var enemy: Unit = Unit.new(TestScenario.GERMAN, Vector2(18, 14), Vector2.LEFT, ENEMY)
	simulation.add_unit(enemy)
	simulation.execute(AttackMoveCommand.new(units, Vector2i(33, 12)))
	_run(simulation, 1200)
	check(enemy.combat.is_dead(), "vijand onderweg uitgeschakeld")
	for unit: Unit in units:
		if not unit.combat.is_dead():
			check(unit.position.distance_to(Vector2(33, 12)) < 5.0, "aangekomen: %s" % unit.position)
			check(not unit.combat.is_assaulting(), "bevel is klaar")


func test_plain_move_ends_an_attack_move() -> void:
	var simulation: Simulation = Simulation.new(_open_map())
	var unit: Unit = Unit.new(TestScenario.RIFLEMAN, Vector2(3, 10), Vector2.RIGHT)
	simulation.add_unit(unit)
	simulation.execute(AttackMoveCommand.new([unit], Vector2i(33, 12)))
	_run(simulation, 20)
	simulation.execute(MoveCommand.new([unit], Vector2i(3, 20)))
	_run(simulation, 300)
	check_equal(unit.get_cell(), Vector2i(3, 20), "volgt het nieuwe bevel")


func test_ai_builds_a_base_and_earns_money() -> void:
	var simulation: Simulation = _create_battle()
	var ai: AiPlayer = AiPlayer.new(simulation, ENEMY, PROFILE)
	_run(simulation, 20 * 180, ai)
	var state: TeamState = simulation.teams[ENEMY]
	for type: BuildingType in PROFILE.build_order:
		check(state.owns(type), "%s staat" % type.display_name)
	check(not state.has_low_power(), "genoeg stroom")
	var trucks: int = simulation.get_team_units(ENEMY).filter(_is_truck).size()
	check_equal(trucks, PROFILE.truck_count, "vrachtwagens")
	check(ai.army.get_reserve().size() >= PROFILE.first_attack_size, "leger in opbouw")
	_check_lanes(simulation)


func test_ai_rebuilds_what_is_destroyed() -> void:
	var simulation: Simulation = _create_battle()
	var ai: AiPlayer = AiPlayer.new(simulation, ENEMY, PROFILE)
	_run(simulation, 20 * 150, ai)
	var state: TeamState = simulation.teams[ENEMY]
	state.credits = 5000
	for building: Building in state.buildings:
		if building.type == PROFILE.power_plant:
			building.combat.health = 0.0
	_run(simulation, 20 * 60, ai)
	check(state.owns(PROFILE.power_plant), "centrale herbouwd")


func test_ai_attacks_after_about_four_minutes() -> void:
	var simulation: Simulation = _create_battle()
	var ai: AiPlayer = AiPlayer.new(simulation, ENEMY, PROFILE)
	var waves: Array[int] = []
	var hits: Array[Entity] = []
	ai.army.attack_launched.connect(func(size: int) -> void: waves.append(size))
	simulation.combat.entity_damaged.connect(
		func(victim: Entity) -> void:
			if victim.team == PLAYER and victim is Building:
				hits.append(victim)
	)
	_run(simulation, 20 * 235, ai)
	check(waves.is_empty(), "nog geen aanval voor de vierde minuut")
	_run(simulation, 20 * 20, ai)
	check_equal(waves.size(), 1, "eerste aanval")
	_run(simulation, 20 * 100, ai)
	check(not hits.is_empty(), "de aanval bereikt de basis van de speler")


func test_ai_defends_its_base() -> void:
	var simulation: Simulation = _create_battle()
	var ai: AiPlayer = AiPlayer.new(simulation, ENEMY, PROFILE)
	_run(simulation, 20 * 150, ai)
	var intruder: Unit = Unit.new(
		TestScenario.RIFLEMAN, simulation.find_free_cells(Vector2i(46, 14), 1)[0], Vector2.RIGHT
	)
	simulation.add_unit(intruder)
	check_equal(ai.army.find_threat(), intruder, "indringer gezien")
	_run(simulation, 20 * 25, ai)
	check(intruder.combat.is_dead(), "indringer uitgeschakeld")


func test_defeat_is_reported_once() -> void:
	var simulation: Simulation = _create_battle()
	var defeated: Array[Entity.Team] = []
	simulation.team_defeated.connect(func(team: Entity.Team) -> void: defeated.append(team))
	_run(simulation, 5)
	check(defeated.is_empty(), "nog niemand verslagen")
	for building: Building in simulation.teams[ENEMY].buildings:
		if building.type.weapon == null:
			building.combat.health = 0.0
	_run(simulation, 5)
	check_equal(defeated, [ENEMY] as Array[Entity.Team], "vijand verslagen, geschut telt niet")


func test_time_is_readable() -> void:
	check_equal(EndScreen.format_time(754.6), "12:34", "minuten en seconden")
	check_equal(EndScreen.format_time(61.0), "1:01", "voorloopnul")


## Rond elk gebouw moet een unit kunnen lopen.
func _check_lanes(simulation: Simulation) -> void:
	for building: Building in simulation.teams[ENEMY].buildings:
		for cell: Vector2i in MapData.cells_in(building.get_area().grow(1)):
			var other: RefCounted = simulation.map.get_occupant(cell)
			check(other == null or other == building, "%s staat klem" % building.type.display_name)


func _is_truck(unit: Unit) -> bool:
	return unit.harvest != null


func _create_battle() -> Simulation:
	var scenario: BaseScenario = BaseScenario.new()
	var simulation: Simulation = Simulation.new(TestMapBuilder.build(load(CATALOG_PATH)))
	for obstacle: Obstacle in scenario.create_obstacles():
		simulation.map.add_obstacle(obstacle)
	for point: SupplyPoint in scenario.create_supply_points():
		simulation.add_supply_point(point)
	for building: Building in scenario.create_buildings():
		simulation.add_building(building)
	for unit: Unit in scenario.create_units():
		simulation.add_unit(unit)
	return simulation


func _open_map() -> MapData:
	return MapData.new(Vector2i(40, 30), load(CATALOG_PATH))


func _run(simulation: Simulation, ticks: int, ai: AiPlayer = null) -> void:
	for i: int in range(ticks):
		simulation.tick()
		if ai != null:
			ai.tick()
