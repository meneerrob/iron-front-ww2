class_name TutorialGuide
extends RefCounted
## Houdt bij wat de speler doet en welke stap van de uitleg nu aan de beurt is.

signal step_changed

var simulation: Simulation
## Hoe ver de camera sinds het begin van deze stap verschoven is, in pixels.
var camera_distance: float = 0.0
var zoom_change: float = 0.0
var selection: Selection
var index: int = 0

var _steps: Array[TutorialStep] = []
var _commands: Dictionary[GDScript, bool] = {}
var _camera: RtsCamera
var _last_position: Vector2
var _last_zoom: float


func _init(
	steps: Array[TutorialStep], sim: Simulation, chosen: Selection, camera: RtsCamera
) -> void:
	_steps = steps
	simulation = sim
	selection = chosen
	_camera = camera
	_last_position = camera.position
	_last_zoom = camera.zoom.x


func get_step() -> TutorialStep:
	return _steps[index] if index < _steps.size() else null


func get_step_count() -> int:
	return _steps.size()


func has_command(command: GDScript) -> bool:
	return _commands.has(command)


func report_command(command: Command) -> void:
	_commands[command.get_script()] = true


func update() -> void:
	camera_distance += _camera.position.distance_to(_last_position)
	zoom_change += absf(_camera.zoom.x - _last_zoom)
	_last_position = _camera.position
	_last_zoom = _camera.zoom.x
	var step: TutorialStep = get_step()
	if step != null and step.is_done(self):
		_go_to(index + 1)


func skip() -> void:
	_go_to(_steps.size())


func _go_to(next: int) -> void:
	index = next
	# Wat eerder gebeurde, telt niet voor de volgende stap.
	_commands.clear()
	camera_distance = 0.0
	zoom_change = 0.0
	step_changed.emit()
