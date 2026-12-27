class_name RtsCamera
extends Camera2D
## Camera met WASD, pijltjestoetsen, schermrand, scrollwiel en trackpad.

const MOVE_SHARPNESS: float = 14.0
const ZOOM_SHARPNESS: float = 16.0
## Trillen bij een ontploffing in de buurt.
const SHAKE_PIXELS: float = 11.0
const SHAKE_FADE: float = 3.2
const SHAKE_REACH: float = 1500.0

## Snelheid in beeldpixels per seconde, dus gelijk op elk zoomniveau.
@export var move_speed: float = 1400.0
@export var edge_margin: float = 16.0
@export var min_zoom: float = 0.35
@export var max_zoom: float = 2.0
@export var start_zoom: float = 0.8
@export var wheel_zoom_step: float = 1.15
@export var trackpad_pan_speed: float = 1.5

var _map_size: Vector2i = Vector2i.ONE
var _velocity: Vector2 = Vector2.ZERO
var _target_zoom: float = 1.0
var _zoom_offset: Vector2 = Vector2.ZERO
var _mouse_inside: bool = false
var _has_focus: bool = true
var _shake: float = 0.0


## Moet worden aangeroepen voordat de camera bruikbaar is.
func setup(map_size: Vector2i, start_cell: Vector2) -> void:
	_map_size = map_size
	_target_zoom = start_zoom
	zoom = Vector2.ONE * start_zoom
	position = IsoMath.ground_to_screen(start_cell)


## Zet plek en zoom uit een opgeslagen spel terug.
func restore(at: Vector2, saved_zoom: float) -> void:
	position = at
	_target_zoom = clampf(saved_zoom, min_zoom, max_zoom)
	zoom = Vector2.ONE * _target_zoom


## Springt meteen naar een plek op de kaart.
func center_on(cell: Vector2) -> void:
	position = CameraMath.clamp_to_map(IsoMath.ground_to_screen(cell), _map_size)
	_velocity = Vector2.ZERO


## Of deze cel nu in beeld is.
func can_see(cell: Vector2) -> bool:
	var view: Vector2 = get_viewport_rect().size / zoom
	return Rect2(position - view * 0.5, view).has_point(IsoMath.ground_to_screen(cell))


## Trilt harder naarmate de klap dichterbij is. At is een plek in de wereld.
func shake(at: Vector2, strength: float) -> void:
	var near: float = 1.0 - at.distance_to(position) / SHAKE_REACH
	_shake = clampf(maxf(_shake, strength * near), 0.0, 1.0)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_MOUSE_ENTER:
			_mouse_inside = true
		NOTIFICATION_WM_MOUSE_EXIT:
			_mouse_inside = false
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_has_focus = true
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_has_focus = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		# Bij het starten kan de muis al in het venster staan, zonder "enter".
		_mouse_inside = true
	elif event is InputEventMouseButton:
		_handle_wheel(event as InputEventMouseButton)
	elif event is InputEventMagnifyGesture:
		var magnify: InputEventMagnifyGesture = event as InputEventMagnifyGesture
		_zoom_by(magnify.factor, magnify.position)
	elif event is InputEventPanGesture:
		var pan: InputEventPanGesture = event as InputEventPanGesture
		position += pan.delta * trackpad_pan_speed / zoom.x


func _process(delta: float) -> void:
	_update_zoom(delta)
	_update_movement(delta)
	position = CameraMath.clamp_to_map(position, _map_size)
	_shake = maxf(0.0, _shake - SHAKE_FADE * _shake * delta - 0.05 * delta)
	var push: Vector2 = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
	offset = push * SHAKE_PIXELS * _shake / zoom.x
	# Direct toepassen, zodat de cel onder de muis geen frame achterloopt.
	force_update_scroll()


func _handle_wheel(event: InputEventMouseButton) -> void:
	if not event.pressed:
		return
	# Een vloeiend scrollwiel meldt delen van een stap.
	var steps: float = event.factor if event.factor > 0.0 else 1.0
	if event.button_index == MOUSE_BUTTON_WHEEL_UP:
		_zoom_by(pow(wheel_zoom_step, steps), event.position)
	elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_zoom_by(pow(wheel_zoom_step, -steps), event.position)


func _zoom_by(factor: float, mouse: Vector2) -> void:
	_target_zoom = clampf(_target_zoom * factor, min_zoom, max_zoom)
	_zoom_offset = mouse - get_viewport_rect().size * 0.5


func _update_zoom(delta: float) -> void:
	var old_zoom: float = zoom.x
	if is_equal_approx(old_zoom, _target_zoom):
		return
	var weight: float = CameraMath.smoothing_weight(ZOOM_SHARPNESS, delta)
	var new_zoom: float = lerpf(old_zoom, _target_zoom, weight)
	if absf(new_zoom - _target_zoom) < 0.001:
		new_zoom = _target_zoom
	position = CameraMath.zoom_around(position, _zoom_offset, old_zoom, new_zoom)
	zoom = Vector2.ONE * new_zoom


func _update_movement(delta: float) -> void:
	var target: Vector2 = _move_direction() * move_speed
	_velocity = _velocity.lerp(target, CameraMath.smoothing_weight(MOVE_SHARPNESS, delta))
	if target == Vector2.ZERO and _velocity.length() < 1.0:
		_velocity = Vector2.ZERO
	position += _velocity * delta / zoom.x


func _move_direction() -> Vector2:
	if not _has_focus:
		return Vector2.ZERO
	var direction: Vector2 = Input.get_vector(
		"camera_left", "camera_right", "camera_up", "camera_down"
	)
	if direction == Vector2.ZERO and _mouse_inside:
		var mouse: Vector2 = get_viewport().get_mouse_position()
		var view_size: Vector2 = get_viewport_rect().size
		direction = CameraMath.edge_direction(mouse, view_size, edge_margin)
	return direction.limit_length(1.0)
