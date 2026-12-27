class_name SupplyPicker
extends RefCounted
## Zoekt de voorraad of het eigen depot dat de speler aanwijst, om een vrachtwagen
## aan het werk te zetten.

## Hoe ver kisten en daken boven hun grond uitsteken, in pixels zonder zoom.
const SUPPLY_HEIGHT: int = 32
const DEPOT_HEIGHT: int = 64
const STEP: int = 8


## Een `SupplyPoint`, een eigen `Building` dat voorraden aanneemt, of null.
static func pick(map: MapData, point: Vector2) -> RefCounted:
	# Muren en kisten steken omhoog, dus kijk ook lager in beeld.
	for height: int in range(0, DEPOT_HEIGHT + 1, STEP):
		var cell: Vector2i = IsoMath.screen_to_ground_id(point + Vector2(0.0, height))
		var occupant: RefCounted = map.get_occupant(cell)
		if occupant is SupplyPoint and height <= SUPPLY_HEIGHT:
			return occupant
		var building: Building = occupant as Building
		if building != null and is_own_depot(building):
			return building
		if height == 0 and occupant != null:
			return null # De speler wijst iets anders aan.
	return null


static func is_own_depot(building: Building) -> bool:
	return building.type.accepts_supplies and building.team == Entity.Team.PLAYER
