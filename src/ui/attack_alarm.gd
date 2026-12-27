class_name AttackAlarm
extends RefCounted
## Bepaalt wanneer een treffer een waarschuwing waard is, zodat die tijdens een gevecht niet
## blijft herhalen. Een aanval op een andere plek telt als nieuw.

const REPEAT_SECONDS: float = 20.0
## Zoveel cellen verderop is het een ander gevecht.
const OTHER_PLACE: float = 22.0
## Ook dan niet vaker dan dit.
const PAUSE_SECONDS: float = 5.0
const BASE: String = "Je basis wordt aangevallen!"
const TRUCK: String = "Vrachtwagen onder vuur!"
const TROOPS: String = "Troepen onder vuur!"

## Per melding wanneer en waar die voor het laatst kwam.
var _last_time: Dictionary[String, float] = {}
var _last_place: Dictionary[String, Vector2] = {}


## De melding bij deze treffer, of leeg. Is_in_view zegt of de speler de plek al ziet: voor
## troepen in beeld is geen waarschuwing nodig.
func report(victim: Entity, seconds: float, is_in_view: bool) -> String:
	var message: String = _get_message(victim)
	if message.is_empty() or (message == TROOPS and is_in_view):
		return ""
	if _last_time.has(message):
		var elapsed: float = seconds - _last_time[message]
		var is_elsewhere: bool = _last_place[message].distance_to(victim.position) > OTHER_PLACE
		if elapsed < (PAUSE_SECONDS if is_elsewhere else REPEAT_SECONDS):
			return ""
	_last_time[message] = seconds
	_last_place[message] = victim.position
	return message


static func _get_message(victim: Entity) -> String:
	if victim.team != Entity.Team.PLAYER:
		return ""
	var unit: Unit = victim as Unit
	if unit == null:
		return BASE if victim is Building else ""
	return TRUCK if unit.harvest != null else TROOPS
