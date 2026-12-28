class_name BridgeCommand
extends Command
## Bevel aan engineers: blaas deze brug op, of herstel hem als hij al weg is. Wie geen engineer
## is, gaat gewoon door met wat hij deed.

## De cellen boven het water.
var area: Rect2i


func _init(for_units: Array[Unit], bridge_area: Rect2i) -> void:
	super(for_units)
	area = bridge_area
