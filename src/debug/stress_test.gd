class_name StressTest
extends Node
## Vult de kaart aan tot 100 units, laat ze heen en weer lopen en meet de FPS.
## Starten en stoppen met de toets P.

const UNIT_COUNT: int = 100
const WEST: Vector2i = Vector2i(10, 47)
const EAST: Vector2i = Vector2i(53, 20)
const WARM_UP_SECONDS: float = 3.0
const MEASURE_SECONDS: float = 20.0
const RETURN_SECONDS: float = 30.0

var is_running: bool = false

var _simulation: Simulation
var _add_unit: Callable
var _label: Label
var _elapsed: float = 0.0
var _since_order: float = 0.0
var _is_reversed: bool = false
var _statistics: FrameStatistics
var _result: String = ""


func setup(simulation: Simulation, add_unit: Callable, label: Label) -> void:
	_simulation = simulation
	_add_unit = add_unit
	_label = label
	_label.hide()


func _unhandled_key_input(event: InputEvent) -> void:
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
	if _simulation.is_everyone_idle() or _since_order > RETURN_SECONDS:
		_send_units()
	_measure(delta)
	_update_label()


func _start() -> void:
	is_running = true
	_elapsed = 0.0
	_result = ""
	_statistics = FrameStatistics.new()
	_spawn(WEST, floori((UNIT_COUNT - _simulation.units.size()) * 0.5))
	_spawn(EAST, UNIT_COUNT - _simulation.units.size())
	_send_units()
	_label.show()


func _stop() -> void:
	is_running = false
	_label.hide()


func _spawn(center: Vector2i, count: int) -> void:
	if count <= 0:
		return
	var types: Array[UnitType] = [
		TestScenario.RIFLEMAN, TestScenario.RIFLEMAN, TestScenario.SHERMAN,
	]
	var cells: Array[Vector2i] = _simulation.find_free_cells(center, count)
	for i: int in range(cells.size()):
		_add_unit.call(Unit.new(types[i % types.size()], cells[i], Vector2.DOWN))


## Twee groepen wisselen van kant, dus ze komen elkaar op de brug tegen.
func _send_units() -> void:
	_since_order = 0.0
	_is_reversed = not _is_reversed
	var half: int = floori(_simulation.units.size() * 0.5)
	var first: Array[Unit] = _simulation.units.slice(0, half)
	var second: Array[Unit] = _simulation.units.slice(half)
	_simulation.execute(MoveCommand.new(first, EAST if _is_reversed else WEST))
	_simulation.execute(MoveCommand.new(second, WEST if _is_reversed else EAST))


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
