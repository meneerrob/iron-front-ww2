class_name SearchlightBeam
extends Node2D
## Lichtbundel van een zoeklicht die langzaam langs de lucht zwaait. Alleen beeld.

const LENGTH: float = 1050.0
const NARROW: float = 11.0
const WIDE: float = 92.0
const COLOR: Color = Color(0.62, 0.72, 0.86, 0.34)
## Zo ver zwaait hij naar beide kanten, in radialen.
const SWING: float = 0.62
const SPEED: float = 0.21
## Zo snel draait hij naar een vliegtuig en weer terug, in radialen per seconde.
const TURN_SPEED: float = 1.6
## Verder opzij kan de lamp niet.
const MAX_LEAN: float = 1.2

static var _blend: CanvasItemMaterial

var _phase: float = 0.0
## Afstand van het draaipunt tot de lens.
var _start: float = 0.0
var _is_following: bool = false
var _goal: float = 0.0


## Phase houdt de bundels uit de pas.
func setup(at: Vector2, phase: float, start: float = 0.0) -> void:
	position = at
	_phase = phase
	_start = start
	rotation = _get_sway()
	z_index = 2
	if _blend == null:
		_blend = CanvasItemMaterial.new()
		_blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = _blend


func _process(delta: float) -> void:
	_phase += delta * SPEED * TAU / 4.0
	rotation = move_toward(rotation, _goal if _is_following else _get_sway(), delta * TURN_SPEED)


## Offset is waar het vliegtuig is, gezien vanaf de lamp.
func follow(offset: Vector2) -> void:
	_is_following = true
	_goal = get_lean(offset)


func search() -> void:
	_is_following = false


## Hoek vanaf recht omhoog, naar rechts positief. Een vliegtuig lager dan de lamp kan hij
## niet volgen; dan wijst hij zo ver mogelijk die kant op.
static func get_lean(offset: Vector2) -> float:
	return clampf(Vector2.UP.angle_to(offset), -MAX_LEAN, MAX_LEAN)


func _get_sway() -> float:
	return SWING * sin(_phase) + 0.18 * sin(_phase * 2.3)


## Drie bundels in elkaar: helder in het midden en zacht aan de rand.
func _draw() -> void:
	var clear: Color = Color(COLOR, 0.0)
	for part: float in [1.0, 0.66, 0.33]:
		var shade: Color = Color(COLOR, COLOR.a / 3.0)
		draw_polygon(
			[
				Vector2(-NARROW * part, -_start), Vector2(NARROW * part, -_start),
				Vector2(WIDE * part, -LENGTH), Vector2(-WIDE * part, -LENGTH),
			],
			[shade, shade, clear, clear]
		)
