class_name IsoMath
extends RefCounted
## Enige plek waar celruimte en schermruimte in elkaar worden omgerekend.
## Zie docs/grid-system.md.

const TILE_SIZE: Vector2i = Vector2i(128, 64)
const HALF_TILE: Vector2 = Vector2(64.0, 32.0)

## Heuvels van de kaart die nu in beeld is, of null als hij vlak is. Zet dit bij het laden.
static var relief: Relief = null


## Midden van een cel op het scherm. Gebroken celposities zijn toegestaan.
static func cell_to_screen(cell: Vector2) -> Vector2:
	return Vector2(cell.x - cell.y, cell.x + cell.y) * HALF_TILE


## Exacte, mogelijk gebroken positie in celruimte.
static func screen_to_cell(point: Vector2) -> Vector2:
	var scaled: Vector2 = point / HALF_TILE
	return Vector2(scaled.x + scaled.y, scaled.y - scaled.x) * 0.5


## Waar een plek op de kaart te zien is, dus op een heuvel hoger. Voor afstanden en richtingen
## is cell_to_screen.
static func ground_to_screen(cell: Vector2) -> Vector2:
	var at: Vector2 = cell_to_screen(cell)
	if relief != null:
		at.y -= relief.get_height(cell) * Relief.PIXELS_PER_HEIGHT
	return at


## De plek op de grond die op dit punt van het scherm te zien is.
static func screen_to_ground(point: Vector2) -> Vector2:
	return screen_to_cell(point if relief == null else relief.flatten(point))


static func screen_to_ground_id(point: Vector2) -> Vector2i:
	return Vector2i((screen_to_ground(point) + Vector2(0.5, 0.5)).floor())


## Hoe een sprite op deze plek meekantelt met de helling.
static func get_tilt(cell: Vector2) -> Transform2D:
	return Transform2D.IDENTITY if relief == null else Relief.get_tilt(relief.get_slope(cell))


## De cel waar een punt op het scherm in valt.
static func screen_to_cell_id(point: Vector2) -> Vector2i:
	return Vector2i((screen_to_cell(point) + Vector2(0.5, 0.5)).floor())


## Hoekpunten van een cel, met het midden van de cel als oorsprong.
static func cell_outline() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(0.0, -HALF_TILE.y),
		Vector2(HALF_TILE.x, 0.0),
		Vector2(0.0, HALF_TILE.y),
		Vector2(-HALF_TILE.x, 0.0),
	])
