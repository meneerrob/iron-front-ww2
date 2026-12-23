class_name Unit
extends RefCounted
## Toestand van één unit, zonder iets te weten van sprites of pixels.

enum Team { PLAYER, ENEMY }

var type: UnitType
var team: Team
## Positie in celruimte. Hele getallen zijn het midden van een cel.
var position: Vector2
## Positie bij de vorige simulatietik, voor vloeiende weergave.
var previous_position: Vector2
## Kijkrichting in celruimte.
var facing: Vector2
var movement: UnitMovement
var combat: UnitCombat


func _init(
	unit_type: UnitType,
	at_position: Vector2,
	facing_direction: Vector2,
	of_team: Team = Team.PLAYER
) -> void:
	type = unit_type
	team = of_team
	position = at_position
	previous_position = at_position
	facing = facing_direction
	movement = UnitMovement.new(get_cell())
	combat = UnitCombat.new(type.max_health, facing.angle())


func get_cell() -> Vector2i:
	return Vector2i(position.round())


func is_enemy_of(other: Unit) -> bool:
	return team != other.team
