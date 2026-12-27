class_name AttackMarch
extends RefCounted
## Een groep van de computer die via tussenpunten naar een kant van de vijandelijke basis
## trekt. De groep wacht bij elk punt tot bijna iedereen er is.

const UNIT_SHARE: float = 0.75

var units: Array[Unit] = []
## Punten die nog komen; het laatste is de plek vanwaar de aanval begint.
var points: Array[Vector2i] = []
## Of de groep onderweg is naar een punt, of er nog heen gestuurd moet worden.
var has_started: bool = false
## Vanaf dit moment valt de groep aan vanaf waar ze is.
var deadline: float = 0.0


static func create(
	for_units: Array[Unit], along: Array[Vector2i], until: float
) -> AttackMarch:
	var march: AttackMarch = AttackMarch.new()
	march.units = for_units
	march.points = along
	march.deadline = until
	return march


## Of bijna iedereen op het huidige punt staat. Wie meerijdt, telt niet mee.
func is_gathered(is_free: Callable) -> bool:
	var walking: Array[Unit] = units.filter(
		func(unit: Unit) -> bool: return not unit.combat.is_aboard
	)
	return walking.filter(is_free).size() >= walking.size() * UNIT_SHARE


## Of de groep klaarstaat om aan te vallen.
func is_in_position(is_free: Callable) -> bool:
	return has_started and points.size() <= 1 and is_gathered(is_free)
