class_name TerrainLayer
extends TileMapLayer
## Tekent het terrein van een MapData. De tegels bepalen alleen waar grond ligt;
## terrain.gdshader kleurt ze en laat terreinsoorten in elkaar overlopen.

const ATLAS_SOURCE_ID: int = 0
## Zo sterk golft water op een kaart met alleen meertjes.
const CALM_WAVES: float = 0.25
const SAND_NEIGHBOURS: Array[TerrainCatalog.Id] = [
	TerrainCatalog.Id.WATER, TerrainCatalog.Id.ROAD, TerrainCatalog.Id.DIRT, TerrainCatalog.Id.CLIFF,
]


## Paint bevat de vier of vijf lagen grondverf van de kaart, of niets.
func show_map(
	map: MapData, paint: Array[Texture2D] = [], has_calm_water: bool = false
) -> void:
	# Godot legt de hoek van cel (0, 0) op de oorsprong; wij het midden.
	position = -IsoMath.HALF_TILE
	clear()
	for cell: Vector2i in MapData.cells_in(Rect2i(Vector2i.ZERO, map.size)):
		set_cell(cell, ATLAS_SOURCE_ID, Vector2i.ZERO)
	var shader_material: ShaderMaterial = material as ShaderMaterial
	if shader_material == null:
		return
	var layers: Array[Texture2D] = paint
	if layers.is_empty():
		layers = [create_terrain_map(map), create_field_map(map), create_lane_map(map), create_path_map()]
	shader_material.set_shader_parameter("map_size", Vector2(map.size))
	shader_material.set_shader_parameter("waves", CALM_WAVES if has_calm_water else 1.0)
	shader_material.set_shader_parameter("snow", 1.0 if Season.is_winter() else 0.0)
	shader_material.set_shader_parameter("autumn", 1.0 if Season.is_autumn() else 0.0)
	shader_material.set_shader_parameter("is_painted", not paint.is_empty())
	shader_material.set_shader_parameter("paint_a", layers[0])
	shader_material.set_shader_parameter("paint_b", layers[1])
	shader_material.set_shader_parameter("paint_c", layers[2])
	shader_material.set_shader_parameter("paint_d", layers[3])
	shader_material.set_shader_parameter("has_wilds", layers.size() > 4)
	if layers.size() > 4:
		shader_material.set_shader_parameter("paint_e", layers[4])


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
		# De rails zijn sprites, op een strook aarde.
		TerrainCatalog.Id.RAIL: Color(1, 0, 0, 0),
		# Deze staan alleen op kaarten met een vijfde laag verf.
		TerrainCatalog.Id.SHALLOW: Color(0, 0, 0, 0),
		TerrainCatalog.Id.MUD: Color(1, 0, 0, 0),
		TerrainCatalog.Id.HEATH: Color(0, 0, 0, 0),
		TerrainCatalog.Id.TRENCH: Color(1, 0, 0, 0),
	}
	var image: Image = Image.create_empty(map.size.x, map.size.y, false, Image.FORMAT_RGBA8)
	for cell: Vector2i in MapData.cells_in(Rect2i(Vector2i.ZERO, map.size)):
		image.set_pixelv(cell, colors[map.get_terrain_id(cell)])
	return ImageTexture.create_from_image(image)


## Per cel graan in rood, ploegland in groen en strand in blauw. Zand loopt door
## onder de cellen ernaast, anders komt er een rand gras langs water en weg.
static func create_field_map(map: MapData) -> ImageTexture:
	var image: Image = Image.create_empty(map.size.x, map.size.y, false, Image.FORMAT_RGBA8)
	for cell: Vector2i in MapData.cells_in(Rect2i(Vector2i.ZERO, map.size)):
		var id: TerrainCatalog.Id = map.get_terrain_id(cell)
		if id == TerrainCatalog.Id.WHEAT:
			image.set_pixelv(cell, Color(1, 0, 0, 0))
		elif id == TerrainCatalog.Id.PLOUGHED:
			image.set_pixelv(cell, Color(0, 1, 0, 0))
		elif id == TerrainCatalog.Id.SAND or (id in SAND_NEIGHBOURS and _is_by_sand(map, cell)):
			image.set_pixelv(cell, Color(0, 0, 1, 0))
	return ImageTexture.create_from_image(image)


## Zonder grondverf zijn er geen karrensporen, voren in een andere richting of
## schaduwen: rood staat voor ver van het midden van een weg. Alfa is bosgrond.
static func create_lane_map(_map: MapData) -> ImageTexture:
	var image: Image = Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	image.fill(Color(1, 0, 0, 0))
	return ImageTexture.create_from_image(image)


## Zonder grondverf zijn er ook geen paadjes.
static func create_path_map() -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGB8))


static func _is_by_sand(map: MapData, cell: Vector2i) -> bool:
	return MapData.cells_in(Rect2i(cell - Vector2i.ONE, Vector2i.ONE * 3)).any(
		func(near: Vector2i) -> bool:
			return map.is_in_bounds(near) and map.get_terrain_id(near) == TerrainCatalog.Id.SAND
	)
