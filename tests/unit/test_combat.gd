extends "res://tests/test_case.gd"

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY


func test_damage_depends_on_armor() -> void:
	var rifle: WeaponType = TestScenario.RIFLEMAN.weapon
	var bazooka: WeaponType = TestScenario.BAZOOKA.weapon
	var heavy: WeaponType.Armor = WeaponType.Armor.HEAVY
	var none: WeaponType.Armor = WeaponType.Armor.NONE
	check(rifle.get_damage_against(none) > rifle.get_damage_against(heavy) * 5, "geweer")
	check(bazooka.get_damage_against(heavy) > bazooka.get_damage_against(none), "bazooka")


func test_units_in_range_fight_without_orders() -> void:
	var simulation: Simulation = _create()
	var ours: Unit = _add(simulation, TestScenario.SHERMAN, Vector2i(5, 5), PLAYER)
	var theirs: Unit = _add(simulation, TestScenario.GERMAN, Vector2i(9, 5), ENEMY)
	var died: Array[Unit] = []
	simulation.unit_died.connect(func(unit: Unit) -> void: died.append(unit))
	_run(simulation, 200)
	check_equal(died, [theirs] as Array[Unit], "de infanterist verliest")
	check(not simulation.units.has(theirs), "verwijderd uit de lijst")
	check(ours.combat.target == null, "doel losgelaten")
	check(simulation.add_unit(_unit(TestScenario.GERMAN, Vector2i(9, 5), ENEMY)), "cel is vrij")


func test_units_out_of_range_stay_calm() -> void:
	var simulation: Simulation = _create()
	var ours: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2i(2, 2), PLAYER)
	var theirs: Unit = _add(simulation, TestScenario.GERMAN, Vector2i(20, 2), ENEMY)
	_run(simulation, 200)
	check_equal(theirs.combat.health, theirs.type.max_health, "geen schade")
	check_equal(ours.get_cell(), Vector2i(2, 2), "blijft staan")


func test_attack_order_chases_the_target() -> void:
	var simulation: Simulation = _create()
	var ours: Unit = _add(simulation, TestScenario.SHERMAN, Vector2i(2, 2), PLAYER)
	var theirs: Unit = _add(simulation, TestScenario.GERMAN, Vector2i(25, 25), ENEMY)
	simulation.execute(AttackCommand.new([ours], theirs))
	_run(simulation, 60)
	simulation.execute(MoveCommand.new([theirs], Vector2i(25, 3))) # Het doel loopt weg.
	_run(simulation, 900)
	check(theirs.combat.is_dead(), "doel ingehaald en vernietigd")
	check(ours.movement.is_idle(), "staat daarna stil")


func test_attack_on_own_unit_is_ignored() -> void:
	var simulation: Simulation = _create()
	var first: Unit = _add(simulation, TestScenario.SHERMAN, Vector2i(2, 2), PLAYER)
	var second: Unit = _add(simulation, TestScenario.SHERMAN, Vector2i(4, 2), PLAYER)
	simulation.execute(AttackCommand.new([first], second))
	_run(simulation, 100)
	check_equal(second.combat.health, second.type.max_health, "geen schade")


func test_move_order_cancels_an_attack() -> void:
	var simulation: Simulation = _create()
	var ours: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2i(2, 2), PLAYER)
	var theirs: Unit = _add(simulation, TestScenario.GERMAN, Vector2i(25, 25), ENEMY)
	simulation.execute(AttackCommand.new([ours], theirs))
	_run(simulation, 40)
	simulation.execute(MoveCommand.new([ours], Vector2i(2, 12)))
	_run(simulation, 400)
	check_equal(ours.get_cell(), Vector2i(2, 12), "volgt het nieuwe bevel")
	check(ours.combat.target == null, "geen doel meer")


func test_only_vehicles_fire_while_moving() -> void:
	for type: UnitType in [TestScenario.SHERMAN, TestScenario.RIFLEMAN]:
		var simulation: Simulation = _create()
		var ours: Unit = _add(simulation, type, Vector2i(2, 5), PLAYER)
		_add(simulation, TestScenario.PANZER, Vector2i(12, 8), ENEMY).combat.reload_left = 999.0
		var shots_moving: Array[int] = [0]
		simulation.combat.shot_fired.connect(
			func(shooter: Entity, _target: Entity) -> void:
				if shooter == ours and not ours.movement.is_idle():
					shots_moving[0] += 1
		)
		simulation.execute(MoveCommand.new([ours], Vector2i(25, 5)))
		_run(simulation, 250)
		check_equal(shots_moving[0] > 0, type.is_vehicle(), type.display_name)


func test_splash_hits_enemies_but_not_friends() -> void:
	var simulation: Simulation = _create()
	var ours: Unit = _add(simulation, TestScenario.SHERMAN, Vector2i(5, 5), PLAYER)
	var friend: Unit = _add(simulation, TestScenario.SHERMAN, Vector2i(10, 4), PLAYER)
	var target: Unit = _add(simulation, TestScenario.PANZER, Vector2i(10, 5), ENEMY)
	var bystander: Unit = _add(simulation, TestScenario.GERMAN, Vector2i(10, 6), ENEMY)
	for unit: Unit in [friend, target, bystander]:
		unit.combat.reload_left = 999.0
	ours.type = ours.type.duplicate()
	ours.type.weapon = ours.type.weapon.duplicate()
	ours.type.weapon.splash_radius = 1.5
	simulation.execute(AttackCommand.new([ours], target))
	_run(simulation, 60)
	check(target.combat.health < target.type.max_health, "doel geraakt")
	check(bystander.combat.health < bystander.type.max_health, "vijand ernaast geraakt")
	check_equal(friend.combat.health, friend.type.max_health, "eigen unit niet geraakt")


