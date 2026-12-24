class_name CameraMath
extends RefCounted
## Rekenwerk van de camera, los van Godot-nodes zodat het testbaar is.

## Vanaf zoveel keer de kleinste zoom komen de wolken in beeld.
const CLOUD_RANGE: float = 1.4


## Houdt het midden van het beeld op de kaart. Begrenzen gebeurt in celruimte,
## zodat de camera de schuine kaartranden volgt.
static func clamp_to_map(point: Vector2, map_size: Vector2i) -> Vector2:
	var cell: Vector2 = IsoMath.screen_to_cell(point)
	var last_cell: Vector2 = Vector2(map_size - Vector2i.ONE)
	return IsoMath.cell_to_screen(cell.clamp(Vector2.ZERO, last_cell))


## Richting waarin de camera beweegt als de muis tegen de schermrand ligt.
static func edge_direction(mouse: Vector2, view_size: Vector2, margin: float) -> Vector2:
	var direction: Vector2 = Vector2.ZERO
	if mouse.x < margin:
		direction.x = -1.0
	elif mouse.x >= view_size.x - margin:
		direction.x = 1.0
	if mouse.y < margin:
		direction.y = -1.0
	elif mouse.y >= view_size.y - margin:
		direction.y = 1.0
	return direction


## Nieuwe camerapositie bij zoomen, zodat het punt onder de muis blijft liggen.
## De offset is de afstand van het midden van het beeld tot de muis.
static func zoom_around(
	camera: Vector2, offset: Vector2, old_zoom: float, new_zoom: float
) -> Vector2:
	return camera + offset / old_zoom - offset / new_zoom


## Hoe ver de camera boven de wolken hangt: 0 tot vlak voor het uiterste, 1 helemaal uitgezoomd.
static func cloud_height(zoom: float, min_zoom: float) -> float:
	return 1.0 - smoothstep(min_zoom, min_zoom * CLOUD_RANGE, zoom)


## Gewicht voor vloeiend bewegen dat bij elke framerate hetzelfde aanvoelt.
static func smoothing_weight(sharpness: float, delta: float) -> float:
	return 1.0 - exp(-sharpness * delta)
