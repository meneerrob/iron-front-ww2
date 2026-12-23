extends Node2D
## Zet de testkaart klaar en verbindt de onderdelen met elkaar.

@export var terrain_catalog: TerrainCatalog

var selection: Selection = Selection.new()

var _map: MapData
var _units: Array[Unit] = []

@onready var _terrain_layer: TerrainLayer = $World/TerrainLayer
@onready var _object_layer: ObjectLayer = $World/ObjectLayer
@onready var _cell_highlight: CellHighlight = $World/CellHighlight
@onready var _selection_input: SelectionInput = $World/SelectionInput
@onready var _cell_cursor: CellCursor = $CellCursor
@onready var _camera: RtsCamera = $Camera
@onready var _cell_info_label: CellInfoLabel = $UI/CellInfoLabel


func _ready() -> void:
	_map = TestMapBuilder.build(terrain_catalog)
	_terrain_layer.show_map(_map)
	_place_test_scenario()
	_camera.setup(_map.size)
	_selection_input.setup(selection, _units)
	selection.changed.connect(_on_selection_changed)
	_cell_cursor.hovered_cell_changed.connect(_on_hovered_cell_changed)


func _place_test_scenario() -> void:
	for obstacle: Obstacle in TestScenario.create_obstacles():
		if _map.add_obstacle(obstacle):
			_object_layer.add_obstacle(obstacle)
		else:
			push_error("Geen plaats voor %s op %s" % [obstacle.type.display_name, obstacle.cell])
	_units.assign(TestScenario.create_units())
	for unit: Unit in _units:
		_object_layer.add_unit(unit)


func _on_selection_changed() -> void:
	_object_layer.show_selection(selection.get_units())


func _on_hovered_cell_changed(cell: Vector2i) -> void:
	_cell_info_label.show_cell(_map, cell)
	if _map.is_in_bounds(cell):
		_cell_highlight.show_cell(cell)
	else:
		_cell_highlight.hide()
