extends "res://tests/test_case.gd"
## Aanvallen van de computer: eerst infanterie, later samen met voertuigen, en af en toe
## een groot offensief.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PROFILE: AiProfile = preload("res://data/ai/medium.tres")
const PANZER: UnitType = preload("res://data/units/panzer_iv.tres")
const HALFTRACK: UnitType = preload("res://data/units/sdkfz_251.tres")
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY


func test_the_first_attacks_are_only_infantry() -> void:
	var army: ArmyCommander = _create_army(8, 6)
	var early: Array[Unit] = army.pick_group(army.get_reserve(), PROFILE.armor_seconds - 1.0)
	check_equal(early.size(), PROFILE.first_attack_size, "volle grootte")
	check(early.all(_is_infantry), "alleen infanterie")
	var late: Array[Unit] = army.pick_group(army.get_reserve(), PROFILE.armor_seconds)
	check_equal(late.size(), PROFILE.first_attack_size, "zelfde grootte")
	check_equal(late.filter(_is_infantry).size(), 4, "minstens de helft infanterie")
	check(late.any(func(unit: Unit) -> bool: return unit.type == HALFTRACK), "halftrack gaat mee")


func test_every_third_attack_is_an_offensive() -> void:
	var army: ArmyCommander = _create_army(14, 14)
	check_equal(army.get_next_size(), army.attack_size, "gewone aanval")
	army.launches = 2
	check(army.is_offensive_next(), "de derde is groot")
	var size: int = roundi(army.attack_size * PROFILE.offensive_scale)
	check_equal(army.pick_group(army.get_reserve(), 600.0).size(), size, "veel groter")
	army.launches = 3
	check(not army.is_offensive_next(), "daarna weer gewoon")


func test_vehicles_do_not_wait_forever_for_infantry() -> void:
	var army: ArmyCommander = _create_army(1, 8)
	army.next_attack = 600.0
	check_equal(army.pick_group(army.get_reserve(), 600.0).size(), 2, "eerst wachten ze")
	var late: float = 600.0 + 2.0 * ArmyCommander.PATIENCE_SECONDS
	check_equal(army.pick_group(army.get_reserve(), late).size(), 7, "daarna gaat iedereen")


func test_a_mixed_group_arrives_together() -> void:
	var simulation: Simulation = _create()
	var tank: Unit = _add(simulation, PANZER, Vector2(4, 10))
	var soldier: Unit = _add(simulation, TestScenario.GERMAN, Vector2(4, 13))
	var command: AttackMoveCommand = AttackMoveCommand.new([tank, soldier], Vector2i(34, 12))
	command.pace = TestScenario.GERMAN.speed
	simulation.execute(command)
	_advance(simulation, 20 * 9)
	check(absf(tank.position.x - soldier.position.x) < 3.0, "tank blijft bij de infanterie")
	simulation.execute(MoveCommand.new([tank], Vector2i(34, 10)))
	check_equal(tank.movement.pace, 0.0, "een nieuw bevel heft het tempo op")


func test_who_fights_drives_at_full_speed() -> void:
	var simulation: Simulation = _create()
	var tank: Unit = _add(simulation, PANZER, Vector2(4, 10))
	tank.movement.pace = 1.0
	check_equal(MovementSystem.get_speed(tank), 1.0, "onderweg")
	tank.combat.target = _add(simulation, TestScenario.RIFLEMAN, Vector2(9, 10), PLAYER)
	check_equal(MovementSystem.get_speed(tank), PANZER.speed, "in gevecht")


func test_easy_leads_up_to_normal() -> void:
	for script: GDScript in SkirmishScenario.get_maps() + [FirstStrikeScenario]:
		var profiles: Array[AiProfile] = []
		for level: Difficulty.Level in Difficulty.NAMES:
			var scenario: Scenario = script.new()
			scenario.difficulty = level
			profiles.append(scenario.create_enemy_profile())
		var easy: AiProfile = profiles[Difficulty.Level.EASY]
		var normal: AiProfile = profiles[Difficulty.Level.NORMAL]
		check(easy.first_attack_seconds > normal.first_attack_seconds, "later")
		check(easy.armor_seconds > normal.armor_seconds, "voertuigen later")
		check(easy.max_attack_size < normal.max_attack_size, "kleiner")
		for profile: AiProfile in profiles:
			check(profile.first_attack_seconds < profile.armor_seconds, "eerst infanterie")
			check(profile.offensive_every > 0 and profile.combines_arms, "offensieven")


func test_free_battles_start_with_light_tanks() -> void:
	for script: GDScript in SkirmishScenario.get_maps():
		var types: Array = (script.new() as Scenario).create_units().filter(
			func(unit: Unit) -> bool: return unit.team == PLAYER and unit.type.is_vehicle()
		).map(func(unit: Unit) -> UnitType: return unit.type)
		check_equal(types, [CountryScenario.STUART, CountryScenario.STUART], "twee M5's")


func _create_army(soldiers: int, vehicles: int) -> ArmyCommander:
	var simulation: Simulation = _create()
	var army: ArmyCommander = ArmyCommander.new(simulation, ENEMY, PROFILE)
	for i: int in range(vehicles):
		_add(simulation, HALFTRACK if i == vehicles - 1 else PANZER, Vector2(4 + i * 2, 5))
	for i: int in range(soldiers):
		_add(simulation, TestScenario.GERMAN, Vector2(4 + i, 12))
	return army


func _is_infantry(unit: Unit) -> bool:
	return unit.is_on_foot()


func _create() -> Simulation:
	return Simulation.new(MapData.new(Vector2i(40, 30), load(CATALOG_PATH)))


func _add(
	simulation: Simulation, type: UnitType, at: Vector2, team: Entity.Team = ENEMY
) -> Unit:
	var unit: Unit = Unit.new(type, at, Vector2.RIGHT, team)
	simulation.add_unit(unit)
	return unit


func _advance(simulation: Simulation, ticks: int) -> void:
	for i: int in range(ticks):
		simulation.tick()
