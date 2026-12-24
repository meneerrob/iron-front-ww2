class_name UnitMarks
extends Node2D
## Tekentjes boven een unit: een schildje voor dekking en een stip per passagier.

const SHIELD: Color = Color(0.62, 0.88, 0.5)
const EDGE: Color = Color(0.08, 0.1, 0.06, 0.9)
const SEAT_SPACING: float = 7.0

var _unit: Unit
var _has_cover: bool = false
var _count: int = 0


func setup(unit: Unit) -> void:
	_unit = unit


func update(has_cover: bool) -> void:
	if has_cover == _has_cover and _unit.passengers.size() == _count:
		return
	_has_cover = has_cover
	_count = _unit.passengers.size()
	queue_redraw()


func _draw() -> void:
	if _has_cover:
		var points: PackedVector2Array = PackedVector2Array([
			Vector2(-6, -13), Vector2(0, -15), Vector2(6, -13), Vector2(5, -5), Vector2(0, 0),
			Vector2(-5, -5),
		])
		draw_colored_polygon(points, SHIELD)
		points.append(points[0])
		draw_polyline(points, EDGE, 1.5, true)
	for i: int in range(_unit.type.seats if _count > 0 else 0):
		var at: Vector2 = Vector2((i - (_unit.type.seats - 1) * 0.5) * SEAT_SPACING, -6.0)
		draw_circle(at, 3.2, EDGE)
		draw_circle(at, 2.2, UiStyle.GOLD if i < _count else Color(0.35, 0.36, 0.3))
