class_name CellInfoLabel
extends Label
## Debuginformatie over de cel onder de muis.


func show_cell(map: MapData, cell: Vector2i) -> void:
	text = describe(map, cell)


static func describe(map: MapData, cell: Vector2i) -> String:
	if not map.is_in_bounds(cell):
		return "Buiten de kaart"
	var obstacle: Obstacle = map.get_obstacle(cell)
	var content: String = map.get_terrain(cell).display_name
	if obstacle != null:
		content = obstacle.type.display_name
	var access: String = "begaanbaar" if map.is_walkable(cell) else "geblokkeerd"
	return "Cel %d, %d\n%s, %s" % [cell.x, cell.y, content, access]
