class_name OrderMarker
extends Node2D
## Laat kort zien waar een bevel naartoe gaat.

const COLOR: Color = Color(0.55, 1.0, 0.45)
const DURATION: float = 0.6

var _time_left: float = 0.0


func show_at(cell: Vector2i) -> void:
	position = IsoMath.cell_to_screen(cell)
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
	draw_polyline(ring, Color(COLOR, progress), 4.0, true)
