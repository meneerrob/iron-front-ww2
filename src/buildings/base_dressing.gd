class_name BaseDressing
extends Node2D
## Tenten, kisten, hekken en sporen rond gebouwen. Verschijnt vanzelf en is alleen beeld:
## de kaart weet er niets van, units lopen erdoorheen en er kan overheen gebouwd worden.

const TEXTURE: Texture2D = preload("res://assets/sprites/base_camp.png")
const FRAME_COUNT: int = 24
const ANCHOR: Vector2 = Vector2(80, 84)
## Frames in de volgorde van tools/art/base_camp.py. Vanaf FIRST_FLAT ligt alles plat.
const FENCE_X: int = 12
const FENCE_Y: int = 13
const FIRST_FLAT: int = 16
const RUTS: Array[int] = [16, 22]
const BOARDS_X: int = 18
const LOOSE: Array[int] = [20, 21]
const RUT_CELLS: int = 3
const LOOSE_CHANCE: float = 0.45
const FENCE_CHANCE: float = 0.75
const FLAT_ALPHA: float = 0.85
## Bij een nieuw gebouw komt alles één voor één tevoorschijn.
const FIRST_DELAY: float = 0.8
const NEXT_DELAY: float = 0.3
const FADE_SPEED: float = 5.0
## Zo lang blijft een plek leeg nadat er een unit overheen kwam.
const CLEAR_SECONDS: float = 4.0
const TERRAIN: Array[TerrainCatalog.Id] = [
	TerrainCatalog.Id.GRASS, TerrainCatalog.Id.DIRT, TerrainCatalog.Id.SAND
]

var _map: MapData
var _ground: Node2D
var _items: Dictionary[Vector2i, Item] = {}


class Item:
	var sprite: Sprite2D
	var owner: Building
	var is_flat: bool
	## Zolang dit boven nul is, blijft het voorwerp weg.
	var wait: float


func _init() -> void:
	y_sort_enabled = true


## Wat plat ligt, gaat naar de grondlaag: daar loopt iedereen overheen.
func setup(map: MapData, ground: Node2D) -> void:
	_map = map
	_ground = ground


func add(building: Building, is_animated: bool) -> void:
	var delay: float = FIRST_DELAY
	var planned: Dictionary[Vector2i, int] = plan(_map, building.type, building.cell)
	for cell: Vector2i in planned:
		if _items.has(cell):
			continue
		var item: Item = Item.new()
		item.owner = building
		item.is_flat = planned[cell] >= FIRST_FLAT
		item.sprite = Art.create_sheet_sprite(TEXTURE, FRAME_COUNT, ANCHOR)
		item.sprite.frame = planned[cell]
		item.sprite.position = IsoMath.cell_to_screen(Vector2(cell))
		if is_animated:
			item.wait = delay
			item.sprite.modulate.a = 0.0
			delay += NEXT_DELAY
		(_ground if item.is_flat else self).add_child(item.sprite)
		_items[cell] = item


func remove(building: Building) -> void:
	for cell: Vector2i in _items.keys():
		if _items[cell].owner == building:
			_drop(cell)


## Ruimt de plek waar een unit komt of waar gebouwd is.
func update(units: Array[Unit]) -> void:
	if _items.is_empty():
		return
	for unit: Unit in units:
		var item: Item = _items.get(unit.get_cell())
		if item != null and not item.is_flat and not unit.combat.is_hidden:
			item.wait = CLEAR_SECONDS
	var delta: float = get_process_delta_time()
	for cell: Vector2i in _items.keys():
		var item: Item = _items[cell]
		if _map.get_occupant(cell) != null:
			_drop(cell)
			continue
		item.wait = maxf(0.0, item.wait - delta)
		var goal: float = FLAT_ALPHA if item.is_flat else 1.0
		item.sprite.modulate.a = move_toward(
			item.sprite.modulate.a, 0.0 if item.wait > 0.0 else goal, delta * FADE_SPEED
		)


func has_item(cell: Vector2i) -> bool:
	return _items.has(cell)


## Of het voorwerp op deze cel nu even weg is.
func is_cleared(cell: Vector2i) -> bool:
	return _items[cell].wait > 0.0


## Welk frame op welke cel komt. Hangt alleen af van de kaart en de plek, dus een
## geladen spel ziet er hetzelfde uit.
static func plan(map: MapData, type: BuildingType, at: Vector2i) -> Dictionary[Vector2i, int]:
	var planned: Dictionary[Vector2i, int] = {}
	if type.dressing.is_empty():
		return planned
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = hash(at)
	var end: Vector2i = at + type.footprint
	if type.has_ruts:
		# De poort zit aan de kant van x; het spoor loopt daar recht vandaan.
		for step: int in range(RUT_CELLS):
			var cell: Vector2i = Vector2i(end.x + step, at.y + type.footprint.y / 2)
			if not _is_free(map, cell):
				break
			planned[cell] = RUTS[step % RUTS.size()]
	if type.has_boards:
		for x: int in range(at.x, end.x):
			_put(map, planned, Vector2i(x, end.y), BOARDS_X)
	# Rechtop alleen op hoeken en langs de achterkant, dus niet voor de deur.
	var spots: Array[Vector2i] = [
		Vector2i(at.x - 1, end.y), Vector2i(end.x, at.y - 1), Vector2i(at.x - 1, end.y - 1),
		Vector2i(end.x - 1, at.y - 1), Vector2i(end.x, end.y),
	]
	var next: int = 0
	for spot: Vector2i in spots:
		if next < type.dressing.size() and _put(map, planned, spot, type.dressing[next]):
			next += 1
	if type.has_fence:
		for x: int in range(at.x - 1, end.x + 2):
			if random.randf() < FENCE_CHANCE:
				_put(map, planned, Vector2i(x, at.y - 2), FENCE_X)
		for y: int in range(at.y - 1, end.y + 2):
			if random.randf() < FENCE_CHANCE:
				_put(map, planned, Vector2i(at.x - 2, y), FENCE_Y)
	for side: Vector2i in [Vector2i(at.x, end.y), Vector2i(end.x, end.y - 1), Vector2i(end.x + 1, end.y)]:
		if random.randf() < LOOSE_CHANCE:
			_put(map, planned, side, LOOSE[random.randi() % LOOSE.size()])
	return planned


static func _put(
	map: MapData, planned: Dictionary[Vector2i, int], cell: Vector2i, frame: int
) -> bool:
	if planned.has(cell) or not _is_free(map, cell):
		return false
	planned[cell] = frame
	return true


static func _is_free(map: MapData, cell: Vector2i) -> bool:
	return (
		map.is_in_bounds(cell) and map.get_occupant(cell) == null
		and TERRAIN.has(map.get_terrain_id(cell))
	)


func _drop(cell: Vector2i) -> void:
	var sprite: Sprite2D = _items[cell].sprite
	_items.erase(cell)
	var tween: Tween = sprite.create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.5)
	tween.tween_callback(sprite.queue_free)
