class_name BaseDressing
extends Node2D
## Het erf van een gebouw met zijn hek en spullen, en de bandensporen voor de poort.
## Het erf zelf hoort bij de simulatie (`Building.get_area`); dit tekent alleen wat erop staat.

const TEXTURE: Texture2D = preload("res://assets/sprites/base_camp.png")
const FRAME_COUNT: int = 24
const ANCHOR: Vector2 = Vector2(80, 84)
const FLOOR: Texture2D = preload("res://assets/sprites/yard.png")
const FLOOR_ANCHOR: Vector2 = Vector2(86, 50)
## Breedtes waarvoor er grond is, in de volgorde van FRAMES in tools/art/yard.py.
const FLOOR_WIDTHS: Array[int] = [2, 3]
## Frames in de volgorde van tools/art/base_camp.py. Vanaf FIRST_FLAT ligt alles plat.
const FENCE_X: int = 12
const FENCE_Y: int = 13
const FIRST_FLAT: int = 16
const RUTS: Array[int] = [16, 22]
const RUT_CELLS: int = 3
const RUT_ALPHA: float = 0.85
## Afstand van het midden van een cel tot het hek.
const FENCE_OFFSET: float = 0.44
## Bij een nieuw gebouw komt alles één voor één tevoorschijn.
const FIRST_DELAY: float = 0.5
const NEXT_DELAY: float = 0.2
const FADE_SECONDS: float = 0.4
const TERRAIN: Array[TerrainCatalog.Id] = [
	TerrainCatalog.Id.GRASS, TerrainCatalog.Id.DIRT, TerrainCatalog.Id.SAND
]

var _map: MapData
var _ground: Node2D
var _yards: Dictionary[Building, Array] = {}
var _ruts: Dictionary[Vector2i, Rut] = {}


class Rut:
	var sprite: Sprite2D
	var owner: Building


func _init() -> void:
	y_sort_enabled = true


## Wat plat ligt, gaat naar de grondlaag: daar loopt iedereen overheen.
func setup(map: MapData, ground: Node2D) -> void:
	_map = map
	_ground = ground


func add(building: Building, is_animated: bool) -> void:
	var sprites: Array[Sprite2D] = []
	if building.has_yard:
		sprites = _create_yard(building)
	_yards[building] = sprites
	if is_animated:
		for i: int in range(sprites.size()):
			_fade_in(sprites[i], FIRST_DELAY + NEXT_DELAY * i)
	for cell: Vector2i in plan_ruts(_map, building.type, building.cell):
		if not _ruts.has(cell):
			_add_rut(cell, building)


func remove(building: Building) -> void:
	for sprite: Sprite2D in _yards.get(building, []):
		_fade_out(sprite)
	_yards.erase(building)
	for cell: Vector2i in _ruts.keys():
		if _ruts[cell].owner == building:
			_drop_rut(cell)


## Sporen verdwijnen waar gebouwd is.
func update() -> void:
	for cell: Vector2i in _ruts.keys():
		if _map.get_occupant(cell) != null:
			_drop_rut(cell)


func has_rut(cell: Vector2i) -> bool:
	return _ruts.has(cell)


## Aantal sprites op het erf van dit gebouw.
func count_yard(building: Building) -> int:
	return _yards.get(building, []).size()


## Vrije cellen recht voor de poort, die aan de kant van x zit.
static func plan_ruts(map: MapData, type: BuildingType, at: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if not type.has_ruts:
		return cells
	for step: int in range(RUT_CELLS):
		var cell: Vector2i = at + Vector2i(type.footprint.x + step, type.footprint.y / 2)
		if not _is_free(map, cell):
			break
		cells.append(cell)
	return cells


static func _is_free(map: MapData, cell: Vector2i) -> bool:
	return (
		map.is_in_bounds(cell) and map.get_occupant(cell) == null
		and TERRAIN.has(map.get_terrain_id(cell))
	)


func _create_yard(building: Building) -> Array[Sprite2D]:
	var type: BuildingType = building.type
	var first: Vector2 = Vector2(building.cell) + Vector2(0.0, type.footprint.y)
	var floor_sprite: Sprite2D = Art.create_sheet_sprite(
		Season.dress(FLOOR), FLOOR_WIDTHS.size(), FLOOR_ANCHOR
	)
	floor_sprite.frame = maxi(0, FLOOR_WIDTHS.find(type.footprint.x))
	floor_sprite.position = IsoMath.ground_to_screen(first)
	_ground.add_child(floor_sprite)
	var sprites: Array[Sprite2D] = [floor_sprite]
	for x: int in range(type.yard.size()):
		var at: Vector2 = first + Vector2(x, 0.0)
		sprites.append(_create(type.yard[x], at))
		sprites.append(_create(FENCE_X, at + Vector2(0.0, FENCE_OFFSET)))
	sprites.append(_create(FENCE_Y, first - Vector2(FENCE_OFFSET, 0.0)))
	var last: Vector2 = first + Vector2(type.footprint.x - 1, 0.0)
	sprites.append(_create(FENCE_Y, last + Vector2(FENCE_OFFSET, 0.0)))
	return sprites


func _create(frame: int, at: Vector2) -> Sprite2D:
	var sprite: Sprite2D = Art.create_sheet_sprite(Season.dress(TEXTURE), FRAME_COUNT, ANCHOR)
	sprite.frame = frame
	sprite.position = IsoMath.ground_to_screen(at)
	(_ground if frame >= FIRST_FLAT else self).add_child(sprite)
	return sprite


func _add_rut(cell: Vector2i, building: Building) -> void:
	var rut: Rut = Rut.new()
	rut.owner = building
	rut.sprite = _create(RUTS[(cell.x - building.cell.x) % RUTS.size()], Vector2(cell))
	rut.sprite.modulate.a = RUT_ALPHA
	_ruts[cell] = rut


func _drop_rut(cell: Vector2i) -> void:
	_fade_out(_ruts[cell].sprite)
	_ruts.erase(cell)


func _fade_in(sprite: Sprite2D, delay: float) -> void:
	sprite.modulate.a = 0.0
	var tween: Tween = sprite.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(sprite, "modulate:a", 1.0, FADE_SECONDS)


func _fade_out(sprite: Sprite2D) -> void:
	var tween: Tween = sprite.create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, FADE_SECONDS)
	tween.tween_callback(sprite.queue_free)
