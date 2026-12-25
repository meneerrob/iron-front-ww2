class_name DustRing
extends Sprite2D
## Schokgolf: een ring stof die over de grond uitdijt.

const TEXTURE: Texture2D = preload("res://assets/sprites/dust_ring.png")
const SECONDS: float = 0.5


## Radius is de grootste straal in pixels.
func setup(at: Vector2, radius: float) -> void:
	texture = TEXTURE
	position = at
	scale = Vector2.ONE * radius * 2.0 / TEXTURE.get_width()


func _ready() -> void:
	var full: Vector2 = scale
	scale = full * 0.2
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, "scale", full, SECONDS).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, SECONDS).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)
