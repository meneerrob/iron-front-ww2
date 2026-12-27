class_name HealSystem
extends RefCounted
## Hospikken verzorgen gewonde soldaten in de buurt. Zonder bevel lopen ze naar
## een gewonde toe. Wie een hulppost heeft, ziet al zijn infanterie langzaam herstellen.

signal unit_treated(patient: Unit)

const HEAL_RANGE: float = 2.6
const SEARCH_RANGE: float = 9.0
const SEARCH_INTERVAL: int = 20
## Punten per seconde met een hulppost: van bijna dood tot gezond duurt ongeveer twee minuten.
const RECOVERY_RATE: float = 0.5

var _movement: MovementSystem
var _teams: Dictionary[Entity.Team, TeamState]


func _init(movement: MovementSystem, teams: Dictionary[Entity.Team, TeamState]) -> void:
	_movement = movement
	_teams = teams


func tick(units: Array[Unit], tick_count: int, delta: float) -> void:
	_recover(units, delta)
	for medic: Unit in units:
		if medic.type.heal_rate > 0.0:
			_treat(medic, units, tick_count, delta)


static func is_wounded(unit: Unit) -> bool:
	return unit.is_on_foot() and unit.combat.health < unit.type.max_health


## Of deze partij een hulppost heeft staan.
func has_aid_post(team: Entity.Team) -> bool:
	return _teams.has(team) and _teams[team].buildings.any(
		func(building: Building) -> bool: return building.type.heals_infantry
	)


func _recover(units: Array[Unit], delta: float) -> void:
	for team: Entity.Team in _teams:
		if not has_aid_post(team):
			continue
		for unit: Unit in units:
			if unit.team == team and is_wounded(unit) and not unit.combat.is_dead():
				_heal(unit, RECOVERY_RATE * delta)


func _heal(patient: Unit, amount: float) -> void:
	patient.combat.health = minf(patient.type.max_health, patient.combat.health + amount)


func _treat(medic: Unit, units: Array[Unit], tick_count: int, delta: float) -> void:
	medic.patient = null
	if not medic.movement.is_idle() or medic.boarding != null or medic.entering != null:
		return
	var patient: Unit = _find_patient(medic, units, HEAL_RANGE)
	if patient == null:
		if tick_count % SEARCH_INTERVAL == 0 and not medic.is_holding and medic.shelter == null:
			var far_away: Unit = _find_patient(medic, units, SEARCH_RANGE)
			if far_away != null:
				_movement.set_target(medic, far_away.get_cell(), 0)
		return
	medic.patient = patient
	medic.facing = medic.position.direction_to(patient.position)
	_heal(patient, medic.type.heal_rate * delta)
	if tick_count % SEARCH_INTERVAL == 0:
		unit_treated.emit(patient)


## Wie er het slechtst aan toe is, gaat voor.
func _find_patient(medic: Unit, units: Array[Unit], reach: float) -> Unit:
	var best: Unit = null
	for unit: Unit in units:
		# Wie binnen zit, verzorgt alleen wie er ook in dat huis zit.
		if unit.shelter != medic.shelter:
			continue
		if unit == medic or unit.team != medic.team or unit.combat.is_dead() or not is_wounded(unit):
			continue
		if unit.position.distance_to(medic.position) > reach:
			continue
		if best == null or unit.combat.health < best.combat.health:
			best = unit
	return best
