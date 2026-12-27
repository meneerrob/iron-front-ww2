class_name StressTest
extends Node
## Laat twee legers van 50 units vechten en meet de FPS. Verliezen worden
## aangevuld, zodat er steeds ongeveer 100 units zijn.
## Starten en stoppen met de toets P, alleen op de testkaart. In een echt gevecht is P pauze.

const UNITS_PER_TEAM: int = 50
const WEST: Vector2i = Vector2i(10, 47)
const EAST: Vector2i = Vector2i(53, 20)
const WARM_UP_SECONDS: float = 3.0
const MEASURE_SECONDS: float = 20.0
const ORDER_SECONDS: float = 1.0

var is_enabled: bool = false
var is_running: bool = false

var _simulation: Simulation
var _label: Label
var _elapsed: float = 0.0
var _since_order: float = 0.0
var _statistics: FrameStatistics
var _result: String = ""


func setup(simulation: Simulation, label: Label, on_test_map: bool) -> void:
	is_enabled = on_test_map
	_simulation = simulation
	_label = label
	_label.hide()


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_enabled:
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_P:
		if is_running:
			_stop()
		else:
			_start()


func _process(delta: float) -> void:
	if not is_running:
		return
	_elapsed += delta
	_since_order += delta
	if _since_order > ORDER_SECONDS:
		_since_order = 0.0
		_keep_fighting()
	_measure(delta)
	_update_label()


func _start() -> void:
	is_running = true
	_elapsed = 0.0
	_result = ""
	_statistics = FrameStatistics.new()
	_keep_fighting()
	_label.show()


func _stop() -> void:
	is_running = false
	_label.hide()


func _keep_fighting() -> void:
	var ours: Array[UnitType] = [
		TestScenario.RIFLEMAN, TestScenario.BAZOOKA, TestScenario.SHERMAN, TestScenario.STUART,
	]
	var theirs: Array[UnitType] = [
		TestScenario.GERMAN, TestScenario.GERMAN, TestScenario.PANZER,
	]
	_reinforce(Entity.Team.PLAYER, WEST, ours)
	_reinforce(Entity.Team.ENEMY, EAST, theirs)
	_attack(Entity.Team.PLAYER, Entity.Team.ENEMY)
	_attack(Entity.Team.ENEMY, Entity.Team.PLAYER)


func _reinforce(team: Entity.Team, home: Vector2i, types: Array[UnitType]) -> void:
	var missing: int = UNITS_PER_TEAM - _simulation.get_team_units(team).size()
	if missing <= 0:
		return
	var cells: Array[Vector2i] = _simulation.find_free_cells(home, missing)
	for i: int in range(cells.size()):
		_simulation.add_unit(Unit.new(types[i % types.size()], cells[i], Vector2.DOWN, team))


## Wie niets te doen heeft, valt een willekeurige vijand aan.
func _attack(team: Entity.Team, enemy_team: Entity.Team) -> void:
	var enemies: Array[Unit] = _simulation.get_team_units(enemy_team)
	for unit: Unit in _simulation.get_team_units(team):
		if unit.combat.target == null:
			_simulation.execute(AttackCommand.new([unit], enemies.pick_random()))


func _measure(delta: float) -> void:
	if _elapsed < WARM_UP_SECONDS or not _result.is_empty():
		return
	if _elapsed < WARM_UP_SECONDS + MEASURE_SECONDS:
		_statistics.add(delta)
		return
	_result = "gemiddeld %.0f FPS, traagste 1%% %.0f FPS" % [
		_statistics.get_average_fps(), _statistics.get_low_fps()
	]
	print("PRESTATIETEST %d units: %s" % [_simulation.units.size(), _result])


func _update_label() -> void:
	var status: String = "Resultaat: " + _result
	if _result.is_empty():
		var left: float = WARM_UP_SECONDS + MEASURE_SECONDS - _elapsed
		status = "Meten, nog %d seconden" % ceili(left)
	_label.text = "Prestatietest (P stopt)\n%d units, %d FPS\n%s" % [
		_simulation.units.size(), Engine.get_frames_per_second(), status
	]
