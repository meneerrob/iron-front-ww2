class_name GarrisonView
extends Node2D
## Laat zien dat een huis bezet is: zandzakken langs de muren, en erboven een vlag met een
## stip per plek en de levensbalk van het huis.

const BAGS: Texture2D = preload("res://assets/sprites/house_bags.png")
const BAG_FRAMES: int = 6
const BAG_ANCHOR: Vector2 = Vector2(56, 46)
## Stukken per richting in de sheet: eerst langs x, dan langs y.
const BAG_VARIANTS: int = 3
## Afstand van de muur, in cellen.
const BAG_DISTANCE: float = 0.2
const FLAGS: Dictionary[Entity.Team, Texture2D] = {
	Entity.Team.PLAYER: preload("res://assets/sprites/flag_us.png"),
	Entity.Team.ENEMY: preload("res://assets/sprites/flag_german.png"),
}
const FLAG_FRAMES: int = 16
const FLAG_ANCHOR: Vector2 = Vector2(52, 14)
const FLAG_SECONDS: float = 1.1
const POLE: Color = Color(0.2, 0.17, 0.12)
## Zover onder de rand van het dak begint de vlaggenmast.
const ROOF_DEPTH: float = 4.0
const POLE_HEIGHT: float = 44.0
const OUTLINE_COLOR: Color = Color(0.55, 1.0, 0.45, 0.9)
const EDGE: Color = Color(0.08, 0.1, 0.06, 0.9)
const EMPTY_SEAT: Color = Color(0.35, 0.36, 0.3)
const SEAT_SPACING: float = 11.0
const BAR_WIDTH: float = 52.0
const FADE_SECONDS: float = 0.4

var is_selected: bool = false

var _house: Obstacle
var _marks: Node2D = Node2D.new()
var _flag: Sprite2D
var _health_bar: HealthBar
var _outline: Line2D
var _time: float = 0.0
var _count: int = -1


## Ground is de laag onder alle objecten, voor de rand van een gekozen huis.
func setup(house: Obstacle, map: MapData, ground: Node2D) -> void:
	_house = house
	y_sort_enabled = true
	_add_bags(map)
	_marks.z_index = 1
	_marks.position = IsoMath.ground_to_screen(house.position) - Vector2(0.0, _get_roof(house))
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	_flag = Art.create_sheet_sprite(FLAGS[house.team], FLAG_FRAMES, FLAG_ANCHOR)
	_flag.position.y = -POLE_HEIGHT
	_marks.add_child(_flag)
	_health_bar = HealthBar.new()
	_health_bar.setup_for(house, BAR_WIDTH)
	_health_bar.position.y = 6.0
	_marks.add_child(_health_bar)
	_outline = Line2D.new()
	_outline.points = _get_front(house)
	_outline.width = 4.0
	_outline.default_color = OUTLINE_COLOR
	ground.add_child(_outline)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, FADE_SECONDS)


func refresh(delta: float) -> void:
	_time += delta
	_flag.frame = floori(_time / FLAG_SECONDS * FLAG_FRAMES) % FLAG_FRAMES
	_health_bar.update(_house.combat.health / _house.get_max_health(), true)
	_outline.visible = is_selected
	if _count != _house.occupants.size():
		_count = _house.occupants.size()
		_marks.queue_redraw()


func remove() -> void:
	_outline.queue_free()
	queue_free()


## Hoogte van het dak recht boven het midden van het huis, in pixels. Komt uit de afbeelding
## zelf, want elk dak is anders.
static func _get_roof(house: Obstacle) -> float:
	var from_corner: Vector2 = IsoMath.cell_to_screen(house.position) - IsoMath.cell_to_screen(
		Vector2(house.cell) - Vector2(0.5, 0.5)
	)
	var middle: Vector2 = from_corner + house.type.anchor
	var image: Image = house.type.texture.get_image()
	if image.is_compressed():
		image.decompress()
	var column: int = clampi(roundi(middle.x / Art.SCALE), 0, image.get_width() - 1)
	for row: int in range(image.get_height()):
		if image.get_pixel(column, row).a > 0.5:
			return middle.y - row * Art.SCALE - ROOF_DEPTH
	return house.type.anchor.y


static func _get_front(house: Obstacle) -> PackedVector2Array:
	var area: Rect2 = Rect2(house.get_area())
	area.position -= Vector2(0.5, 0.5)
	return PackedVector2Array([
		IsoMath.ground_to_screen(Vector2(area.position.x, area.end.y)),
		IsoMath.ground_to_screen(area.end),
		IsoMath.ground_to_screen(Vector2(area.end.x, area.position.y)),
	])


## Alleen langs de twee muren die in beeld zijn, en niet waar al iets anders staat.
func _add_bags(map: MapData) -> void:
	var area: Rect2i = _house.get_area()
	for x: int in range(area.position.x, area.end.x):
		_add_bag(map, Vector2i(x, area.end.y), Vector2(0.0, BAG_DISTANCE - 0.5), 0)
	for y: int in range(area.position.y, area.end.y):
		_add_bag(map, Vector2i(area.end.x, y), Vector2(BAG_DISTANCE - 0.5, 0.0), BAG_VARIANTS)


func _add_bag(map: MapData, cell: Vector2i, offset: Vector2, first: int) -> void:
	if not map.is_in_bounds(cell) or map.get_occupant(cell) != null:
		return
	var bag: Sprite2D = Art.create_sheet_sprite(Season.dress(BAGS), BAG_FRAMES, BAG_ANCHOR)
	bag.frame = first + posmod(hash(cell), BAG_VARIANTS)
	bag.position = IsoMath.ground_to_screen(Vector2(cell) + offset)
	add_child(bag)


func _draw_marks() -> void:
	_marks.draw_line(Vector2.ZERO, Vector2(0.0, -POLE_HEIGHT), POLE, 3.0, true)
	var seats: int = _house.type.garrison_size
	for i: int in range(seats):
		var at: Vector2 = Vector2((i - (seats - 1) * 0.5) * SEAT_SPACING, 20.0)
		_marks.draw_circle(at, 4.8, EDGE)
		_marks.draw_circle(at, 3.4, UiStyle.GOLD if i < _count else EMPTY_SEAT)
