class_name GroundProps
extends Node2D
## Riet langs het water, moestuinen bij huizen, vondsten in het bos en op het strand. Puur
## versiering op de grond: alles staat vast per kaart en houdt niemand tegen.

const TEXTURE: Texture2D = preload("res://assets/sprites/ground_props.png")
const FRAME_SIZE: Vector2 = Vector2(104, 72)
const ANCHOR: Vector2 = Vector2(52, 40)
const SEED: int = 1942
## Frames in de volgorde van tools/art/ground.py.
const REEDS: Array[int] = [0, 1, 2, 0, 1, 2, 17, 18]
const MARSH: Array[int] = [0, 1, 2, 0, 1, 2, 17, 18, 11, 12]
const LILIES: Array[int] = [3]
const VEGETABLES: Array[int] = [4, 5, 6, 7]
const FLOWERS: Array[int] = [8, 9, 10]
const MEADOW: Array[int] = [8, 9, 10, 9, 11, 11, 11, 12, 12, 16]
const WOODLAND: Array[int] = [13, 13, 14, 15, 15, 19, 19]
## Frames uit tools/art/shore.py: duingras, vloedlijn en wat de landing achterliet.
const DUNE: Array[int] = [20, 21, 22, 23]
const TIDE: Array[int] = [24, 25, 26, 24, 25, 26, 27, 28, 29, 30]
const BATTLEFIELD: Array[int] = [31, 32, 33, 34, 35, 22, 30]
const DUNE_CHANCE: float = 0.55
const TIDE_CHANCE: float = 0.4
const BATTLEFIELD_CHANCE: float = 0.09
## Granaattrechters in het zand, per cel.
const PIT: Texture2D = preload("res://assets/sprites/sand_crater.png")
const PIT_SIZE: Vector2 = Vector2(110, 64)
const PIT_ANCHOR: Vector2 = Vector2(55, 40)
const PIT_VARIANTS: int = 4
const PIT_CHANCE: float = 0.07
const REED_CHANCE: float = 0.62
const MARSH_CHANCE: float = 0.42
const LILY_CHANCE: float = 0.1
const VEGETABLE_CHANCE: float = 0.11
const FLOWER_CHANCE: float = 0.14
const MEADOW_CHANCE: float = 0.07
const WOODLAND_CHANCE: float = 0.3
const NO_FRAMES: Array[int] = []

var _items: Array[Rect2] = []
var _frames: PackedInt32Array = PackedInt32Array()
var _pits: Array[Rect2] = []


func setup(map: MapData) -> void:
	_items.clear()
	_frames.clear()
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = SEED
	for cell: Vector2i in MapData.cells_in(Rect2i(Vector2i.ZERO, map.size)):
		var frames: Array[int] = choose(map, cell, random.randf())
		var pick: int = random.randi()
		var offset: Vector2 = Vector2(random.randf_range(-0.3, 0.3), random.randf_range(-0.3, 0.3))
		# In de sneeuw staat alleen het dorre riet er nog.
		if Season.is_winter() and frames != REEDS:
			continue
		if not frames.is_empty():
			_add(frames[pick % frames.size()], Vector2(cell) + offset, random.randf_range(0.8, 1.1))
	_dig_pits(map)
	queue_redraw()


## De landing heeft het strand vol gaten geschoten, groot en klein door elkaar.
func _dig_pits(map: MapData) -> void:
	_pits.clear()
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = SEED
	for cell: Vector2i in MapData.cells_in(Rect2i(Vector2i.ZERO, map.size)):
		var chance: float = random.randf()
		var size: float = random.randf_range(0.6, 1.0) + random.randf() * random.randf() * 1.1
		if chance > PIT_CHANCE or map.get_terrain_id(cell) != TerrainCatalog.Id.SAND:
			continue
		if not _has_neighbour(map, cell, TerrainCatalog.Id.WATER):
			var corner: Vector2 = IsoMath.cell_to_screen(Vector2(cell)) - PIT_ANCHOR * size
			_pits.append(Rect2(corner, PIT_SIZE * size))


## Welke frames op een cel passen; leeg als er niets komt. Chance ligt tussen 0 en 1.
static func choose(map: MapData, cell: Vector2i, chance: float) -> Array[int]:
	var id: TerrainCatalog.Id = map.get_terrain_id(cell)
	if id == TerrainCatalog.Id.WATER:
		var is_quiet: bool = _has_neighbour(map, cell, TerrainCatalog.Id.GRASS)
		return LILIES if is_quiet and chance < LILY_CHANCE else NO_FRAMES
	if id == TerrainCatalog.Id.SAND:
		return _choose_on_beach(map, cell, chance)
	if id == TerrainCatalog.Id.SHALLOW:
		return MARSH if chance < MARSH_CHANCE and map.get_occupant(cell) == null else NO_FRAMES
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


static func _choose_on_beach(map: MapData, cell: Vector2i, chance: float) -> Array[int]:
	if map.get_occupant(cell) != null:
		return NO_FRAMES
	if _has_neighbour(map, cell, TerrainCatalog.Id.WATER):
		return TIDE if chance < TIDE_CHANCE else NO_FRAMES
	if _has_neighbour(map, cell, TerrainCatalog.Id.GRASS):
		return DUNE if chance < DUNE_CHANCE else NO_FRAMES
	return BATTLEFIELD if chance < BATTLEFIELD_CHANCE else NO_FRAMES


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
	for i: int in range(_pits.size()):
		var pit_size: Vector2 = PIT_SIZE / Art.SCALE
		var pit: Rect2 = Rect2(Vector2(i % PIT_VARIANTS * pit_size.x, 0.0), pit_size)
		draw_texture_rect_region(PIT, _pits[i], pit)
	var texture: Texture2D = Season.dress(TEXTURE)
	var source_size: Vector2 = FRAME_SIZE / Art.SCALE
	for i: int in range(_items.size()):
		var at: Vector2 = Vector2(_frames[i] % Art.COLUMNS, _frames[i] / Art.COLUMNS)
		draw_texture_rect_region(texture, _items[i], Rect2(at * source_size, source_size))
