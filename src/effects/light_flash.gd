class_name LightFlash
extends Sprite2D
## Korte lichtgloed op de grond bij een ontploffing of een zwaar schot.

const SIZE: int = 128

static var _glow: GradientTexture2D
static var _blend: CanvasItemMaterial

var _duration: float = 0.3
var _elapsed: float = 0.0
var _strength: float = 0.8


## Radius is in pixels.
func setup(radius: float, duration: float, strength: float) -> void:
	if _glow == null:
		_create_glow()
	texture = _glow
	material = _blend
	z_index = 1
	scale = Vector2(1.0, 0.6) * radius * 2.0 / SIZE
	_duration = duration
	_strength = strength
	modulate.a = strength


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return
	modulate.a = _strength * pow(1.0 - _elapsed / _duration, 1.6)


static func _create_glow() -> void:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(1.0, 0.78, 0.42))
	gradient.set_color(1, Color(0.0, 0.0, 0.0))
	gradient.add_point(0.35, Color(0.55, 0.32, 0.12))
	_glow = GradientTexture2D.new()
	_glow.gradient = gradient
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(0.5, 0.0)
	_glow.width = SIZE
	_glow.height = SIZE
	_blend = CanvasItemMaterial.new()
	_blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
