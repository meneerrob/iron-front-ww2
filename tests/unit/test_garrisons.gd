extends "res://tests/test_case.gd"
## Soldaten die een huis op de kaart bezetten.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const HOUSE: ObstacleType = preload("res://data/obstacles/stone_house_1.tres")
const FARM: ObstacleType = preload("res://data/obstacles/long_farm_1.tres")
const RUIN: ObstacleType = preload("res://data/obstacles/stone_ruin_1.tres")
const RIFLEMAN: UnitType = preload("res://data/units/rifle_infantry.tres")
const GERMAN: UnitType = preload("res://data/units/german_infantry.tres")
const BAZOOKA: UnitType = preload("res://data/units/bazooka_infantry.tres")
const MORTAR: UnitType = preload("res://data/units/mortar_infantry.tres")
const SNIPER: UnitType = preload("res://data/units/sniper.tres")
const MEDIC: UnitType = preload("res://data/units/medic.tres")
const SHERMAN: UnitType = preload("res://data/units/m4_sherman.tres")
const PANZER: UnitType = preload("res://data/units/panzer_iv.tres")
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const SPOT: Vector2i = Vector2i(20, 20)


func test_four_soldiers_enter_and_the_rest_waits_outside() -> void:
	var simulation: Simulation = _create()
	var house: Obstacle = _add_house(simulation)
	var squad: Array[Unit] = _add_squad(simulation, RIFLEMAN, 5, Vector2i(12, 18))
	var tank: Unit = _add_unit(simulation, SHERMAN, Vector2i(12, 24))
	var group: Array[Unit] = squad.duplicate()
	group.append(tank)
	simulation.execute(EnterCommand.new(group, house))
	_advance(simulation, 300)
	check_equal(house.occupants.size(), 4, "vier binnen")
	check_equal(house.team, PLAYER, "het huis is nu van de speler")
	check_equal(simulation.units.size(), 6, "iedereen bestaat nog")
	check(tank.shelter == null and tank.movement.is_idle(), "de tank staat ernaast")
	simulation.execute(UnloadCommand.new(squad))
	check(house.occupants.is_empty(), "iedereen weer buiten")
	check_equal(house.team, Entity.Team.NEUTRAL, "het huis is van niemand")
	var cells: Dictionary[Vector2i, bool] = {}
	for unit: Unit in squad:
		cells[unit.get_cell()] = true
		check(simulation.map.is_walkable(unit.get_cell(), true), "staat op vrije grond")
	check_equal(cells.size(), 5, "elk op een eigen plek")


func test_only_some_soldiers_and_houses_qualify() -> void:
	var simulation: Simulation = _create()
	for type: UnitType in [RIFLEMAN, BAZOOKA, SNIPER, MEDIC]:
		check(GarrisonSystem.can_shelter(Unit.new(type, SPOT, Vector2.RIGHT)), type.display_name)
	for type: UnitType in [MORTAR, SHERMAN]:
		check(not GarrisonSystem.can_shelter(Unit.new(type, SPOT, Vector2.RIGHT)), type.display_name)
	check(not GarrisonSystem.is_open_to(Obstacle.new(RUIN, SPOT), PLAYER), "ruïne niet")
	var house: Obstacle = _add_house(simulation)
	_put_inside(simulation, house, GERMAN, 1, ENEMY)
	check(not GarrisonSystem.is_open_to(house, PLAYER), "niet bij de vijand naar binnen")


