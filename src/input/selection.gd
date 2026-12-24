class_name Selection
extends RefCounted
## Welke units of welk gebouw geselecteerd is, plus de groepen onder de
## cijfertoetsen. Units en een gebouw samen kan niet.

signal changed

## Het geselecteerde gebouw, of null. Wijzigen met choose_building.
var building: Building
## Groepen onder de cijfertoetsen.
var groups: Dictionary[int, Array] = {}

var _units: Array[Unit] = []


func get_units() -> Array[Unit]:
	return _units.duplicate()


func has(unit: Unit) -> bool:
	return _units.has(unit)


func is_empty() -> bool:
	return _units.is_empty()


func replace(units: Array[Unit]) -> void:
	building = null
	_units = units.duplicate()
	changed.emit()


func choose_building(chosen: Building) -> void:
	_units.clear()
	building = chosen
	changed.emit()


func add(units: Array[Unit]) -> void:
	building = null
	for unit: Unit in units:
		if not _units.has(unit):
			_units.append(unit)
	changed.emit()


func toggle(unit: Unit) -> void:
	building = null
	if _units.has(unit):
		_units.erase(unit)
	else:
		_units.append(unit)
	changed.emit()


## Haalt een unit overal weg, ook uit de groepen.
func remove(unit: Unit) -> void:
	for group: Array in groups.values():
		group.erase(unit)
	if _units.has(unit):
		_units.erase(unit)
		changed.emit()


## Een lege selectie overschrijft een bestaande groep niet.
func store_group(number: int) -> void:
	if not _units.is_empty():
		groups[number] = _units.duplicate()


func recall_group(number: int) -> void:
	if groups.has(number):
		var units: Array[Unit] = []
		units.assign(groups[number])
		replace(units)
