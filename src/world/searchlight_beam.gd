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

static var _blend: CanvasItemMaterial

var _phase: float = 0.0


## Seed houdt de bundels uit de pas.
func setup(at: Vector2, phase: float) -> void:
	position = at
	_phase = phase
	z_index = 2
	if _blend == null:
		_blend = CanvasItemMaterial.new()
		_blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = _blend


func _process(delta: float) -> void:
	_phase += delta * SPEED * TAU / 4.0
	rotation = SWING * sin(_phase) + 0.18 * sin(_phase * 2.3)


## Drie bundels in elkaar: helder in het midden en zacht aan de rand.
func _draw() -> void:
	var clear: Color = Color(COLOR, 0.0)
	for part: float in [1.0, 0.66, 0.33]:
		var shade: Color = Color(COLOR, COLOR.a / 3.0)
		draw_polygon(
			[
				Vector2(-NARROW * part, 0.0), Vector2(NARROW * part, 0.0),
				Vector2(WIDE * part, -LENGTH), Vector2(-WIDE * part, -LENGTH),
			],
			[shade, shade, clear, clear]
		)
