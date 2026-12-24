class_name TerrainLayer
extends TileMapLayer
## Tekent het terrein van een MapData. De tegels bepalen alleen waar grond ligt;
## terrain.gdshader kleurt ze en laat terreinsoorten in elkaar overlopen.

const ATLAS_SOURCE_ID: int = 0
## Vanaf deze lengte telt een rij wegcellen als doorgaande weg.
const MIN_ROAD_LENGTH: int = 5
const SAND_NEIGHBOURS: Array[TerrainCatalog.Id] = [
	TerrainCatalog.Id.WATER, TerrainCatalog.Id.ROAD, TerrainCatalog.Id.DIRT, TerrainCatalog.Id.CLIFF,
]


func show_map(map: MapData) -> void:
	# Godot legt de hoek van cel (0, 0) op de oorsprong; wij het midden.
	position = -IsoMath.HALF_TILE
	clear()
	for cell: Vector2i in MapData.cells_in(Rect2i(Vector2i.ZERO, map.size)):
		set_cell(cell, ATLAS_SOURCE_ID, Vector2i.ZERO)
	var shader_material: ShaderMaterial = material as ShaderMaterial
	if shader_material != null:
		shader_material.set_shader_parameter("map_size", Vector2(map.size))
		shader_material.set_shader_parameter("terrain_map", create_terrain_map(map))
		shader_material.set_shader_parameter("road_map", create_road_map(map))
		shader_material.set_shader_parameter("field_map", create_field_map(map))


## Per cel de terreinsoort: aarde, weg, water en klif in rood, groen, blauw en alfa.
static func create_terrain_map(map: MapData) -> ImageTexture:
	var colors: Dictionary[TerrainCatalog.Id, Color] = {
		TerrainCatalog.Id.GRASS: Color(0, 0, 0, 0),
		TerrainCatalog.Id.DIRT: Color(1, 0, 0, 0),
		TerrainCatalog.Id.ROAD: Color(0, 1, 0, 0),
		TerrainCatalog.Id.WATER: Color(0, 0, 1, 0),
		TerrainCatalog.Id.CLIFF: Color(0, 0, 0, 1),
		# De brug zelf is een sprite; eronder stroomt water.
		TerrainCatalog.Id.BRIDGE: Color(0, 0, 1, 0),
		# Akkers staan in een eigen kaart; hieronder ligt gras.
		TerrainCatalog.Id.WHEAT: Color(0, 0, 0, 0),
		TerrainCatalog.Id.PLOUGHED: Color(0, 0, 0, 0),
		TerrainCatalog.Id.SAND: Color(0, 0, 0, 0),
	}
	var image: Image = Image.create_empty(map.size.x, map.size.y, false, Image.FORMAT_RGBA8)
	for cell: Vector2i in MapData.cells_in(Rect2i(Vector2i.ZERO, map.size)):
		image.set_pixelv(cell, colors[map.get_terrain_id(cell)])
	return ImageTexture.create_from_image(image)


## Per cel graan in rood, ploegland in groen en strand in blauw. Zand loopt door
## onder de cellen ernaast, anders komt er een rand gras langs water en weg.
static func create_field_map(map: MapData) -> ImageTexture:
	var image: Image = Image.create_empty(map.size.x, map.size.y, false, Image.FORMAT_RGB8)
	for cell: Vector2i in MapData.cells_in(Rect2i(Vector2i.ZERO, map.size)):
		var id: TerrainCatalog.Id = map.get_terrain_id(cell)
		if id == TerrainCatalog.Id.WHEAT:
			image.set_pixelv(cell, Color(1, 0, 0))
		elif id == TerrainCatalog.Id.PLOUGHED:
			image.set_pixelv(cell, Color(0, 1, 0))
		elif id == TerrainCatalog.Id.SAND or (id in SAND_NEIGHBOURS and _is_by_sand(map, cell)):
			image.set_pixelv(cell, Color(0, 0, 1))
	return ImageTexture.create_from_image(image)


## Per wegcel of de weg langs x of y loopt en waar het midden ligt, voor de
## karrensporen. Kruisingen krijgen geen sporen.
static func create_road_map(map: MapData) -> ImageTexture:
	var image: Image = Image.create_empty(map.size.x, map.size.y, false, Image.FORMAT_RGBA8)
	for cell: Vector2i in MapData.cells_in(Rect2i(Vector2i.ZERO, map.size)):
		if not _is_road(map, cell):
			continue
		var along_x: Vector2i = _get_run(map, cell, Vector2i.RIGHT)
		var along_y: Vector2i = _get_run(map, cell, Vector2i.DOWN)
		var is_x: bool = along_x.y - along_x.x >= MIN_ROAD_LENGTH
		var is_y: bool = along_y.y - along_y.x >= MIN_ROAD_LENGTH
		if is_x != is_y:
			var across: Vector2i = along_y if is_x else along_x
			# De som van begin en eind is twee keer het midden.
			var center: float = (across.x + across.y) / 255.0
			image.set_pixelv(cell, Color(1.0 if is_x else 0.0, 0.0 if is_x else 1.0, center, 1.0))
	return ImageTexture.create_from_image(image)


static func _is_by_sand(map: MapData, cell: Vector2i) -> bool:
	return MapData.cells_in(Rect2i(cell - Vector2i.ONE, Vector2i.ONE * 3)).any(
		func(near: Vector2i) -> bool:
			return map.is_in_bounds(near) and map.get_terrain_id(near) == TerrainCatalog.Id.SAND
	)


static func _is_road(map: MapData, cell: Vector2i) -> bool:
	return map.is_in_bounds(cell) and map.get_terrain_id(cell) in [
		TerrainCatalog.Id.ROAD, TerrainCatalog.Id.BRIDGE
	]


## Eerste en laatste coördinaat van de aaneengesloten weg in één richting.
static func _get_run(map: MapData, cell: Vector2i, step: Vector2i) -> Vector2i:
	var first: Vector2i = cell
	var last: Vector2i = cell
	while _is_road(map, first - step):
		first -= step
	while _is_road(map, last + step):
		last += step
	return Vector2i(first.x, last.x) if step.x != 0 else Vector2i(first.y, last.y)
