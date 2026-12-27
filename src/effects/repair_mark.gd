class_name RepairMark
extends Node2D
## Gele steeksleutel die opstijgt van een voertuig dat gerepareerd wordt.

const COLOR: Color = Color(1.0, 0.8, 0.3)
const OUTLINE: Color = Color(0.13, 0.09, 0.02, 0.85)
const SECONDS: float = 0.9
const RISE: float = 22.0
const TILT: float = 0.7
const HANDLE: Vector2 = Vector2(0.0, 9.0)
const NECK: Vector2 = Vector2(0.0, -4.0)


func _ready() -> void:
	rotation = TILT
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y - RISE, SECONDS)
	tween.tween_property(self, "modulate:a", 0.0, SECONDS).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)


func _draw() -> void:
	for grow: float in [1.5, 0.0]:
		var color: Color = OUTLINE if grow > 0.0 else COLOR
		draw_line(HANDLE, NECK, color, 4.0 + 2.0 * grow)
		draw_circle(HANDLE, 2.6 + grow, color)
		# De bek is een ring die aan de bovenkant open is.
		draw_arc(NECK + Vector2(0.0, -4.0), 4.5, -0.9, PI + 0.9, 16, color, 3.2 + 2.0 * grow)
