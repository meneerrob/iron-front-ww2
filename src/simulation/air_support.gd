class_name AirSupport
extends RefCounted
## Luchtaanvallen: wie ze mag oproepen, de wachttijd en de vliegtuigen in de lucht.

signal strike_added(strike: AirStrike)
## Luchtafweer schiet op een vliegtuig.
signal flak_fired(gun: Building, strike: AirStrike)
signal strike_downed(strike: AirStrike)
signal strike_crashed(strike: AirStrike)
## Er komt een groep bommenwerpers aan. Seconds is de tijd tot de eerste bom.
signal raid_announced(team: Entity.Team, at: Vector2, seconds: float)
signal landing_added(landing: PlaneLanding)

const COOLDOWN: float = 150.0
## Vanaf hier schiet de luchtafweer, en op HIT_TIME is het vliegtuig geraakt. Dat is
## net voor de eerste bom valt.
const FLAK_START: float = 1.2
const FLAK_INTERVAL: float = 0.15
const HIT_TIME: float = 2.6
const BOMB: WeaponType = preload("res://data/weapons/bomb.tres")
## Bommen van een vijandelijke groep: elk lichter, want er komen er meer tegelijk.
const RAID_BOMB: WeaponType = preload("res://data/weapons/raid_bomb.tres")
## Afstand tussen de vliegtuigen van een groep, in cellen en in seconden.
const RAID_SPACING: float = 3.4
const RAID_STAGGER: float = 0.35
## Zo lang laadt luchtafweer nadat ze een vliegtuig heeft geraakt.
const FLAK_RELOAD: float = 6.0

## Of een munitiedepot luchtsteun geeft. In missies regelt het verhaal dat.
var is_enabled: bool = true
var strikes: Array[AirStrike] = []
var landings: Array[PlaneLanding] = []
## Startbaan die vrij moet blijven zolang er vliegtuigen landen.
var runway: Rect2i = Rect2i()

var _teams: Dictionary[Entity.Team, TeamState]
## Krijgt een unit en de startbaan, en stuurt hem opzij.
var _leave_runway: Callable


func _init(teams: Dictionary[Entity.Team, TeamState], leave_runway: Callable) -> void:
	_teams = teams
	_leave_runway = leave_runway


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


## Een groep bommenwerpers naast elkaar, met deze plek in het midden.
func send_raid(
	team: Entity.Team, at: Vector2, planes: int, heading: Vector2, warning: float
) -> void:
	for i: int in range(planes):
		var offset: Vector2 = heading.orthogonal() * RAID_SPACING * (i - (planes - 1) * 0.5)
		var kind: AirStrike.Kind = AirStrike.Kind.JU88 if i == 1 else AirStrike.Kind.JU87
		add(AirStrike.create_raid(team, at + offset, kind, heading, warning + i * RAID_STAGGER))
	if planes > 0:
		raid_announced.emit(team, at, strikes[-planes].get_seconds_left())


## Laat vliegtuigen achter elkaar landen.
func land(at: Rect2i, landing_list: Array[PlaneLanding]) -> void:
	runway = at
	for landing: PlaneLanding in landing_list:
		landings.append(landing)
		landing_added.emit(landing)


func tick(combat: CombatSystem, units: Array[Unit], delta: float) -> void:
	for team: Entity.Team in _teams:
		if is_available(team):
			_teams[team].air_wait = maxf(0.0, _teams[team].air_wait - delta)
		for gun: Building in _get_flak_of(team):
			var reload: float = gun.combat.reload_left - delta * gun.combat.reload_speed
			gun.combat.reload_left = maxf(0.0, reload)
	_land(units, delta)
	for strike: AirStrike in strikes:
		_defend(strike, delta)
		for place: Vector2 in strike.advance(delta):
			combat.strike(place, RAID_BOMB if strike.is_raid() else BOMB, strike.team)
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
		if other != team:
			guns.append_array(_get_flak_of(other))
	return guns


func _get_flak_of(team: Entity.Team) -> Array[Building]:
	return _teams[team].buildings.filter(
		func(building: Building) -> bool:
			return building.type.air_defense_range > 0.0 and not building.combat.is_dead()
	)


## Wie op de baan stilstaat, maakt plaats.
func _land(units: Array[Unit], delta: float) -> void:
	if landings.all(func(landing: PlaneLanding) -> bool: return landing.is_halted()):
		return
	for landing: PlaneLanding in landings:
		landing.advance(delta)
	for unit: Unit in units.duplicate():
		if runway.has_point(unit.get_cell()) and unit.movement.is_idle():
			_leave_runway.call(unit, runway)


func _defend(strike: AirStrike, delta: float) -> void:
	if strike.is_downed() or strike.elapsed < FLAK_START or strike.elapsed > HIT_TIME:
		return
	var guns: Array[Building] = get_defenders(strike.team, strike.target).filter(
		func(gun: Building) -> bool: return gun.combat.reload_left <= 0.0
	)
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
		# Elk kanon haalt één vliegtuig uit een groep.
		guns[0].combat.reload_left = FLAK_RELOAD
		strike_downed.emit(strike)
