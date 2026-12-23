class_name Command
extends RefCounted
## Basis voor alle bevelen. Speler en AI gebruiken dezelfde.

var units: Array[Unit]


func _init(for_units: Array[Unit]) -> void:
	units = for_units
