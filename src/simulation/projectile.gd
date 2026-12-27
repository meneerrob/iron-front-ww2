class_name Projectile
extends RefCounted
## Een granaat of raket onderweg. Volgt zijn doel zolang dat leeft en slaat
## anders in op de laatst bekende plek. Een mortiergranaat volgt niets: die valt
## waar het doel stond toen er geschoten werd.

var weapon: WeaponType
var shooter: Entity
var target: Entity
var position: Vector2
var previous_position: Vector2
var goal: Vector2
var is_finished: bool = false


func _init(from: Entity, at: Entity) -> void:
	weapon = from.get_weapon()
	shooter = from
	target = at
	position = from.get_fire_point(at)
	previous_position = position
	goal = at.position


## Geeft true op het moment van inslag.
func advance(delta: float) -> bool:
	if not weapon.is_indirect and not target.combat.is_dead():
		goal = target.position
	previous_position = position
	position = position.move_toward(goal, weapon.projectile_speed * delta)
	is_finished = position == goal
	return is_finished
