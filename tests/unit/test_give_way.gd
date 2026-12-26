extends "res://tests/test_case.gd"
## Tanks op een brug of in een smalle straat maken plaats voor wie erachter staat.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PANZER: UnitType = preload("res://data/units/panzer_iv.tres")
## De hindernis loopt van x = 20 tot 24, met een brug op rij 10 en 11 en een tweede ver weg.
const FAR_BRIDGE_ROW: int = 45


func test_tanks_behind_the_first_join_the_fight_on_a_bridge() -> void:
	var simulation: Simulation = Simulation.new(_river_map(2))
	var tanks: Array[Unit] = _add_column(simulation, 6)
	_add_enemies(simulation)
	simulation.execute(AttackMoveCommand.new(tanks, Vector2i(34, 10)))
	var shooters: Dictionary[Entity, bool] = {}
	simulation.combat.shot_fired.connect(
		func(shooter: Entity, _target: Entity) -> void:
			if shooter.team == Entity.Team.PLAYER:
				shooters[shooter] = true
	)
	var furthest: float = 0.0
	for i: int in range(600):
		simulation.tick()
		for tank: Unit in tanks:
			furthest = maxf(furthest, tank.position.y)
	check(shooters.size() >= 5, "maar %d tanks schoten" % shooters.size())
	check(furthest < 25.0, "een tank reed om via rij %.0f" % furthest)
	check(simulation.get_team_units(Entity.Team.ENEMY).is_empty(), "vijand niet verslagen")


func test_first_tank_moves_up_in_a_street_of_one_cell() -> void:
	var simulation: Simulation = Simulation.new(_river_map(1))
	var tanks: Array[Unit] = _add_column(simulation, 3)
	var enemy: Unit = _add(simulation, PANZER, Vector2i(29, 10), Entity.Team.ENEMY)
	enemy.combat.health = 100000.0
	simulation.execute(AttackMoveCommand.new(tanks, Vector2i(34, 10)))
	for i: int in range(200):
		simulation.tick()
		for tank: Unit in tanks:
			tank.combat.health = tank.type.max_health
	for tank: Unit in tanks:
		var distance: float = enemy.distance_from(tank.position)
		check(distance <= tank.type.weapon.attack_range, "tank staat op %.1f" % distance)


func test_short_detour_is_still_allowed() -> void:
	var map: MapData = MapData.new(Vector2i(20, 9), load(CATALOG_PATH))
	map.fill_terrain(Rect2i(8, 0, 2, 9), TerrainCatalog.Id.CLIFF)
	map.fill_terrain(Rect2i(8, 2, 2, 1), TerrainCatalog.Id.ROAD)
	map.fill_terrain(Rect2i(8, 6, 2, 1), TerrainCatalog.Id.ROAD)
	var simulation: Simulation = Simulation.new(map)
	# Een vijand geeft geen ruimte, dus alleen de andere doorgang helpt.
	var truck: UnitType = load("res://data/units/german_truck.tres")
	var blocker: Unit = _add(simulation, truck, Vector2i(8, 2), Entity.Team.ENEMY)
	var tank: Unit = _add(simulation, load("res://data/units/supply_truck.tres"), Vector2i(4, 2))
	simulation.execute(MoveCommand.new([tank], Vector2i(14, 2)))
	for i: int in range(400):
		simulation.tick()
	check_equal(tank.get_cell(), Vector2i(14, 2), "aangekomen")
	check_equal(blocker.get_cell(), Vector2i(8, 2), "vijand bleef staan")


func test_parked_tank_steps_aside() -> void:
	var simulation: Simulation = Simulation.new(_river_map(2))
	var parked: Unit = _add(simulation, TestScenario.SHERMAN, Vector2i(22, 10))
	var tank: Unit = _add(simulation, TestScenario.SHERMAN, Vector2i(17, 10))
	simulation.execute(MoveCommand.new([tank], Vector2i(28, 10)))
	for i: int in range(300):
		simulation.tick()
	check_equal(tank.get_cell(), Vector2i(28, 10), "aangekomen")
	check(parked.position.distance_to(Vector2(22, 10)) < 2.0, "ver weg: %s" % parked.position)
	check(parked.movement.is_idle(), "staat weer stil")


func test_enemies_do_not_make_way() -> void:
	var tank: Unit = Unit.new(TestScenario.SHERMAN, Vector2i(1, 1), Vector2.RIGHT)
	var enemy: Unit = Unit.new(PANZER, Vector2i(2, 1), Vector2.LEFT, Entity.Team.ENEMY)
	check(not GiveWay.can_ask(tank, enemy), "vijand gaat niet opzij")
	var friend: Unit = Unit.new(TestScenario.SHERMAN, Vector2i(2, 1), Vector2.LEFT)
	check(GiveWay.can_ask(tank, friend), "bondgenoot wel")


func _river_map(width: int) -> MapData:
	var map: MapData = MapData.new(Vector2i(45, 50), load(CATALOG_PATH))
	map.fill_terrain(Rect2i(20, 0, 5, 50), TerrainCatalog.Id.WATER)
	map.fill_terrain(Rect2i(20, 10, 5, width), TerrainCatalog.Id.BRIDGE)
	map.fill_terrain(Rect2i(20, FAR_BRIDGE_ROW, 5, 2), TerrainCatalog.Id.BRIDGE)
	return map


func _add_column(simulation: Simulation, count: int) -> Array[Unit]:
	var tanks: Array[Unit] = []
	for i: int in range(count):
		tanks.append(_add(simulation, TestScenario.SHERMAN, Vector2i(16 - i * 2, 10)))
	return tanks


func _add_enemies(simulation: Simulation) -> void:
	for row: int in [9, 12]:
		_add(simulation, PANZER, Vector2i(29, row), Entity.Team.ENEMY)


func _add(
	simulation: Simulation, type: UnitType, cell: Vector2i,
	team: Entity.Team = Entity.Team.PLAYER
) -> Unit:
	var unit: Unit = Unit.new(type, cell, Vector2.RIGHT, team)
	check(simulation.add_unit(unit), "geen plaats op %s" % cell)
	return unit
