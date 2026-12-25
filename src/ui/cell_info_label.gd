class_name CellInfoLabel
extends Label
## Debuginformatie over de cel onder de muis.


func show_cell(map: MapData, cell: Vector2i) -> void:
	text = describe(map, cell)


static func describe(map: MapData, cell: Vector2i) -> String:
	if not map.is_in_bounds(cell):
		return "Buiten de kaart"
	var occupant: RefCounted = map.get_occupant(cell)
	var content: String = map.get_terrain(cell).display_name
	if occupant is Obstacle:
		content = (occupant as Obstacle).type.display_name
	elif occupant is Building:
		content = (occupant as Building).type.display_name
	elif occupant is SupplyPoint:
		content = "Voorraad (%d)" % (occupant as SupplyPoint).amount
	elif occupant is Train:
		content = "Spoor, afgesloten voor een trein"
	var access: String = "begaanbaar" if map.is_walkable(cell) else "geblokkeerd"
	return "Cel %d, %d\n%s, %s" % [cell.x, cell.y, content, access]
