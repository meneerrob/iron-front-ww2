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
	deselect(unit)


## Alleen uit de selectie. Wie in een voertuig stapt, houdt zijn groepsnummer.
func deselect(unit: Unit) -> void:
	if _units.has(unit):
		_units.erase(unit)
		changed.emit()


## Een lege selectie overschrijft een bestaande groep niet.
func store_group(number: int) -> void:
	if not _units.is_empty():
		groups[number] = _units.duplicate()


## Kiest een groep. Voor wie in een voertuig zit, komt dat voertuig in de plaats; vehicles
## zijn de voertuigen op de kaart. Geeft false als er niemand van over is.
func recall_group(number: int, vehicles: Array[Unit] = []) -> bool:
	var units: Array[Unit] = []
	for unit: Unit in groups.get(number, []):
		var chosen: Unit = _find_vehicle(unit, vehicles) if unit.combat.is_aboard else unit
		if chosen != null and not units.has(chosen):
			units.append(chosen)
	if units.is_empty():
		return false
	replace(units)
	return true


## De unit het dichtst bij het midden van de selectie, zodat de camera nooit op een lege
## plek tussen twee helften uitkomt.
func get_center() -> Vector2:
	var middle: Vector2 = Vector2.ZERO
	for unit: Unit in _units:
		middle += unit.position / _units.size()
	var best: Vector2 = middle
	for unit: Unit in _units:
		if best == middle or unit.position.distance_to(middle) < best.distance_to(middle):
			best = unit.position
	return best


static func _find_vehicle(passenger: Unit, vehicles: Array[Unit]) -> Unit:
	for vehicle: Unit in vehicles:
		if vehicle.passengers.has(passenger):
			return vehicle
	return null
