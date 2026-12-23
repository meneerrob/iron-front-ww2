extends Node2D
## Zet de testkaart klaar en verbindt de onderdelen met elkaar.

@export var terrain_catalog: TerrainCatalog

var _map: MapData

@onready var _terrain_layer: TerrainLayer = $World/TerrainLayer
@onready var _cell_highlight: CellHighlight = $World/CellHighlight
@onready var _cell_cursor: CellCursor = $CellCursor
@onready var _camera: Camera2D = $Camera
@onready var _cell_info_label: CellInfoLabel = $UI/CellInfoLabel


func _ready() -> void:
	_map = TestMapBuilder.build(terrain_catalog)
	_terrain_layer.show_map(_map)
	_camera.position = IsoMath.cell_to_screen(Vector2(_map.size - Vector2i.ONE) * 0.5)
	_cell_cursor.hovered_cell_changed.connect(_on_hovered_cell_changed)


func _on_hovered_cell_changed(cell: Vector2i) -> void:
	_cell_info_label.show_cell(_map, cell)
	if _map.is_in_bounds(cell):
		_cell_highlight.show_cell(cell)
	else:
		_cell_highlight.hide()
