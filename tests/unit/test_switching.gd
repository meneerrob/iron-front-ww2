extends "res://tests/test_case.gd"
## Wie op een gebouw schiet, let ook op vijanden die terugschieten.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const FACTORY: BuildingType = preload("res://data/buildings/german_war_factory.tres")
const OUR_FACTORY: BuildingType = preload("res://data/buildings/war_factory.tres")
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const PLACE: Vector2i = Vector2i(14, 10)

var _simulation: Simulation = Simulation.new(MapData.new(Vector2i(40, 40), load(CATALOG_PATH)))


func test_an_advancing_unit_drops_a_building_for_a_soldier() -> void:
	var building: Building = _add_building(FACTORY, ENEMY)
	var unit: Unit = _add(TestScenario.RIFLEMAN, Vector2i(5, 11), PLAYER)
	simulate_advance(unit)
	check_equal(unit.combat.target, building, "eerst het gebouw")
	var soldier: Unit = _add(TestScenario.GERMAN, unit.get_cell() + Vector2i(0, 4), ENEMY)
	soldier.combat.reload_left = 99.0
	_run(CombatSystem.SCAN_INTERVAL)
	check_equal(unit.combat.target, soldier, "dan de soldaat")
	check(unit.combat.is_assaulting(), "het oprukken gaat door")
	soldier.combat.health = 0.0
	_run(120)
	check_equal(unit.combat.target, building, "daarna weer het gebouw")


func test_the_enemy_switches_too() -> void:
	_add_building(OUR_FACTORY, PLAYER)
	var unit: Unit = _add(TestScenario.GERMAN, Vector2i(5, 11), ENEMY)
	simulate_advance(unit)
	var soldier: Unit = _add(TestScenario.RIFLEMAN, unit.get_cell() + Vector2i(0, 4), PLAYER)
	soldier.combat.reload_left = 99.0
	_run(CombatSystem.SCAN_INTERVAL)
	check_equal(unit.combat.target, soldier, "zelfde regel voor de computer")


func test_a_target_chosen_by_the_player_stays() -> void:
	var building: Building = _add_building(FACTORY, ENEMY)
	var unit: Unit = _add(TestScenario.RIFLEMAN, Vector2i(5, 11), PLAYER)
	_simulation.execute(AttackCommand.new([unit], building))
	_run(200)
	var soldier: Unit = _add(TestScenario.GERMAN, unit.get_cell() + Vector2i(0, 4), ENEMY)
	soldier.combat.reload_left = 99.0
	_run(20)
	check_equal(unit.combat.target, building, "het bevel van de speler gaat voor")


func test_a_useless_weapon_does_not_switch() -> void:
	var building: Building = _add_building(FACTORY, ENEMY)
	var unit: Unit = _add(TestScenario.RIFLEMAN, Vector2i(5, 11), PLAYER)
	simulate_advance(unit)
	var tank: Unit = _add(TestScenario.PANZER, unit.get_cell() + Vector2i(0, 4), ENEMY)
	tank.combat.reload_left = 99.0
	_run(20)
	check_equal(unit.combat.target, building, "een geweer doet niets tegen een tank")


func test_a_hit_from_far_away_is_answered() -> void:
	_add_building(FACTORY, ENEMY)
	var unit: Unit = _add(TestScenario.BAZOOKA, Vector2i(5, 11), PLAYER)
	simulate_advance(unit)
	var reach: int = ceili(TestScenario.BAZOOKA.weapon.attack_range) + 1
	var tank: Unit = _add(TestScenario.PANZER, unit.get_cell() + Vector2i(0, reach), ENEMY)
	_simulation.combat._retaliate(unit, tank)
	check_equal(unit.combat.target, tank, "gaat op de schutter af")


## Laat een unit oprukken tot hij op het gebouw schiet.
func simulate_advance(unit: Unit) -> void:
	_simulation.execute(AttackMoveCommand.new([unit], PLACE + Vector2i(-1, 1)))
	for i: int in range(400):
		if unit.combat.target != null and unit.movement.is_idle():
			return
		_run(1)
	check(false, "vindt het gebouw niet")


func _add_building(type: BuildingType, team: Entity.Team) -> Building:
	var building: Building = Building.new(type, PLACE, team)
	check(_simulation.add_building(building), "gebouw past")
	return building


func _add(type: UnitType, cell: Vector2i, team: Entity.Team) -> Unit:
	var unit: Unit = Unit.new(type, cell, Vector2.RIGHT, team)
	check(_simulation.add_unit(unit), "geen plaats op %s" % cell)
	return unit


func _run(ticks: int) -> void:
	for i: int in range(ticks):
		_simulation.tick()
