class_name PlaneLanding
extends RefCounted
## Een eigen vliegtuig dat naar het oosten op een startbaan landt en daar blijft staan.

## Cellen per seconde bij het neerkomen.
const SPEED: float = 12.0
## Seconden van het begin van de daling tot de wielen de grond raken.
const APPROACH: float = 5.0

## Waar de wielen de grond raken en waar het toestel stilstaat, in cellen.
var touchdown: Vector2
var stop: Vector2
## Bij nul raken de wielen de grond.
var elapsed: float = 0.0


## Delay is de tijd tot het toestel begint te dalen.
static func create(from: Vector2, to: Vector2, delay: float) -> PlaneLanding:
	var landing: PlaneLanding = PlaneLanding.new()
	landing.touchdown = from
	landing.stop = to
	landing.elapsed = -APPROACH - delay
	return landing


func advance(delta: float) -> void:
	elapsed = minf(elapsed + delta, _get_roll_seconds())


## Plek op de grond onder het toestel. Extra is de tijd sinds de laatste tik.
func get_position(extra: float = 0.0) -> Vector2:
	var time: float = minf(elapsed + extra, _get_roll_seconds())
	var run: float = SPEED * time
	if time > 0.0:
		run -= SPEED * time * time / (2.0 * _get_roll_seconds())
	return touchdown + touchdown.direction_to(stop) * run


## Hoogte van 1 aan het begin van de daling tot 0 op de grond.
func get_height(extra: float = 0.0) -> float:
	return pow(clampf(-(elapsed + extra) / APPROACH, 0.0, 1.0), 1.4)


func has_touched_down() -> bool:
	return elapsed >= 0.0


func is_halted() -> bool:
	return elapsed >= _get_roll_seconds()


## Remt gelijkmatig af over de hele baan.
func _get_roll_seconds() -> float:
	return 2.0 * touchdown.distance_to(stop) / SPEED
