class_name Debris
extends Sprite2D
## Brok die bij een ontploffing wegvliegt, een keer stuitert en blijft liggen.

const TEXTURE: Texture2D = preload("res://assets/sprites/debris.png")
const GRAVITY: float = 620.0
const REST_SECONDS: float = 2.5
const FADE_SECONDS: float = 1.0

var _velocity: Vector2
var _height: float = 6.0
var _lift: float
var _spin: float
var _rest: float = 0.0
var _has_bounced: bool = false


## Power is de snelheid waarmee de brok omhoog gaat, in pixels per seconde.
func setup(at: Vector2, power: float) -> void:
	texture = TEXTURE
	hframes = Art.COLUMNS
	frame = randi() % Art.COLUMNS
	position = at
	scale = Vector2.ONE * randf_range(0.3, 0.75)
	var angle: float = randf_range(0.0, TAU)
	_velocity = Vector2(cos(angle), sin(angle) * 0.5) * power * randf_range(0.15, 0.55)
	_lift = power * randf_range(0.55, 1.0)
	_spin = randf_range(-14.0, 14.0)


func _process(delta: float) -> void:
	if _rest > 0.0:
		_rest -= delta
		modulate.a = clampf(_rest / FADE_SECONDS, 0.0, 1.0)
		if _rest <= 0.0:
			queue_free()
		return
	position += _velocity * delta
	_lift -= GRAVITY * delta
	_height += _lift * delta
	rotation += _spin * delta
	if _height <= 0.0:
		_height = 0.0
		if _has_bounced:
			_rest = REST_SECONDS
		_has_bounced = true
		_lift = absf(_lift) * 0.3
		_velocity *= 0.45
		_spin *= 0.4
	# De brok draait, maar de hoogte blijft recht omhoog.
	offset = Vector2(0.0, -_height).rotated(-rotation) / scale.x
