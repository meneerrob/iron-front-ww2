class_name ConstructionSite
extends RefCounted
## Een gekozen bouwplek waar nog eigen units vanaf moeten voordat het bouwen begint.

var team: Entity.Team
var type: BuildingType
var cell: Vector2i
## Zo lang wacht de bouwplek nog op wie erop staat.
var time_left: float = 0.0


static func create(for_team: Entity.Team, building: BuildingType, at: Vector2i) -> ConstructionSite:
	var site: ConstructionSite = ConstructionSite.new()
	site.team = for_team
	site.type = building
	site.cell = at
	site.time_left = SiteSystem.MAX_SECONDS
	return site


func get_area() -> Rect2i:
	return Rect2i(cell, type.get_size())
