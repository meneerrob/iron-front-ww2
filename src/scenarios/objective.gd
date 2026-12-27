class_name Objective
extends RefCounted
## Eén doel van een missie. Eenmaal gehaald blijft gehaald.

const EXTRA_PREFIX: String = "Extra:"

var text: String
var is_done: bool = false

## Krijgt de simulatie en geeft true als het doel gehaald is.
var _condition: Callable


func _init(description: String, condition: Callable) -> void:
	text = description
	_condition = condition


## Een extra doel is niet nodig om te winnen.
func is_extra() -> bool:
	return text.begins_with(EXTRA_PREFIX)


## Geeft true op het moment dat het doel net gehaald is.
func update(simulation: Simulation) -> bool:
	if is_done or not _condition.call(simulation):
		return false
	is_done = true
	return true
