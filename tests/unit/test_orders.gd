extends "res://tests/test_case.gd"
## Stoppen, positie houden en bevelen achter elkaar.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const HALFTRACK: UnitType = preload("res://data/units/m3_halftrack.tres")
const MEDIC: UnitType = preload("res://data/units/medic.tres")
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY

var _simulation: Simulation = Simulation.new(MapData.new(Vector2i(50, 50), load(CATALOG_PATH)))


func test_stop_drops_everything() -> void:
	var unit: Unit = _add(TestScenario.RIFLEMAN, Vector2i(5, 5))
	_simulation.execute(AttackMoveCommand.new([unit], Vector2i(30, 5)))
	_queue(MoveCommand.new([unit], Vector2i(5, 30)))
	_run(40)
	_simulation.execute(StopCommand.new([unit]))
	_run(20)
	var cell: Vector2i = unit.get_cell()
	_run(100)
	check_equal(unit.get_cell(), cell, "blijft staan")
	check(not unit.combat.is_assaulting() and unit.orders.is_empty(), "geen bevelen meer")
	check(not unit.is_holding, "alleen gestopt")


func test_a_holding_unit_does_not_chase() -> void:
	for is_holding: bool in [false, true]:
		var cell: Vector2i = Vector2i(5, 30 if is_holding else 10)
		var unit: Unit = _add(TestScenario.SHERMAN, cell)
		_simulation.execute(StopCommand.new([unit], is_holding))
		var gun: Unit = _add(TestScenario.PANZER, cell + Vector2i(12, 0), ENEMY)
		_simulation.combat._entities = [unit, gun] as Array[Entity]
		_simulation.combat._retaliate(unit, gun)
		check_equal(unit.combat.target != null, not is_holding, "holding: %s" % is_holding)


func test_a_holding_unit_shoots_and_then_obeys_a_new_order() -> void:
	var unit: Unit = _add(TestScenario.SHERMAN, Vector2i(5, 5))
	_simulation.execute(StopCommand.new([unit], true))
	var enemy: Unit = _add(TestScenario.GERMAN, Vector2i(9, 5), ENEMY)
	_run(200)
	check(enemy.combat.is_dead(), "schiet op wie dichtbij komt")
	check_equal(unit.get_cell(), Vector2i(5, 5), "op zijn plek")
	_simulation.execute(MoveCommand.new([unit], Vector2i(8, 8)))
	check(not unit.is_holding, "een nieuw bevel gaat voor")


func test_a_holding_medic_stays_put() -> void:
	var medic: Unit = _add(MEDIC, Vector2i(5, 5))
	var patient: Unit = _add(TestScenario.RIFLEMAN, Vector2i(10, 5))
	patient.combat.health = 20.0
	_simulation.execute(StopCommand.new([medic], true))
	_run(60)
	check_equal(medic.get_cell(), Vector2i(5, 5), "loopt niet naar de gewonde")
	_simulation.execute(StopCommand.new([medic]))
	_run(100)
	check(medic.get_cell() != Vector2i(5, 5), "na stop weer wel")


func test_orders_are_carried_out_one_after_another() -> void:
	var units: Array[Unit] = [
		_add(TestScenario.RIFLEMAN, Vector2i(5, 5)), _add(TestScenario.RIFLEMAN, Vector2i(5, 6)),
	]
	_simulation.execute(MoveCommand.new(units, Vector2i(15, 5)))
	_queue(MoveCommand.new(units, Vector2i(15, 15)))
	_queue(AttackMoveCommand.new(units, Vector2i(5, 15)))
	check_equal(units[0].orders.size(), 2, "twee bevelen in de wacht")
	var has_passed: bool = false
	for i: int in range(900):
		_run(1)
		has_passed = has_passed or units[0].position.distance_to(Vector2(15, 15)) < 2.0
	check(has_passed, "via het tussenpunt")
	for unit: Unit in units:
		check(unit.position.distance_to(Vector2(5, 15)) < 2.5, "aan het eind: %s" % unit.position)
		check(unit.orders.is_empty(), "alles gedaan")


