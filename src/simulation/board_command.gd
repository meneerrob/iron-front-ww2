class_name BoardCommand
extends Command
## Bevel: stap in dit voertuig.

var transport: Unit


func _init(for_units: Array[Unit], into: Unit) -> void:
	super(for_units)
	transport = into