func test_the_house_takes_all_damage_and_collapses() -> void:
	var simulation: Simulation = _create()
	var house: Obstacle = _add_house(simulation)
	var inside: Array[Unit] = _put_inside(simulation, house, GERMAN, 4, ENEMY)
	var tank: Unit = _add_unit(simulation, SHERMAN, Vector2i(14, 20))
	_advance(simulation, 200)
	check(house.combat.health < house.get_max_health(), "tank schiet vanzelf op een bezet huis")
	for unit: Unit in inside:
		check_equal(unit.combat.health, 60.0, "binnen is iedereen veilig")
	house.combat.health = house.get_max_health()
	simulation.bombard(PLAYER, house.position, 0.5, 2, 0.5)
	_advance(simulation, 80)
	check(inside.all(func(unit: Unit) -> bool: return unit.combat.health == 60.0), "ook voor granaten")
	var seconds: float = 0.0
	while not house.combat.is_dead() and seconds < 60.0:
		tank.combat.health = 320.0
		_advance(simulation, 1)
		seconds += Simulation.TICK_SECONDS
	check(house.combat.is_dead(), "het huis stort in")
	check(
		inside.all(func(unit: Unit) -> bool: return unit.shelter == null), "iedereen staat buiten"
	)
	check_equal(inside[0].combat.health <= 30.0, true, "gewond")


func test_rifles_need_an_order_but_can_win() -> void:
	var simulation: Simulation = _create()
	var house: Obstacle = _add_house(simulation, FARM)
	_put_inside(simulation, house, MEDIC, 1, ENEMY)
	var squad: Array[Unit] = _add_squad(simulation, RIFLEMAN, 4, Vector2i(17, 18))
	_advance(simulation, 100)
	check_equal(house.combat.health, house.get_max_health(), "niet vanzelf")
	simulation.execute(AttackCommand.new(squad, house))
	var seconds: float = _advance_until_ruined(simulation, house)
	check(seconds > 5.0 and seconds < 12.0, "vier geweren: %.1f seconden" % seconds)


func test_every_held_house_falls_soon_to_a_single_tank() -> void:
	for type: ObstacleType in [HOUSE, FARM]:
		var simulation: Simulation = _create()
		var house: Obstacle = _add_house(simulation, type)
		_put_inside(simulation, house, MEDIC, 1, ENEMY)
		var tank: Unit = _add_unit(simulation, SHERMAN, Vector2i(16, 20))
		simulation.execute(AttackCommand.new([tank], house))
		var seconds: float = _advance_until_ruined(simulation, house)
		check(seconds > 9.0 and seconds < 18.0, "%s: %.1f seconden" % [type.display_name, seconds])


func test_soldiers_fire_further_from_inside() -> void:
	var simulation: Simulation = _create()
	var house: Obstacle = _add_house(simulation)
	var inside: Array[Unit] = _put_inside(simulation, house, RIFLEMAN, 1, PLAYER)
	# De muur ligt op 19,5; dit is 5,5 cellen verder.
	var target: Unit = _add_unit(simulation, MEDIC, Vector2i(14, 20), ENEMY)
	_advance(simulation, 60)
	check(target.combat.health < 55.0, "één cel verder dan buiten")
	check(inside[0].shelter == house, "blijft binnen")
	var far: Unit = _add_unit(simulation, GERMAN, Vector2i(5, 20), ENEMY)
	simulation.execute(AttackCommand.new(inside, far))
	check(inside[0].shelter == null, "gaat naar buiten voor een doel buiten bereik")


func test_enemy_rifles_storm_a_held_house() -> void:
	var simulation: Simulation = _create()
	var house: Obstacle = _add_house(simulation)
	_put_inside(simulation, house, RIFLEMAN, 1, PLAYER)
	_add_squad(simulation, GERMAN, 6, Vector2i(17, 18), ENEMY)
	_advance(simulation, 60)
	check(house.combat.health < house.get_max_health(), "de computer beveelt het zelf")


func test_moving_out_and_orders_in_a_row() -> void:
	var simulation: Simulation = _create()
	var house: Obstacle = _add_house(simulation)
	var inside: Array[Unit] = _put_inside(simulation, house, RIFLEMAN, 2, PLAYER)
	simulation.execute(MoveCommand.new(inside, Vector2i(10, 10)))
	var back: EnterCommand = EnterCommand.new(inside, house)
	back.is_queued = true
	simulation.execute(back)
	check(house.occupants.is_empty(), "naar buiten")
	_advance(simulation, 60)
	check(house.occupants.is_empty(), "eerst naar de aangewezen plek")
	_advance(simulation, 500)
	check_equal(house.occupants.size(), 2, "en daarna weer naar binnen")


