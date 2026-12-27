class_name HousePicker
extends RefCounted
## Zoekt het huis dat de speler aanwijst, ook als hij op de muur of het dak klikt.

const STEP: int = 16
## Deel van de hoogte van de afbeelding dat nog bij het huis hoort; daarboven is het lucht.
const SOLID_SHARE: float = 0.55


## Een huis dat bezet kan worden, of null.
static func pick(map: MapData, point: Vector2) -> Obstacle:
	for height: int in range(0, 145, STEP):
		var cell: Vector2i = IsoMath.screen_to_ground_id(point + Vector2(0.0, height))
		var occupant: RefCounted = map.get_occupant(cell)
		var house: Obstacle = occupant as Obstacle
		if house != null and house.type.garrison_size > 0:
			if house.type.anchor.y * SOLID_SHARE >= height:
				return house
		elif height == 0 and occupant != null:
			return null # De speler wijst iets anders aan.
	return null
