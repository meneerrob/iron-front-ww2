class_name BuildingPlacer
extends Node2D
## Laat het gebouw dat klaar is aan de muis hangen tot de speler een plek kiest.

signal placement_chosen(cell: Vector2i)

const VALID_COLOR: Color = Color(0.4, 1.0, 0.4, 0.4)
const INVALID_COLOR: Color = Color(1.0, 0.3, 0.25, 0.45)
const RANGE_COLOR: Color = Color(1.0, 0.95, 0.6, 0.55)
const GHOST_COLOR: Color = Color(1.0, 1.0, 1.0, 0.6)

var _simulation: Simulation
var _type: BuildingType
var _cell: Vector2i = Vector2i.ZERO
var _was_waiting: bool = false


func setup(simulation: Simulation) -> void:
	_simulation = simulation
	z_index = 2


func start(type: BuildingType) -> void:
	_type = type
	_update_cell(get_viewport().get_mouse_position())


func stop() -> void:
	_type = null
	queue_redraw()


func is_active() -> bool:
	return _type != null


# Staat in de scene na de andere invoer en krijgt gebeurtenissen dus eerder.
func _unhandled_input(event: InputEvent) -> void:
	if _type == null:
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	var key: InputEventKey = event as InputEventKey
	if event is InputEventMouseMotion:
		_update_cell((event as InputEventMouseMotion).position)
	elif button != null and button.button_index == MOUSE_BUTTON_LEFT:
		_update_cell(button.position)
		if button.pressed and _simulation.can_place(Entity.Team.PLAYER, _type, _cell):
			placement_chosen.emit(_cell)
			stop()
		get_viewport().set_input_as_handled()
	elif button != null and button.button_index == MOUSE_BUTTON_RIGHT:
		if button.pressed:
			stop()
		get_viewport().set_input_as_handled()
	elif key != null and key.pressed and key.physical_keycode == KEY_ESCAPE:
		stop()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	# De camera of units kunnen intussen bewogen zijn, en een bouwplek kan vrijkomen.
	var is_waiting: bool = _simulation.construction.get_site(Entity.Team.PLAYER) != null
	if _type != null or is_waiting or _was_waiting:
		queue_redraw()
	_was_waiting = is_waiting


func _draw() -> void:
	var site: ConstructionSite = _simulation.construction.get_site(Entity.Team.PLAYER)
	if site != null:
		_draw_ghost(site.type, site.cell)
	if _type == null:
		return
	var area: Rect2i = Rect2i(_cell, _type.get_size())
	var is_near: bool = (
		_simulation.is_near_base(Entity.Team.PLAYER, _type, _cell)
		and _simulation.map.is_level(area)
	)
	for cell: Vector2i in MapData.cells_in(area):
		var is_valid: bool = is_near and _simulation.is_cell_buildable(cell)
		var outline: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in IsoMath.cell_outline():
			outline.append(IsoMath.ground_to_screen(Vector2(cell) + IsoMath.screen_to_cell(point) * 0.96))
		draw_colored_polygon(outline, VALID_COLOR if is_valid else INVALID_COLOR)
	_draw_ghost(_type, _cell)
	if _type.weapon != null:
		_draw_range(_type.weapon.attack_range)


func _draw_ghost(type: BuildingType, cell: Vector2i) -> void:
	var at: Vector2 = StripSprites.get_corner(cell, type.footprint) - type.anchor
	var ghost: Rect2 = Rect2(at, type.texture.get_size() * Art.SCALE)
	draw_texture_rect(type.texture, ghost, false, GHOST_COLOR)


## Bereik van het geschut rond de gekozen plek.
func _draw_range(radius: float) -> void:
	var center: Vector2 = Vector2(_cell) + Vector2(_type.footprint - Vector2i.ONE) * 0.5
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(65):
		points.append(IsoMath.ground_to_screen(center + Vector2.from_angle(TAU * i / 64) * radius))
	draw_polyline(points, RANGE_COLOR, 2.0, true)


## Het midden van het gebouw hangt onder de muis.
func _update_cell(view_position: Vector2) -> void:
	var world: Vector2 = get_canvas_transform().affine_inverse() * view_position
	var offset: Vector2 = Vector2(_type.footprint - Vector2i.ONE) * 0.5
	_cell = Vector2i((IsoMath.screen_to_ground(world) - offset).round())
	queue_redraw()
