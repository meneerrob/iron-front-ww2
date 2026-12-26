class_name Outskirts
extends Node2D
## Laat het landschap buiten de kaart doorlopen: een spiegelbeeld van de rand dat in
## de nevel verdwijnt. Alleen beeld; de speelbare kaart verandert er niet door.

## Zover loopt de grond door, in cellen. Gelijk aan REACH in terrain.gdshader.
const REACH: float = 26.0
## Verder weg staan er geen bomen meer; die zijn dan toch al vervaagd.
const SCENERY_REACH: int = 17
## Tot zover van de rand is alles nog helemaal te zien.
const CLEAR: float = 3.0
## Ruim genoeg voor het beeld als de camera helemaal uitgezoomd in een hoek staat.
const HAZE_REACH: float = 140.0
const HAZE_LIGHT: float = 0.42
## Langs zee wordt alleen een smalle strook water gespiegeld.
const SEA_MIRROR: float = 5.0
const LAND_MIRROR: float = 1000.0
## Volgorde: links, boven, rechts en onder.
const SIDES: int = 4

var _map_size: Vector2i
var _is_sea: Array[bool] = []


func setup(map: MapData, ground: ShaderMaterial, mood: Mood) -> void:
	_map_size = map.size
	var mirror: Vector4 = Vector4.ONE * LAND_MIRROR
	_is_sea.clear()
	for side: int in range(SIDES):
		_is_sea.append(is_sea(map, side))
		if _is_sea[side]:
			mirror[side] = SEA_MIRROR
	ground.set_shader_parameter("mirror", mirror)
	var haze: Color = get_haze(mood)
	ground.set_shader_parameter("haze", haze)
	var first: Vector2 = Vector2.ONE * -0.5
	var last: Vector2 = Vector2(_map_size) + first
	_add_area(first - Vector2.ONE * HAZE_REACH, last + Vector2.ONE * HAZE_REACH, null, haze)
	# Vier stroken om de kaart heen, zodat er onder de kaart niets dubbel getekend wordt.
	var near: Vector2 = first - Vector2.ONE * REACH
	var far: Vector2 = last + Vector2.ONE * REACH
	_add_area(near, Vector2(far.x, first.y), ground)
	_add_area(Vector2(near.x, last.y), far, ground)
	_add_area(Vector2(near.x, first.y), Vector2(first.x, last.y), ground)
	_add_area(Vector2(last.x, first.y), Vector2(far.x, last.y), ground)


static func get_haze(mood: Mood) -> Color:
	var haze: Color = mood.fog_color * HAZE_LIGHT
	haze.a = 1.0
	return haze


## Spiegelt bomen, hagen, heuvels en rails over de rand. Huizen en de
## kasteelmuur niet: een tweede kerk zou opvallen.
func add_scenery(obstacles: Array[Obstacle], layer: ObjectLayer) -> void:
	for obstacle: Obstacle in obstacles:
		var type: ObstacleType = obstacle.type
		if type.is_landmark or type.rotor_texture != null or (type.damaged_texture != null and not type.is_forest):
			continue
		for cell: Vector2i in get_reflections(obstacle.get_area(), _map_size):
			if _is_at_sea(cell):
				continue
			var copy: Obstacle = Obstacle.new(type, cell)
			layer.add_backdrop(copy, get_visibility(copy.get_area(), _map_size))


## Of meer dan de helft van een kaartrand uit water bestaat.
static func is_sea(map: MapData, side: int) -> bool:
	var length: int = map.size.y if side % 2 == 0 else map.size.x
	var wet: int = 0
	for i: int in range(length):
		var cell: Vector2i = Vector2i(0, i) if side % 2 == 0 else Vector2i(i, 0)
		if side == 2:
			cell.x = map.size.x - 1
		elif side == 3:
			cell.y = map.size.y - 1
		if map.get_terrain_id(cell) == TerrainCatalog.Id.WATER:
			wet += 1
	return wet * 2 > length


## De plekken buiten de kaart waar een gebied in het spiegelbeeld ligt.
static func get_reflections(area: Rect2i, map_size: Vector2i) -> Array[Vector2i]:
	var columns: Array[int] = _reflect(area.position.x, area.size.x, map_size.x)
	var rows: Array[int] = _reflect(area.position.y, area.size.y, map_size.y)
	var cells: Array[Vector2i] = []
	for x: int in columns:
		for y: int in rows:
			var cell: Vector2i = Vector2i(x, y)
			if cell != area.position:
				cells.append(cell)
	return cells


## Van 1 vlak bij de kaart tot 0 in de nevel.
static func get_visibility(area: Rect2i, map_size: Vector2i) -> float:
	var middle: Vector2 = Vector2(area.position) + Vector2(area.size - Vector2i.ONE) * 0.5
	var beyond: Vector2 = (middle - Vector2(map_size - Vector2i.ONE)).max(-middle)
	return 1.0 - smoothstep(CLEAR, SCENERY_REACH, maxf(beyond.x, beyond.y))


## De plek zelf en zijn spiegelbeelden die dicht genoeg bij de rand liggen.
static func _reflect(at: int, length: int, size: int) -> Array[int]:
	var places: Array[int] = [at]
	if at + length <= SCENERY_REACH:
		places.append(-at - length)
	if size - at <= SCENERY_REACH:
		places.append(2 * size - at - length)
	return places


func _is_at_sea(cell: Vector2i) -> bool:
	return (
		(_is_sea[0] and cell.x < 0) or (_is_sea[1] and cell.y < 0)
		or (_is_sea[2] and cell.x >= _map_size.x) or (_is_sea[3] and cell.y >= _map_size.y)
	)


func _add_area(from: Vector2, to: Vector2, ground: ShaderMaterial, tint: Color = Color.WHITE) -> void:
	var area: Polygon2D = Polygon2D.new()
	area.polygon = [
		IsoMath.cell_to_screen(from), IsoMath.cell_to_screen(Vector2(to.x, from.y)),
		IsoMath.cell_to_screen(to), IsoMath.cell_to_screen(Vector2(from.x, to.y)),
	]
	area.color = tint
	area.material = ground
	add_child(area)
