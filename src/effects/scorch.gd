class_name Scorch
extends Sprite2D
## Verschroeide plek op de grond na een ontploffing, die langzaam verdwijnt.

const TEXTURE: Texture2D = preload("res://assets/sprites/scorch.png")
const VARIANTS: int = 4
const LIFETIME: float = 40.0
const FADE_SECONDS: float = 12.0
const STRENGTH: float = 0.8


## Bij grootte 1 is de plek twee cellen breed.
func setup(at: Vector2, size: float) -> void:
	texture = TEXTURE
	hframes = Art.COLUMNS
	frame = randi() % VARIANTS
	scale = Vector2(size * (1.0 if randf() < 0.5 else -1.0), size)
	position = at
	modulate.a = STRENGTH


func _ready() -> void:
	var tween: Tween = create_tween()
	tween.tween_interval(LIFETIME)
	tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
	tween.tween_callback(queue_free)
