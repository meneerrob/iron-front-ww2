class_name Facing
extends RefCounted
## Kijkrichtingen. Richting 0 is de x-as van de celruimte; daarna met de klok
## mee op het scherm. Sprite sheets gebruiken dezelfde volgorde.


static func to_index(cell_direction: Vector2, direction_count: int) -> int:
	var step: float = TAU / direction_count
	return posmod(roundi(cell_direction.angle() / step), direction_count)
