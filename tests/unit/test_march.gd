extends "res://tests/test_case.gd"
## Een groep die samen oprukt, blijft bij elkaar.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const STUART: UnitType = preload("res://data/units/m5_stuart.tres")
const MEDIC: UnitType = preload("res://data/units/medic.tres")
const RIFLEMAN: UnitType = TestScenario.RIFLEMAN
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY

var _simulation: Simulation = Simulation.new(MapData.new(Vector2i(90, 50), load(CATALOG_PATH)))


func test_tanks_wait_for_the_infantry() -> void:
	var tank: Unit = _add(STUART, Vector2i(14, 10))
	var soldier: Unit = _add(RIFLEMAN, Vector2i(5, 10))
	_advance_to([tank, soldier], Vector2i(70, 10))
	_run(20 * 12)
	var gap: float = tank.position.x - soldier.position.x
	check(gap < 6.0, "het gat van 9 cellen wordt kleiner: %.1f" % gap)
	_run(20 * 40)
	check(tank.movement.is_idle() and tank.position.x > 65.0, "de tank komt aan")
	check(soldier.movement.is_idle() and soldier.position.x > 65.0, "de soldaat ook")


func test_a_fast_unit_catches_up_at_full_speed() -> void:
	var soldiers: Array[Unit] = []
	for i: int in range(4):
		soldiers.append(_add(RIFLEMAN, Vector2i(15, 8 + i)))
	var tank: Unit = _add(STUART, Vector2i(5, 10))
	var group: Array[Unit] = soldiers.duplicate()
	group.append(tank)
	_advance_to(group, Vector2i(60, 10))
	_run(10)
	check_equal(MovementSystem.get_speed(tank), STUART.speed, "wie achterligt, haalt in")


func test_nobody_waits_for_who_is_far_away() -> void:
	var tank: Unit = _add(STUART, Vector2i(40, 10))
	var soldier: Unit = _add(RIFLEMAN, Vector2i(5, 10))
	_advance_to([tank, soldier], Vector2i(80, 10))
	_run(10)
	check_equal(MovementSystem.get_speed(tank), RIFLEMAN.speed, "gewoon het tempo van de groep")


func test_a_closed_column_keeps_moving() -> void:
	var column: Array[Unit] = []
	for i: int in range(14):
		column.append(_add(RIFLEMAN, Vector2i(5 + i, 10)))
	_advance_to(column, Vector2i(70, 10))
	_run(10)
	for unit: Unit in column:
		check_equal(MovementSystem.get_speed(unit), RIFLEMAN.speed, "een lange rij remt niet af")


func test_the_front_waits_while_the_rear_fights() -> void:
	var tank: Unit = _add(STUART, Vector2i(20, 10))
	var soldier: Unit = _add(RIFLEMAN, Vector2i(18, 10))
	_advance_to([tank, soldier], Vector2i(70, 10))
	_run(20)
	var enemy: Unit = _add(TestScenario.GERMAN, Vector2i(18, 15), ENEMY)
	enemy.combat.health = 10000.0
	soldier.combat.health = 10000.0
	_simulation.execute(StopCommand.new([enemy], true))
	# De tank ziet de vijand niet: hij rijdt door, maar steeds langzamer.
	tank.combat.target = null
	soldier.combat.target = enemy
	soldier.combat.is_pursuing = true
	soldier.combat.is_retaliating = true
	tank.movement.march_left = 40
	soldier.movement.march_left = 48
	_simulation.marches._close_gaps([tank, soldier])
	check(MovementSystem.get_speed(tank) < RIFLEMAN.speed * 0.5, "de tank houdt in")


func test_the_group_stays_together_past_a_waypoint() -> void:
	var tank: Unit = _add(STUART, Vector2i(14, 10))
	var soldier: Unit = _add(RIFLEMAN, Vector2i(6, 10))
	_advance_to([tank, soldier], Vector2i(18, 10))
	_advance_to([tank, soldier], Vector2i(18, 40), true)
	check_equal(tank.orders[0].march_id, tank.movement.march_id, "één mars")
	_run(20 * 6)
	check(tank.orders.is_empty(), "de tank is voorbij het tussenpunt")
	check_equal(tank.movement.march_id, soldier.movement.march_id, "nog steeds één mars")
	_run(20 * 8)
	check(tank.position.distance_to(soldier.position) < 8.0, "dicht bij elkaar")


func test_a_plain_move_lets_everyone_run() -> void:
	var tank: Unit = _add(STUART, Vector2i(10, 10))
	var soldier: Unit = _add(RIFLEMAN, Vector2i(10, 12))
	_advance_to([tank, soldier], Vector2i(70, 10))
	_run(10)
	_simulation.execute(MoveCommand.new([tank, soldier], Vector2i(60, 10)))
	check_equal(MovementSystem.get_speed(tank), STUART.speed, "eigen snelheid")
	check_equal(tank.movement.march_id, 0, "geen groep meer")


func test_medics_walk_along() -> void:
	var tank: Unit = _add(STUART, Vector2i(10, 10))
	var medic: Unit = _add(MEDIC, Vector2i(10, 12))
	_advance_to([tank, medic], Vector2i(70, 10))
	_run(20 * 10)
	check(absf(tank.position.x - medic.position.x) < 4.0, "de hospik blijft erbij")


func test_a_march_is_saved() -> void:
	var tank: Unit = _add(STUART, Vector2i(14, 10))
	var soldier: Unit = _add(RIFLEMAN, Vector2i(6, 10))
	_advance_to([tank, soldier], Vector2i(30, 10))
	_advance_to([tank, soldier], Vector2i(30, 30), true)
	_run(60)
	var data: Dictionary = SimulationWriter.new(_simulation).write()
	var entry: Dictionary = data["entities"][0]
	check_equal(entry["movement"]["march_id"], tank.movement.march_id, "nummer van de groep")
	check_equal(entry["movement"]["march_left"], tank.movement.march_left, "afstand")
	check_equal(entry["orders"][0]["march_id"], tank.movement.march_id, "ook in de wachtrij")
	check_equal(entry["orders"][0]["pace"], RIFLEMAN.speed, "met het tempo")


func _advance_to(units: Array[Unit], cell: Vector2i, is_queued: bool = false) -> void:
	var command: AttackMoveCommand = AttackMoveCommand.new(units, cell)
	command.keeps_together = true
	command.is_queued = is_queued
	_simulation.execute(command)


func _add(type: UnitType, cell: Vector2i, team: Entity.Team = PLAYER) -> Unit:
	var unit: Unit = Unit.new(type, Vector2(cell), Vector2.RIGHT, team)
	check(_simulation.add_unit(unit), "%s past" % type.display_name)
	return unit


func _run(ticks: int) -> void:
	for i: int in range(ticks):
		_simulation.tick()
