class_name CellInfoLabel
extends Label
## Debuginformatie over de cel onder de muis.


func show_cell(map: MapData, cell: Vector2i) -> void:
	text = describe(map, cell)


static func describe(map: MapData, cell: Vector2i) -> String:
	if not map.is_in_bounds(cell):
		return "Buiten de kaart"
	var terrain: TerrainType = map.get_terrain(cell)
	var access: String = "begaanbaar" if terrain.walkable else "geblokkeerd"
	return "Cel %d, %d\n%s, %s" % [cell.x, cell.y, terrain.display_name, access]
