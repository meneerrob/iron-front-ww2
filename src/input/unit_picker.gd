class_name UnitPicker
extends RefCounted
## Zoekt units op basis van een plek of kader in de wereld, in schermpixels
## zonder zoom.


## De voorste unit waarvan het zichtbare lichaam op dit punt ligt, of null.
static func pick(units: Array[Unit], point: Vector2) -> Unit:
	var best: Unit = null
	var best_y: float = -INF
	for unit: Unit in units:
		var y: float = IsoMath.ground_to_screen(unit.position).y
		if y > best_y and body_rect(unit).has_point(point):
			best = unit
			best_y = y
	return best


## Units waarvan het midden van het lichaam binnen het kader ligt.
static func pick_in_rect(units: Array[Unit], rect: Rect2) -> Array[Unit]:
	return units.filter(
		func(unit: Unit) -> bool: return rect.has_point(body_rect(unit).get_center())
	)


static func pick_same_type(units: Array[Unit], type: UnitType, visible: Rect2) -> Array[Unit]:
	return pick_in_rect(units, visible).filter(
		func(unit: Unit) -> bool: return unit.type == type
	)


static func body_rect(unit: Unit) -> Rect2:
	var rect: Rect2 = unit.type.body_rect
	rect.position += IsoMath.ground_to_screen(unit.position)
	return rect
