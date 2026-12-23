class_name Unit
extends RefCounted
## Toestand van één unit, zonder iets te weten van sprites of pixels.

var type: UnitType
## Positie in celruimte. Hele getallen zijn het midden van een cel.
var position: Vector2
## Kijkrichting in celruimte.
var facing: Vector2


func _init(unit_type: UnitType, at_position: Vector2, facing_direction: Vector2) -> void:
	type = unit_type
	position = at_position
	facing = facing_direction


func get_cell() -> Vector2i:
	return Vector2i(position.round())