func test_idle_unit_strikes_back() -> void:
	var simulation: Simulation = _create()
	# De Sherman schiet verder dan de infanterist.
	_add(simulation, TestScenario.SHERMAN, Vector2i(5, 5), PLAYER)
	var theirs: Unit = _add(simulation, TestScenario.GERMAN, Vector2i(11, 5), ENEMY)
	_run(simulation, 40)
	check(theirs.position.x < 11.0 or theirs.combat.is_dead(), "gaat op de aanvaller af")


func test_nearby_friends_help() -> void:
	var simulation: Simulation = _create()
	var victim: Unit = _add(simulation, TestScenario.SHERMAN, Vector2i(10, 5), PLAYER)
	var near: Unit = _add(simulation, TestScenario.SHERMAN, Vector2i(7, 5), PLAYER)
	var far: Unit = _add(simulation, TestScenario.SHERMAN, Vector2i(2, 20), PLAYER)
	var busy: Unit = _add(simulation, TestScenario.SHERMAN, Vector2i(8, 8), PLAYER)
	var attacker: Unit = _add(simulation, TestScenario.PANZER, Vector2i(16, 5), ENEMY)
	simulation.execute(MoveCommand.new([busy], Vector2i(8, 25)))
	_run(simulation, 60)
	check(victim.combat.health < victim.type.max_health, "wordt beschoten")
	check_equal(near.combat.target, attacker, "bondgenoot helpt")
	check(far.combat.target == null, "te ver weg")
	check(busy.combat.target == null, "wie een bevel uitvoert, gaat door")


func test_turret_turns_before_firing() -> void:
	var simulation: Simulation = _create()
	var ours: Unit = _add(simulation, TestScenario.SHERMAN, Vector2i(10, 5), PLAYER)
	var theirs: Unit = _add(simulation, TestScenario.PANZER, Vector2i(6, 5), ENEMY)
	var angles: Array[float] = []
	simulation.combat.shot_fired.connect(
		func(shooter: Entity, _target: Entity) -> void:
			if shooter == ours:
				angles.append(absf(angle_difference(ours.combat.turret_angle, PI)))
	)
	_run(simulation, 12)
	check(angles.is_empty(), "vuurt niet voordat de koepel gedraaid is")
	_run(simulation, 60)
	check(not angles.is_empty() and angles[0] < 0.2, "vuurt gericht")
	check(theirs.combat.health < theirs.type.max_health, "raakt het doel")


func test_large_battle_ends_with_one_side() -> void:
	var simulation: Simulation = _create(Vector2i(50, 30))
	var types: Array[UnitType] = [TestScenario.RIFLEMAN, TestScenario.BAZOOKA, TestScenario.SHERMAN]
	var enemy_types: Array[UnitType] = [TestScenario.GERMAN, TestScenario.GERMAN, TestScenario.PANZER]
	for i: int in range(50):
		_add(simulation, types[i % 3], Vector2i(2 + i / 10, 5 + i % 10), PLAYER)
		_add(simulation, enemy_types[i % 3], Vector2i(47 - i / 10, 5 + i % 10), ENEMY)
	var started: int = Time.get_ticks_usec()
	var ticks: int = 0
	while ticks < 6000 and _has_both(simulation):
		for unit: Unit in simulation.units:
			if unit.combat.target == null and ticks % 20 == 0:
				var other: Entity.Team = ENEMY if unit.team == PLAYER else PLAYER
				simulation.execute(AttackCommand.new([unit], simulation.get_team_units(other)[0]))
		simulation.tick()
		ticks += 1
	var average: float = (Time.get_ticks_usec() - started) / 1000.0 / ticks
	print("  METING gevecht 50 tegen 50: %d tikken, gemiddeld %.2f ms, over %d om %d" % [
		ticks, average, simulation.get_team_units(PLAYER).size(),
		simulation.get_team_units(ENEMY).size()
	])
	check(not _has_both(simulation), "gevecht loopt vast")


func test_reinforcements_only_get_empty_cells() -> void:
	var simulation: Simulation = _create()
	var walker: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2i(8, 10), PLAYER)
	_add(simulation, TestScenario.RIFLEMAN, Vector2i(11, 10), PLAYER)
	simulation.execute(MoveCommand.new([walker], Vector2i(20, 10)))
	_run(simulation, 25)
	var cells: Array[Vector2i] = simulation.find_free_cells(Vector2i(10, 10), 30)
	check_equal(cells.size(), 30, "genoeg cellen")
	for cell: Vector2i in cells:
		check(simulation.add_unit(_unit(TestScenario.GERMAN, cell, PLAYER)), "bezet: %s" % cell)


func _has_both(simulation: Simulation) -> bool:
	return (
		not simulation.get_team_units(PLAYER).is_empty()
		and not simulation.get_team_units(ENEMY).is_empty()
	)


func _create(size: Vector2i = Vector2i(30, 30)) -> Simulation:
	return Simulation.new(MapData.new(size, load(CATALOG_PATH)))


func _unit(type: UnitType, cell: Vector2i, team: Entity.Team) -> Unit:
	return Unit.new(type, cell, Vector2.RIGHT, team)


func _add(simulation: Simulation, type: UnitType, cell: Vector2i, team: Entity.Team) -> Unit:
	var unit: Unit = _unit(type, cell, team)
	check(simulation.add_unit(unit), "geen plaats op %s" % cell)
	return unit


func _run(simulation: Simulation, ticks: int) -> void:
	for i: int in range(ticks):
		simulation.tick()
