class_name Projectile
extends RefCounted
## Een granaat of raket onderweg. Volgt zijn doel zolang dat leeft en slaat
## anders in op de laatst bekende plek.

var weapon: WeaponType
var shooter: Unit
var target: Unit
var position: Vector2
var previous_position: Vector2
var goal: Vector2
var is_finished: bool = false


func _init(by_unit: Unit, at_unit: Unit) -> void:
	weapon = by_unit.type.weapon
	shooter = by_unit
	target = at_unit
	position = by_unit.position
	previous_position = position
	goal = at_unit.position


## Geeft true op het moment van inslag.
func advance(delta: float) -> bool:
	if not target.combat.is_dead():
		goal = target.position
	previous_position = position
	position = position.move_toward(goal, weapon.projectile_speed * delta)
	is_finished = position == goal
	return is_finished
