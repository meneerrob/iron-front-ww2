class_name CellHighlight
extends Node2D
## Tekent de omtrek van één cel.

const FILL_COLOR: Color = Color(1.0, 0.95, 0.55, 0.45)
const LINE_COLOR: Color = Color(1.0, 0.95, 0.55, 1.0)
const LINE_WIDTH: float = 5.0


func _ready() -> void:
	hide()


func show_cell(cell: Vector2i) -> void:
	position = IsoMath.cell_to_screen(cell)
	show()


func _draw() -> void:
	var outline: PackedVector2Array = IsoMath.cell_outline()
	draw_colored_polygon(outline, FILL_COLOR)
	outline.append(outline[0])
	draw_polyline(outline, LINE_COLOR, LINE_WIDTH, true)
