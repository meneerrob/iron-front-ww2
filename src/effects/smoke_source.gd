class_name SmokeSource
extends Node2D
## Plek waar steeds rook vandaan komt, zoals een schoorsteen of een brandend dak.
## Buiten beeld komt er niets, dat scheelt rekenwerk.

const LIGHT: Texture2D = preload("res://assets/sprites/smoke.png")
const DARK: Texture2D = preload("res://assets/sprites/smoke_dark.png")
const LIGHT_FRAMES: int = 16
const DARK_FRAMES: int = 20
const MARGIN: float = 200.0

var interval: float = 0.4
var size: float = 0.6
var is_dark: bool = false
## Extra verplaatsing van elke wolk, voor iets dat rijdt.
var wind: Vector2 = Vector2.ZERO

var _wait: float = randf() * 0.4


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = interval * randf_range(0.8, 1.25)
	var view: Rect2 = Rect2(Vector2.ZERO, get_viewport_rect().size).grow(MARGIN)
	if is_visible_in_tree() and view.has_point(get_global_transform_with_canvas().origin):
		_emit()


func _emit() -> void:
	var puff: SheetEffect = SheetEffect.new()
	var seconds: float = randf_range(2.2, 3.2)
	puff.setup(DARK if is_dark else LIGHT, DARK_FRAMES if is_dark else LIGHT_FRAMES, seconds)
	puff.z_index = 1
	puff.scale = Vector2.ONE * size * randf_range(0.8, 1.2) * Art.SCALE
	puff.modulate.a = 0.85 if is_dark else 0.6
	puff.position.x = randf_range(-3.0, 3.0)
	add_child(puff)
	var drift: Vector2 = Vector2(randf_range(22.0, 38.0), randf_range(-78.0, -54.0)) * sqrt(size)
	var tween: Tween = puff.create_tween().set_parallel()
	tween.tween_property(puff, "position", drift + wind, seconds)
	tween.tween_property(puff, "scale", puff.scale * 1.9, seconds)
