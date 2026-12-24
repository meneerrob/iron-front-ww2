class_name AirSupport
extends RefCounted
## Luchtaanvallen: wie ze mag oproepen, de wachttijd en de vliegtuigen in de lucht.

signal strike_added(strike: AirStrike)

const COOLDOWN: float = 150.0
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
		for place: Vector2 in strike.advance(delta):
			combat.strike(place, BOMB, strike.team)
	strikes = strikes.filter(func(strike: AirStrike) -> bool: return not strike.is_finished())
