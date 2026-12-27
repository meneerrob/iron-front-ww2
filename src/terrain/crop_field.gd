class_name CropField
extends Node
## Rechtopstaand graan op de akkers. Per halve rij cellen één MultiMesh die op diepte
## meesorteert, zodat troepen er tot hun middel in staan. Wie erdoorheen gaat, trapt
## het plat; in de herfst staan er stoppels. Alleen beeld: het houdt niemand tegen en
## wordt niet opgeslagen.

const TEXTURE: Texture2D = preload("res://assets/sprites/crops.png")
const SHADER: Shader = preload("res://src/terrain/crops.gdshader")
## Maat en voet van één pol, zie tools/art/crops.py.
const FRAME_SIZE: Vector2 = Vector2(72, 48)
const ANCHOR: Vector2 = Vector2(36, 36)
const STANDING_FRAMES: int = 5
const FLAT_FRAMES: int = 3
## Zoveel pollen naast elkaar op een cel.
const PER_SIDE: int = 3
const BANDS_PER_ROW: float = 2.0
## Lengte van een stuk rij op een kaart met heuvels, in cellen.
const BAND_PIECE: float = 2.0
## Vanaf zoveel graan in de grondverf staat er een pol.
const RIPE: float = 0.6
## Afstand waarna een unit opnieuw graan vertrapt.
const STEP: float = 0.2
const SOLDIER_WIDTH: float = 0.17
const VEHICLE_WIDTH: float = 0.46
const SEED: int = 1944

var _tufts: Dictionary[Vector2i, Array] = {}
var _last_position: Dictionary[Unit, Vector2] = {}
var _random: RandomNumberGenerator = RandomNumberGenerator.new()


## Paint bevat de lagen grondverf van de kaart, of niets.
func setup(map: MapData, paint: Array[Texture2D], layer: Node2D) -> void:
	_random.seed = SEED
	var fields: Image = (
		TerrainLayer.create_field_map(map) if paint.is_empty() else paint[1]
	).get_image()
	var lanes: Image = null if paint.is_empty() else paint[2].get_image()
	for image: Image in [fields, lanes]:
		if image != null and image.is_compressed():
			image.decompress()
	var bands: Dictionary[Vector2i, Array] = {}
	for cell: Vector2i in MapData.cells_in(Rect2i(Vector2i.ZERO, map.size)):
		if map.get_occupant(cell) != null:
			continue
		for i: int in range(PER_SIDE * PER_SIDE):
			var tuft: Tuft = _create_tuft(cell, i)
			if is_ripe(fields, lanes, map.size, tuft.at):
				bands.get_or_add(_get_band(tuft.at), []).append(tuft)
				_tufts.get_or_add(cell, []).append(tuft)
	var shared: ShaderMaterial = ShaderMaterial.new()
	shared.shader = SHADER
	for band: Vector2i in bands:
		layer.add_child(_create_band(band.y, bands[band], shared))


## Of er op deze plek graan staat; de sporen van de wagen blijven vrij.
static func is_ripe(fields: Image, lanes: Image, map_size: Vector2i, at: Vector2) -> bool:
	if _sample(fields, map_size, at).r < RIPE:
		return false
	if lanes == null:
		return true
	# Zelfde berekening als in terrain.gdshader.
	var turn: float = _sample(lanes, map_size, at).g * PI
	var across: float = at.dot(Vector2(-sin(turn), cos(turn)))
	var tram: float = absf(fposmod(across / 3.4, 1.0) - 0.5) * 3.4
	return absf(tram - 0.24) > 0.08


## Vertrapt het graan onder units die zijn verplaatst.
func update(units: Array[Unit]) -> void:
	if _tufts.is_empty():
		return
	for unit: Unit in units:
		var last: Vector2 = _last_position.get(unit, Vector2.INF)
		if last.distance_squared_to(unit.position) >= STEP * STEP:
			_last_position[unit] = unit.position
			trample(unit.position, VEHICLE_WIDTH if unit.type.is_vehicle() else SOLDIER_WIDTH)


func remove(unit: Unit) -> void:
	_last_position.erase(unit)


## Alles binnen de straal gaat plat, in cellen.
func trample(center: Vector2, radius: float) -> void:
	var from: Vector2i = Vector2i((center - Vector2.ONE * radius).round())
	var to: Vector2i = Vector2i((center + Vector2.ONE * radius).round())
	for cell: Vector2i in MapData.cells_in(Rect2i(from, to - from + Vector2i.ONE)):
		for tuft: Tuft in _tufts.get(cell, []):
			if not tuft.is_flat and tuft.at.distance_squared_to(center) <= radius * radius:
				tuft.is_flat = true
				tuft.frame = STANDING_FRAMES + _random.randi() % FLAT_FRAMES
				_show(tuft)


