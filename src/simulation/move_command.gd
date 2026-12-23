class_name MoveCommand
extends Command
## Bevel: verplaats deze units naar een cel.

var goal: Vector2i


func _init(for_units: Array[Unit], to_cell: Vector2i) -> void:
	super(for_units)
	goal = to_cell
