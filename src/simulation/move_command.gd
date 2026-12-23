class_name MoveCommand
extends RefCounted
## Bevel: verplaats deze units naar een cel. Speler en AI gebruiken hetzelfde.

var units: Array[Unit]
var goal: Vector2i


func _init(for_units: Array[Unit], to_cell: Vector2i) -> void:
	units = for_units
	goal = to_cell
