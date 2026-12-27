class_name SelectionInput
extends Node2D
## Vertaalt muis en cijfertoetsen naar de selectie en tekent het sleepkader.

## De speler drukte twee keer op een cijfer en wil naar die groep toe.
signal group_focused(at: Vector2)

## Zo snel na elkaar telt een cijfer als twee keer drukken.
const DOUBLE_PRESS_SECONDS: float = 0.4
## Afstand in beeldpixels voordat een klik een sleepkader wordt.
const DRAG_THRESHOLD: float = 8.0
const BOX_COLOR: Color = Color(0.55, 1.0, 0.45)

var _selection: Selection
var _simulation: Simulation
var _is_pressed: bool = false
var _is_dragging: bool = false
var _press_view: Vector2 = Vector2.ZERO
var _press_world: Vector2 = Vector2.ZERO
var _mouse_view: Vector2 = Vector2.ZERO
var _last_number: int = 0
var _last_press: float = -INF


func setup(selection: Selection, simulation: Simulation) -> void:
	_selection = selection
	_simulation = simulation


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			_mouse_view = button.position
			if button.pressed:
				_press(button)
			else:
				_release(button.shift_pressed)
	elif event is InputEventMouseMotion:
		_mouse_view = (event as InputEventMouseMotion).position
		if _is_pressed and _mouse_view.distance_to(_press_view) > DRAG_THRESHOLD:
			_is_dragging = true
	elif event is InputEventKey:
		_handle_key(event as InputEventKey)


# Ook zonder muisbeweging, want de camera kan tijdens het slepen bewegen.
func _process(_delta: float) -> void:
	if _is_dragging:
		queue_redraw()


func _draw() -> void:
	if not _is_dragging:
		return
	var rect: Rect2 = _drag_rect()
	draw_rect(rect, Color(BOX_COLOR, 0.15))
	draw_rect(rect, BOX_COLOR, false, 2.0 / get_canvas_transform().get_scale().x)


func _press(button: InputEventMouseButton) -> void:
	var world: Vector2 = _to_world(button.position)
	if button.double_click and _select_same_type(world, button.shift_pressed):
		return
	_is_pressed = true
	_is_dragging = false
	_press_view = button.position
	_press_world = world


func _release(is_adding: bool) -> void:
	if not _is_pressed:
		return
	_is_pressed = false
	if _is_dragging:
		_is_dragging = false
		queue_redraw()
		_apply(UnitPicker.pick_in_rect(_units_outside(), _drag_rect()), is_adding)
	else:
		_click(_to_world(_mouse_view), is_adding)


func _click(world: Vector2, is_adding: bool) -> void:
	var unit: Unit = UnitPicker.pick(_units_outside(), world)
	if unit == null:
		var inside: Array[Unit] = _own_garrison_at(world)
		if not inside.is_empty():
			_apply(inside, is_adding)
			return
	var building: Building = _own_building_at(world) if unit == null and not is_adding else null
	if building != null:
		_selection.choose_building(building)
	elif unit == null:
		_apply([], is_adding)
	elif is_adding:
		_selection.toggle(unit)
	else:
		_selection.replace([unit])


func _select_same_type(world: Vector2, is_adding: bool) -> bool:
	var unit: Unit = UnitPicker.pick(_units_outside(), world)
	if unit == null:
		return false
	var to_world: Transform2D = get_canvas_transform().affine_inverse()
	var visible_area: Rect2 = to_world * get_viewport_rect()
	_apply(UnitPicker.pick_same_type(_units_outside(), unit.type, visible_area), is_adding)
	return true


func _apply(units: Array[Unit], is_adding: bool) -> void:
	if is_adding:
		_selection.add(units)
	else:
		_selection.replace(units)


func _handle_key(key: InputEventKey) -> void:
	if not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_E:
		_selection.replace(find_troops(_units_outside()))
		return
	var number: int = key.physical_keycode - KEY_0
	if number < 1 or number > 9:
		return
	# Cmd werkt ook, omdat macOS Ctrl+cijfer soms zelf gebruikt.
	if key.ctrl_pressed or key.meta_pressed:
		_selection.store_group(number)
	else:
		_recall(number)


func _recall(number: int) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	var is_double: bool = number == _last_number and now - _last_press < DOUBLE_PRESS_SECONDS
	_last_number = number
	_last_press = now
	if is_double and not _selection.is_empty():
		group_focused.emit(_selection.get_center())
	elif not is_double:
		_selection.recall_group(number, _own_units())


## Iedereen behalve de vrachtwagens, want die zijn aan het werk.
static func find_troops(units: Array[Unit]) -> Array[Unit]:
	return units.filter(func(unit: Unit) -> bool: return unit.harvest == null)


## Wie er in het huis onder de muis zit.
func _own_garrison_at(world: Vector2) -> Array[Unit]:
	var house: Obstacle = HousePicker.pick(_simulation.map, world)
	if house == null or house.team != Entity.Team.PLAYER:
		return []
	return house.occupants.duplicate()


func _own_building_at(world: Vector2) -> Building:
	# Muren en daken steken omhoog, dus kijk ook lager in beeld.
	for height: int in range(0, 97, 16):
		var cell: Vector2i = IsoMath.screen_to_ground_id(world + Vector2(0.0, height))
		var building: Building = _simulation.map.get_occupant(cell) as Building
		if building == null or building.type.anchor.y * 0.6 < height:
			continue
		if building.team == Entity.Team.PLAYER:
			return building
	return null


func _own_units() -> Array[Unit]:
	return _simulation.get_team_units(Entity.Team.PLAYER)


## Wie een huis bezet, wordt alleen gekozen met een klik op dat huis of met zijn groep. Anders
## loopt iedereen zijn huis uit bij een bevel voor de troepen ernaast.
func _units_outside() -> Array[Unit]:
	return _own_units().filter(func(unit: Unit) -> bool: return unit.shelter == null)


func _drag_rect() -> Rect2:
	return Rect2(_press_world, _to_world(_mouse_view) - _press_world).abs()


func _to_world(view_position: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * view_position
