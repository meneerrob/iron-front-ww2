class_name Minimap
extends Control
## Overzicht van de hele kaart. Klikken of slepen verplaatst de camera,
## rechtsklikken stuurt de selectie erheen.

## Met Shift komt het bevel achter de vorige aan.
signal order_requested(cell: Vector2i, is_queued: bool)
## Hetzelfde bevel terwijl de speler oprukt.
signal advance_requested(cell: Vector2i, is_queued: bool)

const SIZE: Vector2 = Vector2(326, 190)
const MARGIN: float = 12.0
const PING_SECONDS: float = 4.0
const TERRAIN_COLORS: Dictionary[TerrainCatalog.Id, Color] = {
	TerrainCatalog.Id.GRASS: Color(0.3, 0.37, 0.18),
	TerrainCatalog.Id.DIRT: Color(0.45, 0.36, 0.24),
	TerrainCatalog.Id.ROAD: Color(0.58, 0.5, 0.38),
	TerrainCatalog.Id.WATER: Color(0.16, 0.32, 0.4),
	TerrainCatalog.Id.CLIFF: Color(0.5, 0.48, 0.43),
	TerrainCatalog.Id.BRIDGE: Color(0.52, 0.38, 0.24),
	TerrainCatalog.Id.WHEAT: Color(0.66, 0.54, 0.27),
	TerrainCatalog.Id.PLOUGHED: Color(0.36, 0.26, 0.17),
	TerrainCatalog.Id.SAND: Color(0.76, 0.68, 0.5),
	TerrainCatalog.Id.RAIL: Color(0.2, 0.18, 0.18),
	TerrainCatalog.Id.SHALLOW: Color(0.3, 0.38, 0.32),
	TerrainCatalog.Id.MUD: Color(0.3, 0.24, 0.17),
	TerrainCatalog.Id.HEATH: Color(0.42, 0.32, 0.34),
	TerrainCatalog.Id.TRENCH: Color(0.24, 0.18, 0.12),
}
## Sneeuw blijft niet liggen op water.
const ICE_FREE: Array[TerrainCatalog.Id] = [TerrainCatalog.Id.WATER, TerrainCatalog.Id.BRIDGE]
const SNOW_COLOR: Color = Color(0.8, 0.84, 0.9)
const AUTUMN_COLOR: Color = Color(0.5, 0.4, 0.22)
const OBSTACLE_COLOR: Color = Color(0.17, 0.25, 0.12)

var is_advancing: bool = false:
	set(value):
		is_advancing = value
		mouse_default_cursor_shape = CURSOR_MOVE if value else CURSOR_ARROW

var _simulation: Simulation
var _camera: RtsCamera
var _terrain: ImageTexture
var _scale: float = 1.0
var _origin: Vector2 = Vector2.ZERO
var _frame: StyleBox = UiStyle.create_panel()
var _pings: Dictionary[Vector2, float] = {}


func setup(simulation: Simulation, camera: RtsCamera) -> void:
	_simulation = simulation
	_camera = camera
	_terrain = create_terrain_texture(simulation.map)
	custom_minimum_size = SIZE
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	var map_size: Vector2 = Vector2(simulation.map.size)
	var world: Vector2 = IsoMath.HALF_TILE * (map_size.x + map_size.y)
	var room: Vector2 = SIZE - Vector2.ONE * MARGIN * 2.0
	_scale = minf(room.x / world.x, room.y / world.y)
	_origin = SIZE * 0.5 - IsoMath.cell_to_screen((map_size - Vector2.ONE) * 0.5) * _scale


## Na een verandering in het terrein, zoals een opgeblazen brug.
func refresh_terrain() -> void:
	_terrain = create_terrain_texture(_simulation.map)


## Laat een plek een paar seconden knipperen.
func ping(cell: Vector2) -> void:
	_pings[cell] = PING_SECONDS


func to_minimap(cell: Vector2) -> Vector2:
	return _origin + IsoMath.cell_to_screen(cell) * _scale


func to_cell(at: Vector2) -> Vector2:
	return IsoMath.screen_to_cell((at - _origin) / _scale)


