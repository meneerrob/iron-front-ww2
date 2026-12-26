class_name AirStrike
extends RefCounted
## Eén vliegtuig dat over een plek vliegt en een rij bommen laat vallen.

enum Kind { P47, JU87, JU88 }

## Vliegrichting van luchtsteun in cellen: op het scherm schuin naar rechtsboven.
const HEADING: Vector2 = Vector2(0.0, -1.0)
## Cellen per seconde.
const SPEED: float = 11.0
## Seconden tussen het bevel en het moment dat het vliegtuig boven het doel is.
const ARRIVAL: float = 3.2
const BOMBS: int = 6
## Afstand tussen twee bommen, in cellen.
const SPACING: float = 1.35
## Seconden van treffer tot de grond.
const FALL_SECONDS: float = 1.1
## Een bommenwerper vliegt na zijn aanval nog zo lang door, tot hij uit beeld is.
const RAID_EXIT: float = 7.0

var team: Entity.Team
var target: Vector2
var plane: Kind = Kind.P47
var heading: Vector2 = HEADING
## Begint bij een aangekondigde aanval onder nul.
var elapsed: float = 0.0
var dropped: int = 0
## Seconden na ARRIVAL dat het vliegtuig nog te zien is.
var exit_seconds: float = ARRIVAL
## Moment waarop luchtafweer het vliegtuig raakte, of negatief.
var downed_at: float = -1.0


static func create(owner: Entity.Team, at: Vector2) -> AirStrike:
	var strike: AirStrike = AirStrike.new()
	strike.team = owner
	strike.target = at
	return strike


## Een bommenwerper die zoveel seconden van tevoren wordt aangekondigd.
static func create_raid(
	owner: Entity.Team, at: Vector2, kind: Kind, direction: Vector2, warning: float
) -> AirStrike:
	var strike: AirStrike = create(owner, at)
	strike.plane = kind
	strike.heading = direction
	strike.elapsed = -warning
	strike.exit_seconds = RAID_EXIT
	return strike


## Geeft de plekken waar deze tik een bom inslaat.
func advance(delta: float) -> Array[Vector2]:
	elapsed += delta
	var hits: Array[Vector2] = []
	while not is_downed() and dropped < BOMBS and elapsed >= get_impact_time(dropped):
		hits.append(get_impact(dropped))
		dropped += 1
	return hits


func is_raid() -> bool:
	return plane != Kind.P47


func get_impact(index: int) -> Vector2:
	return target + heading * SPACING * (index - (BOMBS - 1) * 0.5)


func get_impact_time(index: int) -> float:
	return ARRIVAL + SPACING * (index - (BOMBS - 1) * 0.5) / SPEED


## Seconden tot de eerste bom.
func get_seconds_left() -> float:
	return get_impact_time(0) - elapsed


## Of er nog bommen gaan vallen.
func is_threat() -> bool:
	return not is_downed() and dropped < BOMBS


## Plek op de grond onder het vliegtuig. Extra is de tijd sinds de laatste tik.
func get_position(extra: float = 0.0) -> Vector2:
	return target + heading * SPEED * (elapsed + extra - ARRIVAL)


func is_downed() -> bool:
	return downed_at >= 0.0


## Hoe ver het geraakte vliegtuig al gevallen is, van 0 tot 1.
func get_fall(extra: float = 0.0) -> float:
	return clampf((elapsed + extra - downed_at) / FALL_SECONDS, 0.0, 1.0) if is_downed() else 0.0


func is_finished() -> bool:
	if is_downed():
		return elapsed >= downed_at + FALL_SECONDS
	return elapsed >= ARRIVAL + exit_seconds
