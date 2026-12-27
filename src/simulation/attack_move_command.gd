class_name AttackMoveCommand
extends Command
## Bevel: ga naar deze cel en vecht onderweg met alles wat binnen bereik komt.

var goal: Vector2i
## Hoogste tempo onderweg, tot iemand een vijand ziet. Nul laat iedereen zijn eigen tempo houden.
var pace: float = 0.0


func _init(for_units: Array[Unit], to_cell: Vector2i) -> void:
	super(for_units)
	goal = to_cell
