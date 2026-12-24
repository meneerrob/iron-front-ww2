class_name AmbushSystem
extends RefCounted
## Verborgen groepen. Ze blijven onzichtbaar tot een tegenstander vlakbij komt of
## tot een verkenner ze van verder weg ziet. Dan komt de hele groep tevoorschijn.

## Position is het midden van de groep. Is_spotted betekent dat de verkenner ze voor was.
signal ambush_revealed(at: Vector2, is_spotted: bool)

## Zo dichtbij openen ze zelf het vuur.
const TRIGGER_RANGE: float = 5.0
## Wie zo dicht bij elkaar ligt, hoort bij dezelfde hinderlaag.
const GROUP_RADIUS: float = 6.0
const INTERVAL: int = 4

var revealed_count: int = 0


func tick(units: Array[Unit], tick_count: int) -> void:
	if tick_count % INTERVAL != 0:
		return
	for unit: Unit in units:
		if unit.combat.is_hidden:
			_check(unit, units)


## Een verborgen unit is geraakt of moet om een andere reden tevoorschijn komen.
func reveal(unit: Unit, units: Array[Unit], is_spotted: bool = false) -> void:
	for other: Unit in units:
		var is_near: bool = other.position.distance_to(unit.position) <= GROUP_RADIUS
		if other.team == unit.team and is_near:
			other.combat.is_hidden = false
	unit.combat.is_hidden = false
	revealed_count += 1
	ambush_revealed.emit(unit.position, is_spotted)


func _check(unit: Unit, units: Array[Unit]) -> void:
	for other: Unit in units:
		if not other.is_enemy_of(unit) or other.combat.is_hidden:
			continue
		var distance: float = other.position.distance_to(unit.position)
		if distance <= maxf(TRIGGER_RANGE, other.type.sight):
			reveal(unit, units, distance > TRIGGER_RANGE)
			return
