class_name AirStrike
extends RefCounted
## Eén vliegtuig dat over een plek vliegt en een rij bommen laat vallen, of met zijn
## boordwapens een strook grond beschiet.

enum Kind { P47, JU87, JU88 }

## Vliegrichting van luchtsteun in cellen: op het scherm schuin naar rechtsboven.
const HEADING: Vector2 = Vector2(0.0, -1.0)
## Cellen per seconde.
const SPEED: float = 11.0
## Seconden tussen het bevel en het moment dat het vliegtuig boven het doel is.
const ARRIVAL: float = 3.2
const BOMBS: int = 6
## Extra seconden als het toestel nog moet opstijgen.
const DEPARTURE: float = 3.8
## Afstand tussen twee bommen, in cellen.
const SPACING: float = 1.35
## Boordwapens: treffers om en om links en rechts van de vliegrichting.
const BURSTS: int = 20
const BURST_SPACING: float = 0.5
const BURST_OFFSET: float = 0.6
## Seconden van treffer tot de grond.
const FALL_SECONDS: float = 1.1
## Een bommenwerper vliegt na zijn aanval nog zo lang door, tot hij uit beeld is.
const RAID_EXIT: float = 7.0

var team: Entity.Team
var target: Vector2
## Waar de speler op klikte. Bij meer toestellen vliegt niet elk toestel precies daaroverheen.
var aim: Vector2
var plane: Kind = Kind.P47
var heading: Vector2 = HEADING
var is_strafing: bool = false
## Begint bij een aangekondigde aanval onder nul.
var elapsed: float = 0.0
var dropped: int = 0
## Seconden na ARRIVAL dat het vliegtuig nog te zien is.
var exit_seconds: float = ARRIVAL
## Moment waarop luchtafweer het vliegtuig raakte, of negatief.
var downed_at: float = -1.0


static func create(owner: Entity.Team, at: Vector2, with_guns: bool = false) -> AirStrike:
	var strike: AirStrike = AirStrike.new()
	strike.team = owner
	strike.target = at
	strike.aim = at
	strike.is_strafing = with_guns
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


## Geeft de plekken waar deze tik een bom of kogels inslaan.
func advance(delta: float) -> Array[Vector2]:
	elapsed += delta
	var hits: Array[Vector2] = []
	while is_threat() and elapsed >= get_impact_time(dropped):
		hits.append(get_impact(dropped))
		dropped += 1
	return hits


func is_raid() -> bool:
	return plane != Kind.P47


## Aantal inslagen van de hele aanval.
func get_count() -> int:
	return BURSTS if is_strafing else BOMBS


func get_impact(index: int) -> Vector2:
	var place: Vector2 = target + heading * _get_distance(index)
	if is_strafing:
		place += heading.orthogonal() * BURST_OFFSET * (1.0 if index % 2 == 0 else -1.0)
	return place


func get_impact_time(index: int) -> float:
	return ARRIVAL + _get_distance(index) / SPEED


## Seconden tot de eerste bom.
func get_seconds_left() -> float:
	return get_impact_time(0) - elapsed


## Of er nog iets gaat inslaan.
func is_threat() -> bool:
	return not is_downed() and dropped < get_count()


## Of alle bommen gevallen zijn.
func has_bombed() -> bool:
	return not is_strafing and not is_raid() and dropped >= get_count()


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


## Afstand tot het doel langs de vliegrichting, in cellen.
func _get_distance(index: int) -> float:
	return (BURST_SPACING if is_strafing else SPACING) * (index - (get_count() - 1) * 0.5)