## Haalt het graan weg waar een gebouw komt.
func clear(area: Rect2i) -> void:
	for cell: Vector2i in MapData.cells_in(area):
		for tuft: Tuft in _tufts.get(cell, []):
			tuft.size = 0.0
			_show(tuft)
		_tufts.erase(cell)


func count_standing(cell: Vector2i) -> int:
	return _tufts.get(cell, []).filter(func(tuft: Tuft) -> bool: return not tuft.is_flat).size()


func _create_tuft(cell: Vector2i, index: int) -> Tuft:
	var tuft: Tuft = Tuft.new()
	var spot: Vector2 = Vector2(index % PER_SIDE, index / PER_SIDE) + Vector2.ONE * 0.5
	var stray: Vector2 = Vector2(_random.randf_range(-0.09, 0.09), _random.randf_range(-0.09, 0.09))
	tuft.at = Vector2(cell) + spot / PER_SIDE - Vector2.ONE * 0.5 + stray
	tuft.frame = _random.randi() % STANDING_FRAMES
	tuft.size = _random.randf_range(0.92, 1.14)
	tuft.is_flipped = _random.randf() < 0.5
	return tuft


## Op een helling ligt niet de hele rij even hoog; daar bestaat hij uit korte stukken die elk
## op hun eigen hoogte sorteren.
static func _get_band(at: Vector2) -> Vector2i:
	var piece: int = 0 if IsoMath.relief == null else floori((at.x - at.y) / BAND_PIECE)
	return Vector2i(piece, floori((at.x + at.y) * BANDS_PER_ROW))


func _create_band(band: int, tufts: Array, shared: ShaderMaterial) -> MultiMeshInstance2D:
	# Van achter naar voren, want binnen een MultiMesh telt de volgorde.
	tufts.sort_custom(func(a: Tuft, b: Tuft) -> bool: return a.at.x + a.at.y < b.at.x + b.at.y)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	var mesh: MultiMesh = MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_2D
	mesh.use_custom_data = true
	mesh.mesh = quad
	mesh.instance_count = tufts.size()
	var view: MultiMeshInstance2D = MultiMeshInstance2D.new()
	view.multimesh = mesh
	view.texture = Season.dress(TEXTURE)
	view.material = shared
	view.position.y = (band + 0.5) / BANDS_PER_ROW * IsoMath.HALF_TILE.y
	if IsoMath.relief != null:
		var middle: Tuft = tufts[tufts.size() / 2]
		view.position.y += (IsoMath.ground_to_screen(middle.at) - IsoMath.cell_to_screen(middle.at)).y
	for i: int in range(tufts.size()):
		var tuft: Tuft = tufts[i]
		tuft.mesh = mesh
		tuft.index = i
		tuft.offset = IsoMath.ground_to_screen(tuft.at) - view.position
		_show(tuft)
	return view


func _show(tuft: Tuft) -> void:
	var size: Vector2 = FRAME_SIZE * tuft.size
	var middle: Vector2 = tuft.offset + (FRAME_SIZE * 0.5 - ANCHOR) * tuft.size
	tuft.mesh.set_instance_transform_2d(
		tuft.index,
		Transform2D(Vector2(-size.x if tuft.is_flipped else size.x, 0.0), Vector2(0.0, size.y), middle)
	)
	# Stoppels zijn te kort voor de wind en voor donker tussen de halmen.
	var is_waving: bool = not tuft.is_flat and not Season.is_autumn()
	tuft.mesh.set_instance_custom_data(
		tuft.index, Color(tuft.frame, 1.0 if is_waving else 0.0, tuft.at.x, tuft.at.y)
	)


static func _sample(image: Image, map_size: Vector2i, at: Vector2) -> Color:
	var place: Vector2 = (at + Vector2.ONE * 0.5) / Vector2(map_size) * Vector2(image.get_size())
	return image.get_pixelv(Vector2i(place).clamp(Vector2i.ZERO, image.get_size() - Vector2i.ONE))


class Tuft:
	extends RefCounted

	var at: Vector2
	var offset: Vector2
	var frame: int
	var size: float = 1.0
	var is_flipped: bool = false
	var is_flat: bool = false
	var mesh: MultiMesh
	var index: int