func test_a_queued_attack_waits_and_skips_a_dead_target() -> void:
	var unit: Unit = _add(TestScenario.SHERMAN, Vector2i(5, 5))
	var first: Unit = _add(TestScenario.GERMAN, Vector2i(25, 5), ENEMY)
	var second: Unit = _add(TestScenario.GERMAN, Vector2i(25, 25), ENEMY)
	var third: Unit = _add(TestScenario.GERMAN, Vector2i(5, 40), ENEMY)
	for enemy: Unit in [first, second, third]:
		_queue(AttackCommand.new([unit], enemy))
	second.combat.health = 0.0
	_run(2400)
	check(first.combat.is_dead() and third.combat.is_dead(), "beide doelen uitgeschakeld")
	check(unit.orders.is_empty(), "klaar")


func test_a_new_order_replaces_the_queue() -> void:
	var unit: Unit = _add(TestScenario.RIFLEMAN, Vector2i(5, 5))
	_queue(MoveCommand.new([unit], Vector2i(15, 5)))
	_queue(MoveCommand.new([unit], Vector2i(15, 15)))
	_simulation.execute(MoveCommand.new([unit], Vector2i(5, 9)))
	_run(400)
	check_equal(unit.get_cell(), Vector2i(5, 9), "alleen het laatste bevel")


func test_a_halftrack_drives_and_then_unloads() -> void:
	var transport: Unit = _add(HALFTRACK, Vector2i(5, 5))
	var soldier: Unit = _add(TestScenario.RIFLEMAN, Vector2i(6, 5))
	soldier.is_holding = true
	_simulation.transport.take_aboard(soldier, transport)
	check(not soldier.is_holding, "aan boord gelden oude bevelen niet meer")
	_simulation.execute(MoveCommand.new([transport], Vector2i(25, 5)))
	_queue(UnloadCommand.new([transport]))
	_run(600)
	check(transport.passengers.is_empty(), "uitgestapt")
	check(soldier.position.distance_to(Vector2(25, 5)) < 4.0, "op de juiste plek")


## Ook midden in een rij bevelen gaat een geladen spel precies zo verder.
func test_waiting_orders_are_saved() -> void:
	var scenario: SkirmishScenario = SkirmishScenario.new()
	_simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var units: Array[Unit] = _simulation.get_team_units(PLAYER)
	_simulation.execute(StopCommand.new([units[0]], true))
	var group: Array[Unit] = units.slice(1)
	_simulation.execute(MoveCommand.new(group, Vector2i(30, 25)))
	_queue(AttackMoveCommand.new(group, Vector2i(40, 30)))
	_queue(AttackCommand.new(group, _simulation.teams[ENEMY].buildings[-1]))
	_run(60)
	var state: Dictionary = SaveGames.decode(
		SaveGames.encode(SimulationWriter.new(_simulation).write())
	)
	var copy: Simulation = SimulationReader.new(state).create_simulation(
		scenario, load(CATALOG_PATH)
	)
	check(copy.get_team_units(PLAYER)[0].is_holding, "houdt nog steeds positie")
	check_equal(copy.get_team_units(PLAYER)[1].orders.size(), 2, "bevelen in de wacht")
	check_equal(SimulationWriter.new(copy).write(), state, "zelfde stand na laden")
	_run(1200)
	for i: int in range(1200):
		copy.tick()
	check_equal(
		SimulationWriter.new(copy).write(), SimulationWriter.new(_simulation).write(),
		"zelfde stand een minuut later"
	)


func _queue(command: Command) -> void:
	command.is_queued = true
	_simulation.execute(command)


func _add(type: UnitType, cell: Vector2i, team: Entity.Team = PLAYER) -> Unit:
	var unit: Unit = Unit.new(type, cell, Vector2.RIGHT, team)
	check(_simulation.add_unit(unit), "geen plaats op %s" % cell)
	return unit


func _run(ticks: int) -> void:
	for i: int in range(ticks):
		_simulation.tick()
