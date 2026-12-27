extends "res://tests/test_case.gd"
## Troepen kiezen eerst het doel waar hun wapen goed tegen is.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const BAZOOKA: UnitType = preload("res://data/units/bazooka_infantry.tres")
const PANZERSCHRECK: UnitType = preload("res://data/units/german_rocket.tres")
const GREYHOUND: UnitType = preload("res://data/units/m8_greyhound.tres")
const TRUCK: UnitType = preload("res://data/units/german_truck.tres")
const RIFLEMAN: UnitType = TestScenario.RIFLEMAN
const GERMAN: UnitType = TestScenario.GERMAN
const SHERMAN: UnitType = TestScenario.SHERMAN
const PANZER: UnitType = TestScenario.PANZER
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY

var _simulation: Simulation = Simulation.new(MapData.new(Vector2i(50, 50), load(CATALOG_PATH)))


func test_everyone_picks_what_his_weapon_is_good_at() -> void:
	# Het verkeerde doel staat steeds dichterbij.
	_check_choice(BAZOOKA, PANZER, GERMAN)
	_check_choice(BAZOOKA, load("res://data/units/sdkfz_222.tres"), GERMAN)
	_check_choice(RIFLEMAN, GERMAN, PANZER)
	_check_choice(GREYHOUND, GERMAN, PANZER)
	_check_choice(SHERMAN, PANZER, GERMAN)


func test_both_sides_follow_the_same_rule() -> void:
	var rocket: Unit = _add(PANZERSCHRECK, Vector2i(10, 10), ENEMY)
	_add(RIFLEMAN, Vector2i(12, 10))
	var tank: Unit = _add(SHERMAN, Vector2i(14, 10))
	check_equal(_simulation.combat._find_target(rocket), null, "nog geen eenheden bekend")
	_run(6)
	check_equal(rocket.combat.target, tank, "de Panzerschreck kiest de tank")


func test_the_nearest_of_two_equal_targets_wins() -> void:
	var rifle: Unit = _add(RIFLEMAN, Vector2i(10, 10))
	_add(GERMAN, Vector2i(14, 10), ENEMY)
	var near: Unit = _add(GERMAN, Vector2i(12, 10), ENEMY)
	_run(6)
	check_equal(rifle.combat.target, near, "de dichtstbijzijnde soldaat")


func test_shoots_at_the_wrong_target_when_there_is_nothing_else() -> void:
	var rifle: Unit = _add(RIFLEMAN, Vector2i(10, 10))
	var tank: Unit = _add(PANZER, Vector2i(12, 10), ENEMY)
	_run(6)
	check_equal(rifle.combat.target, tank, "liever een tank dan niets")


func test_an_armed_enemy_goes_before_a_truck() -> void:
	var bazooka: Unit = _add(BAZOOKA, Vector2i(10, 10))
	_add(TRUCK, Vector2i(12, 10), ENEMY)
	var soldier: Unit = _add(GERMAN, Vector2i(14, 10), ENEMY)
	_run(6)
	check_equal(bazooka.combat.target, soldier, "wie terugschiet gaat voor")


func test_switches_when_a_better_target_arrives() -> void:
	var bazooka: Unit = _add(BAZOOKA, Vector2i(10, 10))
	var soldier: Unit = _add(GERMAN, Vector2i(12, 10), ENEMY)
	_run(6)
	check_equal(bazooka.combat.target, soldier, "eerst alleen een soldaat")
	var tank: Unit = _add(PANZER, Vector2i(14, 12), ENEMY)
	_run(6)
	check_equal(bazooka.combat.target, tank, "daarna de tank")


func test_an_order_of_the_player_stays() -> void:
	var bazooka: Unit = _add(BAZOOKA, Vector2i(10, 10))
	var soldier: Unit = _add(GERMAN, Vector2i(12, 10), ENEMY)
	_add(PANZER, Vector2i(14, 10), ENEMY)
	_simulation.execute(AttackCommand.new([bazooka], soldier))
	_run(12)
	check_equal(bazooka.combat.target, soldier, "het aangewezen doel blijft staan")


func _check_choice(type: UnitType, good: UnitType, near: UnitType) -> void:
	_simulation = Simulation.new(MapData.new(Vector2i(50, 50), load(CATALOG_PATH)))
	var shooter: Unit = _add(type, Vector2i(10, 10))
	_add(near, Vector2i(12, 10), ENEMY)
	var wanted: Unit = _add(good, Vector2i(14, 11), ENEMY)
	_run(6)
	check_equal(shooter.combat.target, wanted, "%s kiest %s" % [
		type.display_name, good.display_name,
	])


func _add(type: UnitType, cell: Vector2i, team: Entity.Team = PLAYER) -> Unit:
	var unit: Unit = Unit.new(type, Vector2(cell), Vector2.RIGHT, team)
	check(_simulation.add_unit(unit), "%s past" % type.display_name)
	return unit


func _run(ticks: int) -> void:
	for i: int in range(ticks):
		_simulation.tick()
