class_name HealMark
extends Node2D
## Groen kruisje dat opstijgt van een soldaat die verzorgd wordt.

const COLOR: Color = Color(0.5, 0.95, 0.42)
const SECONDS: float = 0.9
const RISE: float = 22.0


func _ready() -> void:
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y - RISE, SECONDS)
	tween.tween_property(self, "modulate:a", 0.0, SECONDS).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)


func _draw() -> void:
	for grow: float in [1.5, 0.0]:
		var color: Color = Color(0.05, 0.12, 0.04, 0.8) if grow > 0.0 else COLOR
		draw_rect(Rect2(-6.0, -2.0, 12.0, 4.0).grow(grow), color)
		draw_rect(Rect2(-2.0, -6.0, 4.0, 12.0).grow(grow), color)
