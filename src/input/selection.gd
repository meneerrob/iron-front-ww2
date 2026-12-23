class_name Selection
extends RefCounted
## Welke units geselecteerd zijn, plus de groepen onder de cijfertoetsen.

signal changed

var _units: Array[Unit] = []
var _groups: Dictionary[int, Array] = {}


func get_units() -> Array[Unit]:
	return _units.duplicate()


func has(unit: Unit) -> bool:
	return _units.has(unit)


func is_empty() -> bool:
	return _units.is_empty()


func replace(units: Array[Unit]) -> void:
	_units = units.duplicate()
	changed.emit()


func add(units: Array[Unit]) -> void:
	for unit: Unit in units:
		if not _units.has(unit):
			_units.append(unit)
	changed.emit()


func toggle(unit: Unit) -> void:
	if _units.has(unit):
		_units.erase(unit)
	else:
		_units.append(unit)
	changed.emit()


## Haalt een unit overal weg, ook uit de groepen.
func remove(unit: Unit) -> void:
	for group: Array in _groups.values():
		group.erase(unit)
	if _units.has(unit):
		_units.erase(unit)
		changed.emit()


## Een lege selectie overschrijft een bestaande groep niet.
func store_group(number: int) -> void:
	if not _units.is_empty():
		_groups[number] = _units.duplicate()


func recall_group(number: int) -> void:
	if _groups.has(number):
		var units: Array[Unit] = []
		units.assign(_groups[number])
		replace(units)
