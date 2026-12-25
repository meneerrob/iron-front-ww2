class_name GroundProps
extends Node2D
## Riet langs het water, moestuinen bij huizen en vondsten in het bos. Puur
## versiering op de grond: alles staat vast per kaart en houdt niemand tegen.

const TEXTURE: Texture2D = preload("res://assets/sprites/ground_props.png")
const FRAME_SIZE: Vector2 = Vector2(104, 72)
const ANCHOR: Vector2 = Vector2(52, 40)
const SEED: int = 1942
## Frames in de volgorde van tools/art/ground.py.
const REEDS: Array[int] = [0, 1, 2, 0, 1, 2, 17, 18]
const LILIES: Array[int] = [3]
const VEGETABLES: Array[int] = [4, 5, 6, 7]
const FLOWERS: Array[int] = [8, 9, 10]
const MEADOW: Array[int] = [8, 9, 10, 9, 11, 11, 11, 12, 12, 16]
const WOODLAND: Array[int] = [13, 13, 14, 15, 15, 19, 19]
const REED_CHANCE: float = 0.62
const LILY_CHANCE: float = 0.1
const VEGETABLE_CHANCE: float = 0.11
const FLOWER_CHANCE: float = 0.14
const MEADOW_CHANCE: float = 0.07
const WOODLAND_CHANCE: float = 0.3
const NO_FRAMES: Array[int] = []

var _items: Array[Rect2] = []
var _frames: PackedInt32Array = PackedInt32Array()


func setup(map: MapData) -> void:
	_items.clear()
	_frames.clear()
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = SEED
	for cell: Vector2i in MapData.cells_in(Rect2i(Vector2i.ZERO, map.size)):
		var frames: Array[int] = choose(map, cell, random.randf())
		var pick: int = random.randi()
		var offset: Vector2 = Vector2(random.randf_range(-0.3, 0.3), random.randf_range(-0.3, 0.3))
		if not frames.is_empty():
			_add(frames[pick % frames.size()], Vector2(cell) + offset, random.randf_range(0.8, 1.1))
	queue_redraw()


## Welke frames op een cel passen; leeg als er niets komt. Chance ligt tussen 0 en 1.
static func choose(map: MapData, cell: Vector2i, chance: float) -> Array[int]:
	var id: TerrainCatalog.Id = map.get_terrain_id(cell)
	if id == TerrainCatalog.Id.WATER:
		var is_quiet: bool = _has_neighbour(map, cell, TerrainCatalog.Id.GRASS)
		return LILIES if is_quiet and chance < LILY_CHANCE else NO_FRAMES
	if id != TerrainCatalog.Id.GRASS:
		return NO_FRAMES
	if map.is_forest(cell):
		return WOODLAND if chance < WOODLAND_CHANCE else NO_FRAMES
	if map.get_occupant(cell) != null:
		return NO_FRAMES
	if _has_neighbour(map, cell, TerrainCatalog.Id.WATER):
		return REEDS if chance < REED_CHANCE else NO_FRAMES
	if _is_by_house(map, cell):
		if chance < VEGETABLE_CHANCE:
			return VEGETABLES
		return FLOWERS if chance < VEGETABLE_CHANCE + FLOWER_CHANCE else NO_FRAMES
	return MEADOW if chance < MEADOW_CHANCE else NO_FRAMES


static func _has_neighbour(map: MapData, cell: Vector2i, id: TerrainCatalog.Id) -> bool:
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if map.is_in_bounds(cell + step) and map.get_terrain_id(cell + step) == id:
			return true
	return false


# Alleen echte huizen: die laten puin achter en zijn groter dan één cel.
static func _is_by_house(map: MapData, cell: Vector2i) -> bool:
	for near: Vector2i in MapData.cells_in(Rect2i(cell, Vector2i.ONE).grow(2)):
		var obstacle: Obstacle = map.get_occupant(near) as Obstacle
		if obstacle != null and not obstacle.type.is_forest and obstacle.type.damaged_texture != null:
			return true
	return false


func _add(frame: int, cell: Vector2, size: float) -> void:
	_items.append(Rect2(IsoMath.cell_to_screen(cell) - ANCHOR * size, FRAME_SIZE * size))
	_frames.append(frame)


func _draw() -> void:
	var source_size: Vector2 = FRAME_SIZE / Art.SCALE
	for i: int in range(_items.size()):
		var at: Vector2 = Vector2(_frames[i] % Art.COLUMNS, _frames[i] / Art.COLUMNS)
		draw_texture_rect_region(TEXTURE, _items[i], Rect2(at * source_size, source_size))
