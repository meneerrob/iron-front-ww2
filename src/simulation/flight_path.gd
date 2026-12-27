class_name FlightPath
extends RefCounted
## De vlucht van een eigen vliegtuig vanaf zijn plek: naar de baan rijden, opstijgen naar het
## oosten, uit beeld verdwijnen, uit het westen landen en terugrijden. Alles volgt uit de
## tijd sinds vertrek, dus er hoeft maar één getal bewaard te worden.

## Cellen per seconde bij het rijden over de grond.
const TAXI: float = 6.0
## Seconden van stilstand tot los van de grond, en de snelheid die het dan heeft.
const RUN_UP: float = 3.4
const SPEED: float = 14.0
## Seconden van de grond tot uit beeld.
const CLIMB: float = 4.5
## Seconden na vertrek dat het toestel weer te zien is.
const RETURN: float = 24.0
const LANDING_SPEED: float = 12.0
const APPROACH: float = 5.0
## Zoveel cellen van het begin en het eind van de baan raken de wielen de grond en staat het stil.
const MARGIN: int = 5
## Zoveel cellen naast de baan rijdt het terug.
const LANE: float = 2.0
## Zoveel seconden voor en na een bocht draait de neus al mee.
const CORNER: float = 0.35
## Seconden om op zijn plek te keren; geparkeerd wijst de neus naar het zuiden.
const PIVOT: float = 1.2

var _spot: Vector2
var _start: Vector2
var _touchdown: Vector2
var _stop: Vector2
## Route van het eind van de baan terug naar de eigen plek.
var _way_back: Array[Vector2] = []
## Wie ten zuiden van de baan staat, moet voor vertrek eerst keren.
var _first_turn: float = 0.0


func _init(spot: Vector2, runway: Rect2i) -> void:
	var row: float = runway.position.y + (runway.size.y - 1) * 0.5
	_spot = spot
	_start = Vector2(clampf(spot.x, runway.position.x + 2, runway.get_center().x + 4), row)
	_touchdown = Vector2(runway.position.x + MARGIN, row)
	_stop = Vector2(runway.end.x - MARGIN, row)
	var lane: float = runway.position.y - LANE if spot.y < row else runway.end.y - 1 + LANE
	_first_turn = 0.0 if spot.y <= row else PIVOT
	_way_back = [_stop, Vector2(_stop.x, lane), Vector2(spot.x, lane), spot]


## Seconden van vertrek tot het toestel weer op zijn plek staat.
func get_total() -> float:
	return _get_halt_time() + _get_length(_way_back) / TAXI + PIVOT


## Seconden van vertrek tot de wielen los zijn.
func get_lift_time() -> float:
	return _first_turn + _spot.distance_to(_start) / TAXI + RUN_UP


## Of er iets van het toestel te zien is.
func is_visible(time: float) -> bool:
	return time < get_lift_time() + CLIMB or time >= RETURN


## Of de baan vrij moet zijn.
func needs_runway(time: float) -> bool:
	return time < get_lift_time() or (time >= RETURN and time < _get_halt_time() + 1.0)


func get_position(time: float) -> Vector2:
	var lift: float = get_lift_time()
	if time < lift - RUN_UP:
		return _spot.move_toward(_start, maxf(0.0, time - _first_turn) * TAXI)
	if time < RETURN:
		var run: float = time - lift + RUN_UP
		var along: float = SPEED * run * run / (2.0 * RUN_UP)
		if run > RUN_UP:
			along = SPEED * (run - RUN_UP * 0.5)
		return _start + Vector2(along, 0.0)
	var rolling: float = time - RETURN - APPROACH
	if time >= _get_halt_time():
		return _get_way_point(TAXI * (time - _get_halt_time()))
	var gone: float = LANDING_SPEED * rolling
	if rolling > 0.0:
		gone -= LANDING_SPEED * rolling * rolling / (2.0 * _get_roll_seconds())
	return _touchdown + Vector2(gone, 0.0)


## Van 0 op de grond tot 1 bij het verdwijnen.
func get_height(time: float) -> float:
	if time < RETURN:
		return pow(clampf((time - get_lift_time()) / CLIMB, 0.0, 1.0), 1.4)
	return pow(clampf((RETURN + APPROACH - time) / APPROACH, 0.0, 1.0), 1.4)


## Waar de neus heen wijst. Bij een bocht draait het toestel vloeiend.
func get_heading(time: float) -> float:
	var away: float = PI * 0.5 if _spot.y <= _start.y else -PI * 0.5
	var left: float = get_total() - time
	if time <= _first_turn:
		return lerp_angle(PI * 0.5, away, time / maxf(_first_turn, 0.01))
	if left <= PIVOT:
		return lerp_angle(-away, PI * 0.5 - 0.01, 1.0 - maxf(left, 0.0) / PIVOT)
	var after: Vector2 = get_position(minf(time + CORNER, get_total() - PIVOT))
	var direction: Vector2 = after - get_position(maxf(_first_turn, time - CORNER))
	return direction.angle() if direction.length() > 0.05 else 0.0


func _get_halt_time() -> float:
	return RETURN + APPROACH + _get_roll_seconds()


## Remt gelijkmatig af over de hele baan.
func _get_roll_seconds() -> float:
	return 2.0 * _touchdown.distance_to(_stop) / LANDING_SPEED


func _get_way_point(distance: float) -> Vector2:
	var left: float = distance
	for i: int in range(_way_back.size() - 1):
		var length: float = _way_back[i].distance_to(_way_back[i + 1])
		if left <= length:
			return _way_back[i].move_toward(_way_back[i + 1], left)
		left -= length
	return _way_back[-1]


static func _get_length(route: Array[Vector2]) -> float:
	var total: float = 0.0
	for i: int in range(route.size() - 1):
		total += route[i].distance_to(route[i + 1])
	return total
