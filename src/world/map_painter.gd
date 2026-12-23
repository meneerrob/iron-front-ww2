class_name MapPainter
extends RefCounted
## Hulpfuncties voor het samenstellen van kaarten.


static func fill_disc(
	map: MapData, center: Vector2i, radius: int, id: TerrainCatalog.Id
) -> void:
	for cell: Vector2i in MapData.cells_in(Rect2i(center, Vector2i.ONE).grow(radius)):
		if (cell - center).length_squared() <= radius * radius:
			map.set_terrain(cell, id)


## Verspreide bomen rond een punt, alleen op gras. Dezelfde seed geeft steeds
## hetzelfde bos.
static func create_forest(
	map: MapData, center: Vector2i, radius: int, density: float, types: Array[ObstacleType]
) -> Array[Obstacle]:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = center.x * 1000 + center.y
	var trees: Array[Obstacle] = []
	for cell: Vector2i in MapData.cells_in(Rect2i(center, Vector2i.ONE).grow(radius)):
		var chance: float = density * (1.2 - Vector2(cell - center).length() / radius)
		var type: ObstacleType = types[random.randi_range(0, types.size() - 1)]
		if random.randf() > chance or not map.is_in_bounds(cell):
			continue
		if map.get_terrain_id(cell) == TerrainCatalog.Id.GRASS:
			trees.append(Obstacle.new(type, cell))
	return trees
