class_name AttackCommand
extends Command
## Bevel: val dit doel aan en achtervolg het als dat nodig is.

var target: Entity


func _init(for_units: Array[Unit], at_target: Entity) -> void:
	super(for_units)
	target = at_target
