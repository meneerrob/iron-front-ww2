class_name Command
extends RefCounted
## Basis voor alle bevelen. Speler en AI gebruiken dezelfde.

var units: Array[Unit]
## Pas uitvoeren als de units klaar zijn met hun eerdere bevelen.
var is_queued: bool = false


func _init(for_units: Array[Unit]) -> void:
	units = for_units
