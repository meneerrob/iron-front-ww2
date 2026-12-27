class_name GroundDetails
extends Node2D
## Strooit graspollen, bloemen en stenen over het terrein. Puur versiering.

const TEXTURE: Texture2D = preload("res://assets/sprites/details.png")
const FRAME_SIZE: Vector2 = Vector2(48, 36)
const ANCHOR: Vector2 = Vector2(20, 24)
const SEED: int = 1944
const GRASS_FRAMES: Array[int] = [0, 0, 0, 1, 1, 1, 2, 2, 3, 4, 5, 7]
const BARE_FRAMES: Array[int] = [2, 5, 6, 6]
## In de sneeuw steken alleen hier en daar een steen en een dorre pol uit.
const WINTER_SHARE: float = 0.16
const WINTER_FRAMES: Array[int] = [2, 5, 6, 6]
## In de herfst is er meer dor gras en bloeit er niets meer.
const AUTUMN_FRAMES: Array[int] = [0, 0, 1, 2, 2, 2, 2, 5]
const PER_CELL: float = 0.75

var _items: Array[Rect2] = []
var _frames: PackedInt32Array = PackedInt32Array()


func setup(map: MapData) -> void:
	_items.clear()
	_frames.clear()
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = SEED
	for cell: Vector2i in MapData.cells_in(Rect2i(Vector2i.ZERO, map.size)):
		var id: TerrainCatalog.Id = map.get_terrain_id(cell)
		var is_grass: bool = id == TerrainCatalog.Id.GRASS
		if random.randf() > (PER_CELL if is_grass else 0.3):
			continue
		if not is_grass and id != TerrainCatalog.Id.DIRT:
			continue
		if Season.is_winter() and random.randf() > WINTER_SHARE:
			continue
		var choices: Array[int] = GRASS_FRAMES if is_grass else BARE_FRAMES
		if Season.is_winter():
			choices = WINTER_FRAMES
		elif Season.is_autumn() and is_grass:
			choices = AUTUMN_FRAMES
		var offset: Vector2 = Vector2(random.randf_range(-0.4, 0.4), random.randf_range(-0.4, 0.4))
		var size: float = random.randf_range(0.75, 1.25)
		var at: Vector2 = IsoMath.ground_to_screen(Vector2(cell) + offset)
		_items.append(Rect2(at - ANCHOR * size, FRAME_SIZE * size))
		_frames.append(choices[random.randi_range(0, choices.size() - 1)])
	queue_redraw()


func _draw() -> void:
	var source_size: Vector2 = FRAME_SIZE / Art.SCALE
	for i: int in range(_items.size()):
		var source: Rect2 = Rect2(Vector2(_frames[i] * source_size.x, 0.0), source_size)
		draw_texture_rect_region(TEXTURE, _items[i], source)
