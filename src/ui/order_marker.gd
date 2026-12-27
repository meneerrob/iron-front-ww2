class_name OrderMarker
extends Node2D
## Laat kort zien waar een bevel naartoe gaat.

const MOVE_COLOR: Color = Color(0.55, 1.0, 0.45)
const ATTACK_COLOR: Color = Color(1.0, 0.35, 0.25)
const DURATION: float = 0.6

var _time_left: float = 0.0
var _color: Color = MOVE_COLOR


func show_at(cell: Vector2i, color: Color) -> void:
	_color = color
	position = IsoMath.ground_to_screen(cell)
	_time_left = DURATION
	queue_redraw()


func _process(delta: float) -> void:
	if _time_left > 0.0:
		_time_left -= delta
		queue_redraw()


func _draw() -> void:
	if _time_left <= 0.0:
		return
	var progress: float = _time_left / DURATION
	var ring: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in IsoMath.cell_outline():
		ring.append(point * (0.3 + 0.7 * progress))
	ring.append(ring[0])
	draw_polyline(ring, Color(_color, progress), 4.0, true)
