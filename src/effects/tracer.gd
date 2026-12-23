class_name Tracer
extends Node2D
## Kort zichtbare kogelbaan met mondingsvuur.

const DURATION: float = 0.09
const COLOR: Color = Color(1.0, 0.9, 0.55)

var _end: Vector2 = Vector2.ZERO
var _elapsed: float = 0.0
var _flash_size: float = 5.0


## Zonder eindpunt is alleen het mondingsvuur zichtbaar.
func setup(from: Vector2, to: Vector2, flash_size: float) -> void:
	z_index = 1
	position = from
	_end = to - from
	_flash_size = flash_size


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= DURATION:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var progress: float = _elapsed / DURATION
	draw_circle(Vector2.ZERO, _flash_size * (1.0 - 0.5 * progress), Color(COLOR, 0.9 - 0.6 * progress))
	if _end != Vector2.ZERO:
		var start: Vector2 = _end * progress * 0.7
		draw_line(start, start.lerp(_end, 0.5), Color(COLOR, 0.8), 1.5, true)
