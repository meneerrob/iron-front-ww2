class_name ZoneHold
extends RefCounted
## Telt hoe lang een partij een plek onafgebroken in handen heeft. Zolang de
## tegenstander in het gebied vecht, staat de klok stil.

var team: Entity.Team
## Hier moet minstens één unit staan.
var area: Rect2i
## Hier mag geen gewapende tegenstander zijn.
var clear_area: Rect2i
var required: float
var elapsed: float = 0.0


static func create(
	holder: Entity.Team, place: Rect2i, surroundings: Rect2i, seconds: float
) -> ZoneHold:
	var zone: ZoneHold = ZoneHold.new()
	zone.team = holder
	zone.area = place
	zone.clear_area = surroundings
	zone.required = seconds
	return zone


func tick(units: Array[Unit], teams: Dictionary[Entity.Team, TeamState], delta: float) -> void:
	if is_held():
		return
	var is_present: bool = false
	var is_contested: bool = false
	for unit: Unit in units:
		if unit.type.weapon == null:
			continue
		if unit.team == team:
			is_present = is_present or area.has_point(unit.get_cell())
		else:
			is_contested = is_contested or clear_area.has_point(unit.get_cell())
	for other: Entity.Team in teams:
		if other != team:
			is_contested = is_contested or teams[other].buildings.any(_is_gun_inside)
	if not is_present:
		elapsed = 0.0
	elif not is_contested:
		elapsed += delta


func is_held() -> bool:
	return elapsed >= required


func is_running() -> bool:
	return elapsed > 0.0 and not is_held()


func get_seconds_left() -> int:
	return ceili(required - elapsed)


func _is_gun_inside(building: Building) -> bool:
	return building.type.weapon != null and clear_area.has_point(building.cell)