static func create_terrain_texture(map: MapData) -> ImageTexture:
	var image: Image = Image.create_empty(map.size.x, map.size.y, false, Image.FORMAT_RGB8)
	for cell: Vector2i in MapData.cells_in(Rect2i(Vector2i.ZERO, map.size)):
		var id: TerrainCatalog.Id = map.get_terrain_id(cell)
		var color: Color = TERRAIN_COLORS[id]
		if Season.is_winter() and id not in ICE_FREE:
			color = color.lerp(SNOW_COLOR, 0.45 if id == TerrainCatalog.Id.ROAD else 0.72)
		elif Season.is_autumn() and id == TerrainCatalog.Id.GRASS:
			color = color.lerp(AUTUMN_COLOR, 0.4)
		image.set_pixelv(cell, OBSTACLE_COLOR if map.get_occupant(cell) is Obstacle else color)
	return ImageTexture.create_from_image(image)


func _process(delta: float) -> void:
	for cell: Vector2 in _pings.keys():
		_pings[cell] -= delta
		if _pings[cell] <= 0.0:
			_pings.erase(cell)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mouse: InputEventMouse = event as InputEventMouse
	if mouse == null or _simulation == null:
		return
	accept_event()
	var cell: Vector2 = to_cell(mouse.position)
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_RIGHT:
		var goal: Vector2i = Vector2i(cell.round())
		if _simulation.map.is_in_bounds(goal):
			var order: Signal = advance_requested if is_advancing else order_requested
			order.emit(goal, button.shift_pressed)
	elif button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		_camera.center_on(cell)
	elif button == null and mouse.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_camera.center_on(cell)


func _draw() -> void:
	draw_style_box(_frame, Rect2(Vector2.ZERO, size))
	if _simulation == null:
		return
	var corner: Vector2 = Vector2(-0.5, -0.5)
	draw_set_transform_matrix(Transform2D(
		IsoMath.cell_to_screen(Vector2.RIGHT) * _scale, IsoMath.cell_to_screen(Vector2.DOWN) * _scale,
		to_minimap(corner)
	))
	draw_texture(_terrain, Vector2.ZERO)
	for point: SupplyPoint in _simulation.supply_points:
		if not point.is_empty():
			draw_rect(Rect2(Vector2(point.cell), Vector2(SupplyPoint.FOOTPRINT)), UiStyle.GOLD)
	for point: CapturePoint in _simulation.captures.points:
		draw_rect(Rect2(point.house.get_area()).grow(0.6), _get_holder_color(point.holder))
	for team: Entity.Team in _simulation.teams:
		for building: Building in _simulation.teams[team].buildings:
			draw_rect(Rect2(building.get_area()), _get_color(team))
	for train: Train in _simulation.trains.trains:
		var area: Rect2 = Rect2(train.position, train.row - 0.3, train.get_length(), 1.6)
		draw_rect(
			area.intersection(Rect2(Vector2.ZERO, Vector2(_simulation.map.size))),
			_get_color(train.team)
		)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for unit: Unit in _simulation.units:
		if unit.combat.is_hidden:
			continue
		var half: float = 2.2 if unit.type.is_vehicle() else 1.6
		var at: Vector2 = to_minimap(unit.position)
		draw_rect(Rect2(at - Vector2.ONE * half, Vector2.ONE * half * 2.0), _get_color(unit.team))
	_draw_pings()
	_draw_view()


func _draw_pings() -> void:
	for cell: Vector2 in _pings:
		var phase: float = fposmod(_pings[cell], 1.0)
		draw_arc(to_minimap(cell), 4.0 + 14.0 * phase, 0.0, TAU, 24, Color(UiStyle.BAD, phase), 2.5, true)


func _draw_view() -> void:
	var view: Vector2 = _camera.get_viewport_rect().size / _camera.zoom * _scale
	var center: Vector2 = _origin + _camera.position * _scale
	draw_rect(Rect2(center - view * 0.5, view), Color(1.0, 1.0, 1.0, 0.85), false, 1.5)


## Een gebouw dat nog van niemand is, staat er wit op.
static func _get_holder_color(holder: Entity.Team) -> Color:
	return Color.WHITE if holder == Entity.Team.NEUTRAL else _get_color(holder)


static func _get_color(team: Entity.Team) -> Color:
	return UiStyle.GOOD if team == Entity.Team.PLAYER else UiStyle.ENEMY
