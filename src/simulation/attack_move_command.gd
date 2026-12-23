class_name AttackMoveCommand
extends Command
## Bevel: ga naar deze cel en vecht onderweg met alles wat binnen bereik komt.

var goal: Vector2i


func _init(for_units: Array[Unit], to_cell: Vector2i) -> void:
	super(for_units)
	goal = to_cell
