class_name AirSupport
extends RefCounted
## Luchtaanvallen: wie ze mag oproepen, de wachttijd en de vliegtuigen in de lucht.

signal strike_added(strike: AirStrike)
## Luchtafweer schiet op een vliegtuig.
signal flak_fired(gun: Building, strike: AirStrike)
signal strike_downed(strike: AirStrike)
signal strike_crashed(strike: AirStrike)

const COOLDOWN: float = 150.0
## Vanaf hier schiet de luchtafweer, en op HIT_TIME is het vliegtuig geraakt. Dat is
## net voor de eerste bom valt.
const FLAK_START: float = 1.2
const FLAK_INTERVAL: float = 0.15
const HIT_TIME: float = 2.6
const BOMB: WeaponType = preload("res://data/weapons/bomb.tres")

## Of een munitiedepot luchtsteun geeft. In missies regelt het verhaal dat.
var is_enabled: bool = true
var strikes: Array[AirStrike] = []

var _teams: Dictionary[Entity.Team, TeamState]


func _init(teams: Dictionary[Entity.Team, TeamState]) -> void:
	_teams = teams


func is_available(team: Entity.Team) -> bool:
	var state: TeamState = _teams[team]
	if state.has_air_support:
		return true
	return is_enabled and state.buildings.any(
		func(building: Building) -> bool: return building.type.gives_air_support
	)


func is_ready(team: Entity.Team) -> bool:
	return is_available(team) and _teams[team].air_wait <= 0.0


func call_strike(team: Entity.Team, at: Vector2i) -> void:
	if not is_ready(team):
		return
	_teams[team].air_wait = COOLDOWN
	add(AirStrike.create(team, at))


func add(strike: AirStrike) -> void:
	strikes.append(strike)
	strike_added.emit(strike)


func tick(combat: CombatSystem, delta: float) -> void:
	for team: Entity.Team in _teams:
		if is_available(team):
			_teams[team].air_wait = maxf(0.0, _teams[team].air_wait - delta)
	for strike: AirStrike in strikes:
		_defend(strike, delta)
		for place: Vector2 in strike.advance(delta):
			combat.strike(place, BOMB, strike.team)
		if strike.is_downed() and strike.is_finished():
			strike_crashed.emit(strike)
	strikes = strikes.filter(func(strike: AirStrike) -> bool: return not strike.is_finished())


## Vijandelijke luchtafweer die deze plek beschermt.
func get_defenders(team: Entity.Team, at: Vector2) -> Array[Building]:
	return get_flak(team).filter(
		func(gun: Building) -> bool:
			return gun.position.distance_to(at) <= gun.type.air_defense_range
	)


## Alle luchtafweer van de tegenstanders van deze partij.
func get_flak(team: Entity.Team) -> Array[Building]:
	var guns: Array[Building] = []
	for other: Entity.Team in _teams:
		if other == team:
			continue
		for building: Building in _teams[other].buildings:
			if building.type.air_defense_range > 0.0 and not building.combat.is_dead():
				guns.append(building)
	return guns


func _defend(strike: AirStrike, delta: float) -> void:
	if strike.is_downed() or strike.elapsed < FLAK_START or strike.elapsed > HIT_TIME:
		return
	var guns: Array[Building] = get_defenders(strike.team, strike.target)
	if guns.is_empty():
		return
	var is_shot: bool = (
		floori(strike.elapsed / FLAK_INTERVAL) != floori((strike.elapsed - delta) / FLAK_INTERVAL)
	)
	for gun: Building in guns:
		gun.combat.turret_angle = gun.position.angle_to_point(strike.get_position())
		if is_shot:
			flak_fired.emit(gun, strike)
	if strike.elapsed + delta > HIT_TIME:
		strike.downed_at = strike.elapsed
		strike_downed.emit(strike)
