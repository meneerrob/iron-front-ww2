class_name DepthStrips
extends RefCounted
## Verdeelt een object over verticale stroken met elk een eigen diepte.
##
## Eén dieptepunt is voor een langwerpig object niet genoeg: een unit kan voor
## het ene uiteinde staan en achter het andere. Een strook is een halve cel
## breed op het scherm. Posities zijn ten opzichte van de achterste hoek van de
## voetafdruk.


static func count(footprint: Vector2i) -> int:
	return footprint.x + footprint.y


## Linkerkant van een strook, in schermpixels.
static func left_edge(footprint: Vector2i, strip: int) -> float:
	return (strip - footprint.y) * IsoMath.HALF_TILE.x


## Hoogte op het scherm waarop de strook sorteert: het midden van het stuk
## voetafdruk dat in deze strook ligt.
static func sort_y(footprint: Vector2i, strip: int) -> float:
	# Binnen een strook is x - y constant; y loopt van de achter- naar de voorkant.
	var difference: float = strip - footprint.y + 0.5
	var back: float = maxf(0.0, -difference)
	var front: float = minf(footprint.y, footprint.x - difference)
	return (back + front + difference) * IsoMath.HALF_TILE.y
