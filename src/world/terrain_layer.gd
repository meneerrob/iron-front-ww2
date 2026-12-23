class_name TerrainLayer
extends TileMapLayer
## Tekent het terrein van een MapData.

const ATLAS_SOURCE_ID: int = 0


func show_map(map: MapData) -> void:
	# Godot legt de hoek van cel (0, 0) op de oorsprong; wij het midden.
	position = -IsoMath.HALF_TILE
	clear()
	for y: int in range(map.size.y):
		for x: int in range(map.size.x):
			var cell: Vector2i = Vector2i(x, y)
			var terrain: TerrainType = map.get_terrain(cell)
			var atlas_cell: Vector2i = Vector2i(_variant(cell, terrain), terrain.atlas_row)
			set_cell(cell, ATLAS_SOURCE_ID, atlas_cell)


## Vaste keuze per cel, zodat de kaart er elke keer hetzelfde uitziet.
func _variant(cell: Vector2i, terrain: TerrainType) -> int:
	var mixed: int = (cell.x * 73856093) ^ (cell.y * 19349663)
	return posmod(mixed >> 4, terrain.variant_count)
