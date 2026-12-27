class_name EnterCommand
extends Command
## Bevel: bezet dit huis. Wie er niet meer bij past of er niet in kan, gaat ernaast staan.

var house: Obstacle


func _init(for_units: Array[Unit], into: Obstacle) -> void:
	super(for_units)
	house = into
