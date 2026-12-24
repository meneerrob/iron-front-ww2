class_name CommandInput
extends Node2D
## Vertaalt de rechtermuisknop naar een bevel voor de selectie, afhankelijk van
## wat er onder de muis ligt. Met Q kiest de speler een plek om naar op te rukken:
## units vechten dan onderweg met alles wat ze tegenkomen.

signal command_issued(command: Command)

var is_advancing: bool = false

var _selection: Selection
var _simulation: Simulation


func setup(selection: Selection, simulation: Simulation) -> void:
	_selection = selection
	_simulation = simulation


func start_advance() -> void:
	is_advancing = _selection.get_units().any(
		func(unit: Unit) -> bool: return unit.type.weapon != null
	)
	_show_cursor(is_advancing)


func stop_advance() -> void:
	is_advancing = false
	_show_cursor(false)


## Rukt op naar deze cel, of valt een vijand op die plek direct aan.
func advance_to(cell: Vector2i, enemy: Entity) -> void:
	stop_advance()
	var units: Array[Unit] = _selection.get_units()
	if enemy != null:
		command_issued.emit(AttackCommand.new(units, enemy))
	else:
		command_issued.emit(AttackMoveCommand.new(units, cell))


func _unhandled_input(event: InputEvent) -> void:
	if is_advancing and _handle_advance(event):
		get_viewport().set_input_as_handled()
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_Q:
		start_advance()
		return
	if event is InputEventMouseMotion:
		_update_cursor((event as InputEventMouseMotion).position)
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_RIGHT:
		return
	if not _selection.is_empty():
		command_issued.emit(_create_command(button.position))
	elif _selection.building != null and BuildingPanel.can_rally(_selection.building):
		var category: ProductType.Category = _selection.building.type.produces
		command_issued.emit(
			RallyCommand.new(Entity.Team.PLAYER, category, _cell_at(button.position))
		)


## Geeft true als deze invoer bij het oprukken hoort.
func _handle_advance(event: InputEvent) -> bool:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed:
		if button.button_index == MOUSE_BUTTON_LEFT:
			advance_to(_cell_at(button.position), _attackable_at(button.position))
			return true
		if button.button_index == MOUSE_BUTTON_RIGHT:
			stop_advance()
			return true
	if event.is_action_pressed("ui_cancel"):
		stop_advance()
		return true
	return false


func _create_command(view_position: Vector2) -> Command:
	var units: Array[Unit] = _selection.get_units()
	var enemy: Entity = _attackable_at(view_position) if _is_forced() else _enemy_at(view_position)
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
	var can_attack: bool = not _selection.is_empty() and (
		_attackable_at(view_position) if _is_forced() else _enemy_at(view_position)
	) != null
	_show_cursor(can_attack or is_advancing)


func _show_cursor(is_cross: bool) -> void:
	Input.set_default_cursor_shape(Input.CURSOR_CROSS if is_cross else Input.CURSOR_ARROW)


func _enemy_at(view_position: Vector2) -> Entity:
	var enemies: Array[Unit] = _simulation.get_team_units(Entity.Team.ENEMY)
	var unit: Unit = UnitPicker.pick(enemies, _to_world(view_position))
	if unit != null:
		return unit
	var building: Building = _simulation.map.get_occupant(_cell_at(view_position)) as Building
	return building if building != null and building.team == Entity.Team.ENEMY else null


## Een vijand, of anders een huis dat kapot kan.
func _attackable_at(view_position: Vector2) -> Entity:
	var enemy: Entity = _enemy_at(view_position)
	if enemy != null:
		return enemy
	var house: Obstacle = _simulation.map.get_occupant(_cell_at(view_position)) as Obstacle
	return house if house != null and house.is_destructible() else null


## Met Ctrl of Cmd ingedrukt val je ook huizen aan.
static func _is_forced() -> bool:
	return Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META)


func _cell_at(view_position: Vector2) -> Vector2i:
	return IsoMath.screen_to_cell_id(_to_world(view_position))


func _to_world(view_position: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * view_position
