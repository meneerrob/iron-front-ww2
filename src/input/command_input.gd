class_name CommandInput
extends Node2D
## Vertaalt de rechtermuisknop naar een bevel voor de selectie, afhankelijk van
## wat er onder de muis ligt.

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
	if not _selection.is_empty():
		command_issued.emit(_create_command(button.position))


func _create_command(view_position: Vector2) -> Command:
	var units: Array[Unit] = _selection.get_units()
	var enemy: Entity = _enemy_at(view_position)
	if enemy != null:
		return AttackCommand.new(units, enemy)

	var cell: Vector2i = _cell_at(view_position)
	var occupant: RefCounted = _simulation.map.get_occupant(cell)
	if occupant is SupplyPoint:
		return HarvestCommand.new(units, occupant as SupplyPoint)
	var building: Building = occupant as Building
	var has_truck: bool = units.any(func(unit: Unit) -> bool: return unit.harvest != null)
	if building != null and building.type.accepts_supplies and has_truck:
		return HarvestCommand.new(units, null)
	return MoveCommand.new(units, cell)


## Een kruis laat zien dat rechtsklikken aanvalt.
func _update_cursor(view_position: Vector2) -> void:
	var can_attack: bool = not _selection.is_empty() and _enemy_at(view_position) != null
	Input.set_default_cursor_shape(Input.CURSOR_CROSS if can_attack else Input.CURSOR_ARROW)


func _enemy_at(view_position: Vector2) -> Entity:
	var enemies: Array[Unit] = _simulation.get_team_units(Entity.Team.ENEMY)
	var unit: Unit = UnitPicker.pick(enemies, _to_world(view_position))
	if unit != null:
		return unit
	var building: Building = _simulation.map.get_occupant(_cell_at(view_position)) as Building
	return building if building != null and building.team == Entity.Team.ENEMY else null


func _cell_at(view_position: Vector2) -> Vector2i:
	return IsoMath.screen_to_cell_id(_to_world(view_position))


func _to_world(view_position: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * view_position
