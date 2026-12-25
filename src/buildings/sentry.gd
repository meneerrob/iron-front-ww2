class_name Sentry
extends Sprite2D
## Wachtpost die op het terrein van een gebouw heen en weer loopt. Hoort bij het
## gebouw: hij is niet te selecteren en vecht niet mee.

const DIRECTIONS: int = 16
const WALK_FRAMES: int = 12
const POSES: int = 18
const ANCHOR: Vector2 = Vector2(32, 58)
## Cellen per seconde.
const SPEED: float = 0.55
const STRIDES_PER_CELL: float = 1.3
const REST_SECONDS: Vector2 = Vector2(2.0, 5.0)

var _from: Vector2
var _to: Vector2
var _front: float
## Afgelegde weg vanaf het begin, in cellen.
var _walked: float = 0.0
var _is_returning: bool = false
var _rest: float = randf_range(0.0, 3.0)


## From en to zijn cellen vanaf de achterste hoek van het gebouw.
func setup(sheet: Texture2D, from: Vector2, to: Vector2, front: float) -> void:
	texture = sheet
	hframes = Art.COLUMNS
	vframes = ceili(float(POSES * DIRECTIONS) / Art.COLUMNS)
	centered = false
	scale = Vector2.ONE * Art.SCALE
	_from = from
	_to = to
	_front = front
	_show()


func _process(delta: float) -> void:
	if not visible:
		return
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			_is_returning = _walked > 0.0
	else:
		var length: float = _from.distance_to(_to)
		var goal: float = 0.0 if _is_returning else length
		_walked = move_toward(_walked, goal, SPEED * delta)
		if is_equal_approx(_walked, goal):
			_rest = randf_range(REST_SECONDS.x, REST_SECONDS.y)
	_show()


static func get_pose(walked: float, is_resting: bool) -> int:
	if is_resting:
		return 0
	return 1 + floori(fposmod(walked * STRIDES_PER_CELL, 1.0) * WALK_FRAMES) % WALK_FRAMES


func _show() -> void:
	var way: Vector2 = (_to - _from).normalized()
	var heading: Vector2 = -way if _is_returning else way
	if _rest > 0.0:
		# In rust kijkt hij van het gebouw af.
		heading = Vector2.RIGHT
	frame = get_pose(_walked, _rest > 0.0) * DIRECTIONS + Facing.to_index(heading, DIRECTIONS)
	var at: Vector2 = IsoMath.cell_to_screen(_from + way * _walked)
	# Vóór het gebouw sorteren; de offset zet het beeld op zijn plek.
	position = Vector2(at.x, _front)
	offset = (Vector2(0.0, at.y - _front) - ANCHOR) / Art.SCALE
