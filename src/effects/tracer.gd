class_name Tracer
extends Node2D
## Kort zichtbare kogelbaan met mondingsvuur.

const DURATION: float = 0.09
const FLASH: Texture2D = preload("res://assets/sprites/flash.png")
const COLOR: Color = Color(1.0, 0.9, 0.55)

var _end: Vector2 = Vector2.ZERO
var _elapsed: float = 0.0
var _flash_size: float = 5.0
var _flash_angle: float = randf_range(0.0, TAU)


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
	var radius: float = _flash_size * (1.0 - 0.3 * progress)
	draw_set_transform(Vector2.ZERO, _flash_angle)
	draw_texture_rect(
		FLASH, Rect2(-Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false,
		Color(1.0, 1.0, 1.0, 1.0 - 0.6 * progress)
	)
	draw_set_transform(Vector2.ZERO)
	if _end != Vector2.ZERO:
		var start: Vector2 = _end * progress * 0.7
		draw_line(start, start.lerp(_end, 0.5), Color(COLOR, 0.8), 1.5, true)
