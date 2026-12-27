class_name FlankMark
extends Node2D
## Oranje pijltjes boven een tank die in zijn zwakke kant is geraakt: één van opzij, twee van
## achteren.

const COLOR: Color = Color(1.0, 0.62, 0.16)
const EDGE: Color = Color(0.14, 0.06, 0.0, 0.85)
const SECONDS: float = 1.0
const RISE: float = 20.0
const STEP: float = 8.0

var _count: int = 1


func setup(at: Vector2, face: FlankArmor.Face) -> void:
	position = at
	z_index = 1
	_count = 2 if face == FlankArmor.Face.REAR else 1


func _ready() -> void:
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y - RISE, SECONDS)
	tween.tween_property(self, "modulate:a", 0.0, SECONDS).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)


func _draw() -> void:
	for width: float in [7.0, 3.5]:
		for i: int in range(_count):
			var tip: Vector2 = Vector2(0.0, 5.0 - i * STEP)
			var points: PackedVector2Array = [
				tip + Vector2(-9.0, -7.0), tip, tip + Vector2(9.0, -7.0),
			]
			draw_polyline(points, EDGE if width > 5.0 else COLOR, width, true)
