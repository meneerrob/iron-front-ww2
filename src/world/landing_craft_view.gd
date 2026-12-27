class_name LandingCraftView
extends Node2D
## Tekent een landingsboot, met de laadklep open tijdens het uitladen.

const TEXTURE: Texture2D = preload("res://assets/sprites/landing_craft.png")
const ANCHOR: Vector2 = Vector2(150, 120)
## Links van de kaart ligt mist: boten doemen daaruit op.
const MIST_FROM: float = 0.0
const MIST_TO: float = 3.0
const SWELL_PIXELS: float = 1.6

var _craft: LandingCraft
var _sprite: Sprite2D
var _time: float = 0.0


func setup(craft: LandingCraft) -> void:
	_craft = craft
	_sprite = Art.create_sheet_sprite(TEXTURE, 2, ANCHOR)
	add_child(_sprite)
	refresh(1.0)


func _process(delta: float) -> void:
	_time += delta


func refresh(weight: float) -> void:
	position = IsoMath.ground_to_screen(_craft.previous_position.lerp(_craft.position, weight))
	modulate.a = smoothstep(MIST_FROM, MIST_TO, _craft.position.x)
	var is_open: bool = _craft.step != LandingCraft.Step.APPROACHING and not _is_sailing()
	_sprite.frame = 1 if is_open else 0
	_sprite.position.y = 0.0 if is_open else sin(_time * 2.2 + _craft.goal.y) * SWELL_PIXELS


func _is_sailing() -> bool:
	return _craft.position != _craft.previous_position
