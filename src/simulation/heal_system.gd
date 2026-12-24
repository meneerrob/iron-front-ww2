class_name HealSystem
extends RefCounted
## Hospikken verzorgen gewonde soldaten in de buurt. Zonder bevel lopen ze naar
## een gewonde toe.

signal unit_treated(patient: Unit)

const HEAL_RANGE: float = 2.6
const SEARCH_RANGE: float = 9.0
const SEARCH_INTERVAL: int = 20

var _movement: MovementSystem


func _init(movement: MovementSystem) -> void:
	_movement = movement


func tick(units: Array[Unit], tick_count: int, delta: float) -> void:
	for medic: Unit in units:
		if medic.type.heal_rate > 0.0:
			_treat(medic, units, tick_count, delta)


static func is_wounded(unit: Unit) -> bool:
	return unit.is_on_foot() and unit.combat.health < unit.type.max_health


func _treat(medic: Unit, units: Array[Unit], tick_count: int, delta: float) -> void:
	medic.patient = null
	if not medic.movement.is_idle() or medic.boarding != null:
		return
	var patient: Unit = _find_patient(medic, units, HEAL_RANGE)
	if patient == null:
		if tick_count % SEARCH_INTERVAL == 0:
			var far_away: Unit = _find_patient(medic, units, SEARCH_RANGE)
			if far_away != null:
				_movement.set_target(medic, far_away.get_cell(), 0)
		return
	medic.patient = patient
	medic.facing = medic.position.direction_to(patient.position)
	var healed: float = patient.combat.health + medic.type.heal_rate * delta
	patient.combat.health = minf(patient.type.max_health, healed)
	if tick_count % SEARCH_INTERVAL == 0:
		unit_treated.emit(patient)


## Wie er het slechtst aan toe is, gaat voor.
func _find_patient(medic: Unit, units: Array[Unit], reach: float) -> Unit:
	var best: Unit = null
	for unit: Unit in units:
		if unit == medic or unit.team != medic.team or unit.combat.is_dead() or not is_wounded(unit):
			continue
		if unit.position.distance_to(medic.position) > reach:
			continue
		if best == null or unit.combat.health < best.combat.health:
			best = unit
	return best
