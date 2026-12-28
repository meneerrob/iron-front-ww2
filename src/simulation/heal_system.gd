class_name HealSystem
extends RefCounted
## Hospikken verzorgen gewonde soldaten in de buurt. Zonder bevel lopen ze naar
## een gewonde toe. Engineers doen hetzelfde bij beschadigde voertuigen. Wie een hulppost heeft, ziet al zijn infanterie langzaam herstellen.

signal unit_treated(patient: Unit)

const HEAL_RANGE: float = 2.6
const SEARCH_RANGE: float = 9.0
const SEARCH_INTERVAL: int = 20
## Punten per seconde met een hulppost: van bijna dood tot gezond duurt ongeveer twee minuten.
const RECOVERY_RATE: float = 0.5

var _movement: MovementSystem
var _teams: Dictionary[Entity.Team, TeamState]
## Voertuigen waar deze tik al iemand aan werkt. Met meer dan één engineer tegelijk zou een
## tank niet meer kapot te krijgen zijn.
var _in_repair: Dictionary[Unit, bool] = {}


func _init(movement: MovementSystem, teams: Dictionary[Entity.Team, TeamState]) -> void:
	_movement = movement
	_teams = teams


func tick(units: Array[Unit], tick_count: int, delta: float) -> void:
	_recover(units, delta)
	_in_repair.clear()
	for helper: Unit in units:
		if helper.type.is_helper():
			_treat(helper, units, tick_count, delta)


static func is_wounded(unit: Unit) -> bool:
	return unit.is_on_foot() and unit.combat.health < unit.type.max_health


static func is_damaged(unit: Unit) -> bool:
	return unit.type.is_vehicle() and unit.combat.health < unit.type.max_health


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


func _treat(helper: Unit, units: Array[Unit], tick_count: int, delta: float) -> void:
	helper.patient = null
	if not helper.movement.is_idle() or helper.boarding != null or helper.entering != null:
		return
	if helper.bridge.has_area():
		return
	var patient: Unit = _find_patient(helper, units, HEAL_RANGE)
	if patient == null:
		if tick_count % SEARCH_INTERVAL == 0 and not helper.is_holding and helper.shelter == null:
			var far_away: Unit = _find_patient(helper, units, SEARCH_RANGE)
			if far_away != null:
				_movement.set_target(helper, far_away.get_cell(), 0)
		return
	helper.patient = patient
	helper.facing = helper.position.direction_to(patient.position)
	if helper.type.repair_rate > 0.0:
		_in_repair[patient] = true
	_heal(patient, maxf(helper.type.heal_rate, helper.type.repair_rate) * delta)
	if tick_count % SEARCH_INTERVAL == 0:
		unit_treated.emit(patient)


## Bij soldaten gaat voor wie er het slechtst aan toe is. Een engineer neemt het dichtstbijzijnde
## voertuig, zodat hij niet heen en weer wisselt tussen twee tanks.
func _find_patient(helper: Unit, units: Array[Unit], reach: float) -> Unit:
	var best: Unit = null
	var best_score: float = INF
	for unit: Unit in units:
		if unit == helper or unit.team != helper.team or unit.combat.is_dead():
			continue
		if not _can_treat(helper, unit):
			continue
		var distance: float = unit.position.distance_to(helper.position)
		var score: float = distance if helper.type.repair_rate > 0.0 else unit.combat.health
		if distance <= reach and score < best_score:
			best = unit
			best_score = score
	return best


## Wie binnen zit, verzorgt alleen wie er ook in dat huis zit.
func _can_treat(helper: Unit, unit: Unit) -> bool:
	if helper.type.repair_rate > 0.0:
		return is_damaged(unit) and not _in_repair.has(unit)
	return is_wounded(unit) and unit.shelter == helper.shelter
