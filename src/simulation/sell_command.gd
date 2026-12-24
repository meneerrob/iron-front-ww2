class_name SellCommand
extends Command
## Bevel: breek een eigen gebouw af voor een deel van het geld.

var building: Building


func _init(target: Building) -> void:
	super([])
	building = target
