class_name CommandInput
extends Node2D
## Vertaalt de rechtermuisknop naar een bevel voor de selectie.

signal command_issued(command: MoveCommand)

var _selection: Selection


func setup(selection: Selection) -> void:
	_selection = selection


func _unhandled_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_RIGHT:
		return
	if _selection.is_empty():
		return
	var world: Vector2 = get_canvas_transform().affine_inverse() * button.position
	var cell: Vector2i = IsoMath.screen_to_cell_id(world)
	command_issued.emit(MoveCommand.new(_selection.get_units(), cell))
