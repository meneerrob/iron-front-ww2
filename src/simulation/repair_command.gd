class_name RepairCommand
extends Command
## Bevel: begin met repareren, of stop ermee als dat al bezig was.

var building: Building


func _init(target: Building) -> void:
	super([])
	building = target
