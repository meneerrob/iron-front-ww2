class_name FlightView
extends Node2D
## Een eigen vliegtuig dat van zijn plek naar de baan rijdt, opstijgt, landt en terugkomt.

## Zestien richtingen, met een draaiende schroef; de eerste wijst naar het oosten.
const PLANE: Texture2D = preload("res://assets/sprites/p47_ground.png")
const DIRECTIONS: int = 16
const ANCHOR: Vector2 = PlaneLandingView.ANCHOR
const SIZE: float = PlaneLandingView.SIZE
const ALTITUDE: float = 420.0
const FADE_HEIGHT: float = 0.85

var plane: Building

var _path: FlightPath
var _plane: Sprite2D
var _shadow: Sprite2D


## Ground is de laag voor de schaduw.
func setup(building: Building, runway: Rect2i, ground: Node2D) -> void:
	plane = building
	_path = FlightPath.new(building.position, runway)
	_shadow = _create_sprite()
	ground.add_child(_shadow)
	_plane = _create_sprite()
	add_child(_plane)
	refresh(0.0)


## Extra is de tijd sinds de laatste simulatietik.
func refresh(extra: float) -> void:
	var time: float = maxf(0.0, plane.flight) + extra
	visible = plane.is_flying() and _path.is_visible(time)
	_shadow.visible = visible
	if not visible:
		return
	var height: float = _path.get_height(time)
	position = IsoMath.cell_to_screen(_path.get_position(time))
	z_index = 3 if height > 0.0 else 0
	modulate.a = clampf((1.0 - height) / (1.0 - FADE_HEIGHT), 0.0, 1.0)
	_plane.position.y = -PlaneLandingView.GEAR - ALTITUDE * height
	_plane.frame = posmod(roundi(_path.get_heading(time) / TAU * DIRECTIONS), DIRECTIONS)
	_shadow.position = position + Vector2(8.0, -4.0) * (1.0 + 2.0 * height)
	_shadow.modulate = Color(0.0, 0.0, 0.0, 0.34 * modulate.a)
	_shadow.frame = _plane.frame


func remove() -> void:
	_shadow.queue_free()
	queue_free()


func _create_sprite() -> Sprite2D:
	var sprite: Sprite2D = Art.create_sheet_sprite(PLANE, DIRECTIONS, ANCHOR)
	sprite.scale *= SIZE
	return sprite
