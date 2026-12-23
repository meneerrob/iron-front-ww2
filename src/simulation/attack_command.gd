class_name AttackCommand
extends Command
## Bevel: val deze unit aan en achtervolg hem als dat nodig is.

var target: Unit


func _init(for_units: Array[Unit], at_target: Unit) -> void:
	super(for_units)
	target = at_target
