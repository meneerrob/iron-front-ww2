class_name Wreck
extends Node2D
## Overblijfsel van een vernietigde unit, dat na een tijd vervaagt.

signal smoke_left(at: Vector2)

const BURNT_COLOR: Color = Color(0.24, 0.22, 0.21)
const VEHICLE_SECONDS: float = 18.0
const SOLDIER_SECONDS: float = 5.0
const FADE_SECONDS: float = 2.5
const SMOKE_INTERVAL: float = 0.22

var _is_vehicle: bool = false
var _time_left: float = 0.0
var _since_smoke: float = 0.0


func setup(unit: Unit, sprites: Array[Sprite2D]) -> void:
	position = IsoMath.cell_to_screen(unit.position)
	_is_vehicle = unit.type.is_vehicle()
	_time_left = VEHICLE_SECONDS if _is_vehicle else SOLDIER_SECONDS
	for sprite: Sprite2D in sprites:
		add_child(sprite)
	if _is_vehicle:
		modulate = BURNT_COLOR
		# De koepel is door de klap iets verschoven.
		sprites[-1].position += Vector2(5.0, 3.0)
	else:
		_fall_over(sprites[0])


func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		queue_free()
		return
	modulate.a = minf(1.0, _time_left / FADE_SECONDS)
	_since_smoke += delta
	if _is_vehicle and _time_left > FADE_SECONDS and _since_smoke >= SMOKE_INTERVAL:
		_since_smoke = 0.0
		smoke_left.emit(position + Vector2(randf_range(-10.0, 10.0), -26.0))


func _fall_over(sprite: Sprite2D) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "rotation", PI / 2.0, 0.3).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(sprite, "position", Vector2(-14.0, 0.0), 0.3)
