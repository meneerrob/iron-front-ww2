class_name DigInSystem
extends RefCounted
## Infanterie die stilstaat en door een voertuig of artillerie wordt beschoten, graaft zich
## in. Een ingegraven soldaat krijgt minder schade tot hij weer gaat lopen.

const DIG_SECONDS: float = 2.0
## Zo lang na de laatste treffer graaft een soldaat nog door.
const ALARM_SECONDS: float = 5.0


static func can_dig_in(entity: Entity) -> bool:
	var unit: Unit = entity as Unit
	return unit != null and not unit.type.is_vehicle() and unit.type.weapon != null


## Aanroepen bij elke treffer. Artillerie heeft geen schutter.
func report_hit(victim: Entity, attacker: Entity) -> void:
	var shooter: Unit = attacker as Unit
	var is_heavy_fire: bool = attacker == null or (shooter != null and shooter.type.is_vehicle())
	if is_heavy_fire and can_dig_in(victim):
		victim.combat.alarm_left = ALARM_SECONDS


func tick(units: Array[Unit], delta: float) -> void:
	for unit: Unit in units:
		var combat: CombatState = unit.combat
		if combat.alarm_left <= 0.0 and combat.dig_progress <= 0.0:
			continue
		if not unit.movement.is_idle():
			combat.dig_progress = 0.0
		elif combat.alarm_left > 0.0 and not combat.is_dug_in():
			combat.dig_progress = minf(1.0, combat.dig_progress + delta / DIG_SECONDS)
		combat.alarm_left = maxf(0.0, combat.alarm_left - delta)