func test_a_medic_heals_inside_only() -> void:
	var simulation: Simulation = _create()
	var house: Obstacle = _add_house(simulation)
	var wounded: Unit = _put_inside(simulation, house, RIFLEMAN, 1, PLAYER)[0]
	wounded.combat.health = 20.0
	var outside: Unit = _add_unit(simulation, MEDIC, Vector2i(18, 20))
	_advance(simulation, 60)
	check_equal(wounded.combat.health, 20.0, "van buiten gaat het niet")
	check_equal(outside.get_cell(), Vector2i(18, 20), "en hij blijft staan")
	_put_inside(simulation, house, MEDIC, 1, PLAYER)
	_advance(simulation, 100)
	check(wounded.combat.health > 40.0, "binnen wel")


func test_a_garrison_survives_saving() -> void:
	var scenario: VillageScenario = VillageScenario.new()
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var troops: Array[Unit] = simulation.get_team_units(PLAYER).filter(GarrisonSystem.can_shelter)
	var houses: Array[Obstacle] = simulation.map.obstacles.filter(
		func(obstacle: Obstacle) -> bool: return GarrisonSystem.is_open_to(obstacle, PLAYER)
	)
	houses.sort_custom(
		func(a: Obstacle, b: Obstacle) -> bool:
			return a.distance_from(troops[0].position) < b.distance_from(troops[0].position)
	)
	simulation.garrisons.enter(troops[0], houses[0])
	simulation.garrisons.enter(troops[1], houses[0])
	simulation.execute(EnterCommand.new(troops.slice(2, 5), houses[1]))
	_advance(simulation, 10)
	var state: Dictionary = SaveGames.decode(
		SaveGames.encode(SimulationWriter.new(simulation).write())
	)
	var copy: Simulation = SimulationReader.new(state).create_simulation(
		scenario, load(CATALOG_PATH)
	)
	check(SimulationWriter.new(copy).write() == state, "gelijk na laden")
	_advance(simulation, 600)
	_advance(copy, 600)
	check(not houses[1].occupants.is_empty(), "aangekomen")
	check(
		SimulationWriter.new(copy).write() == SimulationWriter.new(simulation).write(),
		"en verloopt daarna hetzelfde"
	)


func test_the_house_is_free_again_when_nobody_is_left_inside() -> void:
	var simulation: Simulation = _create()
	var house: Obstacle = _add_house(simulation)
	for unit: Unit in _put_inside(simulation, house, GERMAN, 2, ENEMY):
		unit.combat.health = 0.0
	_advance(simulation, 1)
	check(house.occupants.is_empty(), "plekken vrij")
	check(GarrisonSystem.is_open_to(house, PLAYER), "open voor iedereen")


func test_a_sniper_fires_from_a_house_without_extra_reach() -> void:
	var simulation: Simulation = _create()
	var house: Obstacle = _add_house(simulation)
	var sniper: Unit = _add_unit(simulation, SNIPER, Vector2i(16, 20))
	simulation.execute(EnterCommand.new([sniper] as Array[Unit], house))
	_advance(simulation, 200)
	check_equal(sniper.shelter, house, "de sniper zit binnen")
	check_equal(sniper.get_attack_range(), SNIPER.weapon.attack_range, "gewoon bereik")
	var victim: Unit = _add_unit(simulation, GERMAN, house.get_area().end + Vector2i(7, 0), ENEMY)
	_advance(simulation, 100)
	check(victim.combat.is_dead(), "schiet vanuit het raam")


