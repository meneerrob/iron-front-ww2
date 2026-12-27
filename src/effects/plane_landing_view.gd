class_name PlaneLandingView
extends Node2D
## Een eigen jachtbommenwerper die landt en daarna op de baan blijft staan.

## Schroefwerking in de eerste beelden; in het laatste staat de schroef stil.
const PLANE: Texture2D = preload("res://assets/sprites/p47_landing.png")
const FRAMES: int = 5
const ANCHOR: Vector2 = Vector2(150, 120)
## Even groot als de Duitse toestellen op het vliegveld.
const SIZE: float = 1.12
const ALTITUDE: float = 420.0
## Zoveel pixels steekt het landingsgestel onder het midden uit.
const GEAR: float = 23.0
const SPIN: float = 30.0

var landing: PlaneLanding

var _plane: Sprite2D
var _shadow: Sprite2D
var _time: float = 0.0


## Ground is de laag voor de schaduw.
func setup(plane_landing: PlaneLanding, ground: Node2D) -> void:
	landing = plane_landing
	_shadow = _create_sprite()
	_shadow.modulate = Color(0.0, 0.0, 0.0, 0.34)
	_shadow.scale *= Vector2(1.0, 0.75)
	ground.add_child(_shadow)
	_plane = _create_sprite()
	add_child(_plane)
	refresh(0.0)


## Extra is de tijd sinds de laatste simulatietik.
func refresh(extra: float) -> void:
	_time += get_process_delta_time()
	position = IsoMath.ground_to_screen(landing.get_position(extra))
	var height: float = landing.get_height(extra)
	z_index = 3 if height > 0.0 else 0
	_plane.position.y = -GEAR - ALTITUDE * height
	_plane.frame = FRAMES - 1 if landing.is_halted() else floori(_time * SPIN) % (FRAMES - 1)
	_shadow.position = position + Vector2(8.0, -4.0) * (1.0 + 2.0 * height)
	_shadow.frame = _plane.frame


func _create_sprite() -> Sprite2D:
	var sprite: Sprite2D = Art.create_sheet_sprite(PLANE, FRAMES, ANCHOR)
	sprite.scale *= SIZE
	return sprite
