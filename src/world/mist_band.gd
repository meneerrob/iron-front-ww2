class_name MistBand
extends Node2D
## Strook mist boven één rij cellen, met zachte uiteinden bij de rand van de kaart.

## Gelijk aan BELOW en ABOVE in ground_mist.gdshader.
const BELOW: float = 26.0
const ABOVE: float = 88.0
const FADE: float = 160.0

var _left: float
var _right: float


## Row is x + y van de cellen eronder.
func setup(row: int, map_size: Vector2i) -> void:
	var first: int = maxi(0, row - map_size.y + 1)
	var last: int = mini(map_size.x - 1, row)
	_left = IsoMath.cell_to_screen(Vector2(first, row - first)).x - IsoMath.HALF_TILE.x
	_right = IsoMath.cell_to_screen(Vector2(last, row - last)).x + IsoMath.HALF_TILE.x
	# Net voor wat op deze rij staat, zodat ook de voeten in de mist verdwijnen.
	position.y = (row + 0.5) * IsoMath.HALF_TILE.y


func get_width() -> float:
	return _right - _left


func _draw() -> void:
	var fade: float = minf(FADE, get_width() * 0.5)
	_draw_part(_left, _left + fade, 0.0, 1.0)
	_draw_part(_left + fade, _right - fade, 1.0, 1.0)
	_draw_part(_right - fade, _right, 1.0, 0.0)


## De shader krijgt de plek in de wereld via de UV's.
func _draw_part(from: float, to: float, alpha_from: float, alpha_to: float) -> void:
	if to - from < 1.0:
		return
	var points: PackedVector2Array = [
		Vector2(from, -ABOVE), Vector2(to, -ABOVE), Vector2(to, BELOW), Vector2(from, BELOW),
	]
	var places: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in points:
		places.append(point + position)
	draw_polygon(
		points,
		[
			Color(1.0, alpha_from, 0.0), Color(1.0, alpha_to, 0.0),
			Color(0.0, alpha_to, 0.0), Color(0.0, alpha_from, 0.0),
		],
		places
	)