func test_another_house_blocks_the_view_from_a_window() -> void:
	var simulation: Simulation = _create()
	var house: Obstacle = _add_house(simulation)
	_put_inside(simulation, house, RIFLEMAN, 2, PLAYER)
	var beside: Vector2i = Vector2i(house.get_area().end.x + 1, SPOT.y)
	check(simulation.map.add_obstacle(Obstacle.new(HOUSE, beside)), "buurhuis past")
	var victim: Unit = _add_unit(
		simulation, GERMAN, Vector2i(beside.x + HOUSE.footprint.x, SPOT.y), ENEMY
	)
	_advance(simulation, 60)
	check_equal(victim.combat.health, victim.get_max_health(), "het buurhuis staat ertussen")


func test_the_enemy_holds_more_houses_on_a_higher_level() -> void:
	var held: Array[int] = []
	for level: Difficulty.Level in [Difficulty.Level.EASY, Difficulty.Level.HARD]:
		var scenario: VillageScenario = VillageScenario.new()
		scenario.difficulty = level
		var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
		var houses: Array[Obstacle] = simulation.map.obstacles.filter(
			func(house: Obstacle) -> bool: return not house.occupants.is_empty()
		)
		for house: Obstacle in houses:
			check_equal(house.team, ENEMY, "alleen de vijand zit binnen")
			check(house.occupants.size() <= Difficulty.HOUSE_SQUAD[level], "niet te vol")
		check_equal(simulation.units.size(), scenario.create_units().size(), "geen extra soldaten")
		held.append(houses.size())
	check(held[0] >= 1 and held[0] <= Difficulty.HELD_HOUSES[Difficulty.Level.EASY], "makkelijk: een paar")
	check(held[1] > held[0], "moeilijk: meer dan makkelijk")


func test_waiting_enemies_take_the_house_near_their_rally_point() -> void:
	var simulation: Simulation = _create()
	var house: Obstacle = _add_house(simulation)
	var squad: Array[Unit] = _add_squad(simulation, GERMAN, 5, Vector2i(12, 18), ENEMY)
	var planner: HousePlanner = HousePlanner.new(simulation, ENEMY)
	planner.think(squad, SPOT + Vector2i(-3, 0), 1, 3)
	planner.think(squad, SPOT + Vector2i(-3, 0), 1, 3)
	_advance(simulation, 300)
	check_equal(house.occupants.size(), 3, "één groepje binnen")


func _advance_until_ruined(simulation: Simulation, house: Obstacle) -> float:
	var seconds: float = 0.0
	while not house.combat.is_dead() and seconds < 120.0:
		_advance(simulation, 1)
		seconds += Simulation.TICK_SECONDS
	return seconds


func _create() -> Simulation:
	return Simulation.new(MapData.new(Vector2i(40, 40), load(CATALOG_PATH)))


func _add_house(simulation: Simulation, type: ObstacleType = HOUSE) -> Obstacle:
	var house: Obstacle = Obstacle.new(type, SPOT)
	check(simulation.map.add_obstacle(house), "huis past")
	return house


func _add_unit(
	simulation: Simulation, type: UnitType, at: Vector2i, team: Entity.Team = PLAYER
) -> Unit:
	var unit: Unit = Unit.new(type, at, Vector2.RIGHT, team)
	check(simulation.add_unit(unit), "unit past")
	return unit


func _add_squad(
	simulation: Simulation, type: UnitType, count: int, at: Vector2i, team: Entity.Team = PLAYER
) -> Array[Unit]:
	var squad: Array[Unit] = []
	for i: int in range(count):
		squad.append(_add_unit(simulation, type, at + Vector2i(0, i), team))
	return squad


func _put_inside(
	simulation: Simulation, house: Obstacle, type: UnitType, count: int, team: Entity.Team
) -> Array[Unit]:
	var squad: Array[Unit] = _add_squad(simulation, type, count, Vector2i(30, 30), team)
	for unit: Unit in squad:
		simulation.garrisons.enter(unit, house)
	return squad


func _advance(simulation: Simulation, ticks: int) -> void:
	for i: int in range(ticks):
		simulation.tick()
