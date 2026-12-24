class_name ShellMark
extends Node2D
## Waarschuwt waar een artilleriegranaat gaat inslaan.

const COLOR: Color = Color(0.9, 0.22, 0.14)
const RADIUS: float = 58.0

var _seconds: float = 1.0
var _elapsed: float = 0.0


func setup(at: Vector2, seconds: float) -> void:
	position = at
	_seconds = seconds


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _seconds:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var progress: float = clampf(_elapsed / _seconds, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, RADIUS * progress, Color(0.0, 0.0, 0.0, 0.32 * progress))
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 40, Color(COLOR, 0.35 + 0.5 * progress), 3.0, true)
