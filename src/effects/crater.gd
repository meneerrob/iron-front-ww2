class_name Crater
extends Sprite2D
## Krater in de grond, die na een tijd vervaagt.

const TEXTURE: Texture2D = preload("res://assets/sprites/crater.png")
const ANCHOR: Vector2 = Vector2(55, 40)
const VARIANTS: int = 4
const LIFETIME: float = 45.0
const FADE_SECONDS: float = 8.0


func setup(at: Vector2, size: float) -> void:
	texture = TEXTURE
	hframes = Art.COLUMNS
	frame = randi() % VARIANTS
	centered = false
	offset = -ANCHOR / Art.SCALE
	scale = Vector2(size * (1.0 if randf() < 0.5 else -1.0), size) * Art.SCALE
	position = at


func _ready() -> void:
	var tween: Tween = create_tween()
	tween.tween_interval(LIFETIME)
	tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
	tween.tween_callback(queue_free)
