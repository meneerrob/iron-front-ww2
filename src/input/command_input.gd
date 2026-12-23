class_name CommandInput
extends Node2D
## Vertaalt de rechtermuisknop naar een bevel voor de selectie: aanvallen op een
## vijand, anders bewegen.

signal command_issued(command: Command)

var _selection: Selection
var _simulation: Simulation


func setup(selection: Selection, simulation: Simulation) -> void:
	_selection = selection
	_simulation = simulation


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_update_cursor((event as InputEventMouseMotion).position)
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_RIGHT:
		return
	if _selection.is_empty():
		return
	var enemy: Unit = _enemy_at(button.position)
	if enemy != null:
		command_issued.emit(AttackCommand.new(_selection.get_units(), enemy))
	else:
		var cell: Vector2i = IsoMath.screen_to_cell_id(_to_world(button.position))
		command_issued.emit(MoveCommand.new(_selection.get_units(), cell))


## Een kruis laat zien dat rechtsklikken aanvalt.
func _update_cursor(view_position: Vector2) -> void:
	var can_attack: bool = not _selection.is_empty() and _enemy_at(view_position) != null
	Input.set_default_cursor_shape(Input.CURSOR_CROSS if can_attack else Input.CURSOR_ARROW)


func _enemy_at(view_position: Vector2) -> Unit:
	var enemies: Array[Unit] = _simulation.get_team_units(Unit.Team.ENEMY)
	return UnitPicker.pick(enemies, _to_world(view_position))


func _to_world(view_position: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * view_position
