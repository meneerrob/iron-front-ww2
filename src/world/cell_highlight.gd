class_name CellHighlight
extends Node2D
## Tekent de omtrek van één cel.

const FILL_COLOR: Color = Color(1.0, 0.95, 0.55, 0.45)
const LINE_COLOR: Color = Color(1.0, 0.95, 0.55, 1.0)
const LINE_WIDTH: float = 5.0

var _outline: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	hide()


func show_cell(cell: Vector2i) -> void:
	position = IsoMath.ground_to_screen(cell)
	var tilt: Vector2 = Vector2.ZERO if IsoMath.relief == null else IsoMath.relief.get_slope(cell)
	_outline.clear()
	for point: Vector2 in IsoMath.cell_outline():
		var rise: float = IsoMath.screen_to_cell(point).dot(tilt) * Relief.PIXELS_PER_HEIGHT
		_outline.append(point - Vector2(0.0, rise))
	queue_redraw()
	show()


func _draw() -> void:
	if _outline.is_empty():
		return
	var outline: PackedVector2Array = _outline.duplicate()
	draw_colored_polygon(outline, FILL_COLOR)
	outline.append(outline[0])
	draw_polyline(outline, LINE_COLOR, LINE_WIDTH, true)
