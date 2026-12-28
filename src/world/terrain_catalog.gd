class_name TerrainCatalog
extends Resource
## Alle terreinsoorten. De volgorde in de lijst volgt Id.

enum Id {
	GRASS, DIRT, ROAD, WATER, CLIFF, BRIDGE, WHEAT, PLOUGHED, SAND, RAIL, SHALLOW, MUD, HEATH, TRENCH
}

@export var types: Array[TerrainType] = []


func get_type(id: Id) -> TerrainType:
	return types[id]
