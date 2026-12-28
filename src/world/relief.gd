class_name Relief
extends RefCounted
## De hoogte van het land op een kaart met heuvels, in cellen. Komt uit tools/maps/relief.py.
## Op een vlakke kaart is er geen Relief.

const PATH: String = "res://assets/maps/%s_%s.png"
## Zoveel gaat het beeld omhoog per cel hoogte. Hoort bij de kijkhoek van de sprites en is
## gelijk aan LIFT in relief.py.
const PIXELS_PER_HEIGHT: float = 78.0
## Waarden per cel in de bestanden.
const SAMPLES: int = 4
## Zoveel cellen lopen de bestanden voor het beeld aan elke kant door.
const BORDER: int = 32
## Afstand waarover een helling gemeten wordt; een voertuig staat niet op elke bult scheef.
const SPAN: float = 0.5
## Zoveel hoogteverschil mag er onder een gebouw zitten.
const LEVEL: float = 0.3
## Wie zoveel hoger staat dan zijn doel, schiet verder.
const HIGH_GROUND: float = 0.8
const EXTRA_REACH: float = 1.0
## Vanaf deze helling is klimmen het zwaarst: het tempo zakt dan met een kwart.
const STEEP: float = 0.3
const CLIMB_COST: float = 1.0 / 3.0
## Schever dan dit staat een voertuig nooit, anders ziet het er uitgerekt uit.
const MOST_TILT: float = 0.7

## Voor de shader: hoeveel cellen verder naar voren de zichtbare grond ligt.
var lift: Texture2D
## Voor de shader: licht, hoogte en steilte.
var shade: Texture2D
var highest: float = 0.0

var _size: Vector2i
var _width: int
var _heights: PackedFloat32Array


static func load_map(map_name: String, map_size: Vector2i) -> Relief:
	var relief: Relief = Relief.new()
	relief.set_heights(map_size, _load_numbers(PATH % [map_name, "h"]))
	relief.lift = ImageTexture.create_from_image(_load_numbers(PATH % [map_name, "l"]))
	relief.shade = load(PATH % [map_name, "s"]) as Texture2D
	return relief


## Image heeft SAMPLES waarden per cel.
func set_heights(map_size: Vector2i, image: Image) -> void:
	assert(image.get_size() == map_size * SAMPLES, "hoogte past niet bij de kaart")
	_size = map_size
	_width = image.get_width()
	image.convert(Image.FORMAT_RF)
	_heights = image.get_data().to_float32_array()
	highest = 0.0
	for height: float in _heights:
		highest = maxf(highest, height)


## Buiten de kaart ligt het spiegelbeeld van de rand, zie Outskirts.
func get_height(cell: Vector2) -> float:
	var x: float = _fold((cell.x + 0.5) * SAMPLES - 0.5, _width)
	var y: float = _fold((cell.y + 0.5) * SAMPLES - 0.5, _size.y * SAMPLES)
	var left: int = mini(int(x), _width - 2)
	var top: int = mini(int(y), _size.y * SAMPLES - 2)
	var at: int = top * _width + left
	x -= left
	var upper: float = lerpf(_heights[at], _heights[at + 1], x)
	var lower: float = lerpf(_heights[at + _width], _heights[at + _width + 1], x)
	return lerpf(upper, lower, y - top)


## Hoeveel het land stijgt per cel langs x en langs y.
func get_slope(cell: Vector2) -> Vector2:
	return Vector2(
		get_height(cell + Vector2(SPAN, 0.0)) - get_height(cell - Vector2(SPAN, 0.0)),
		get_height(cell + Vector2(0.0, SPAN)) - get_height(cell - Vector2(0.0, SPAN))
	) / (2.0 * SPAN)


## Zoveel keer zo lang duurt een stap naar een buurcel. Omlaag gaat even snel als op het vlakke.
func get_climb_cost(from: Vector2i, to: Vector2i) -> float:
	var rise: float = (get_height(to) - get_height(from)) / Vector2(to - from).length()
	return 1.0 + CLIMB_COST * clampf(rise / STEEP, 0.0, 1.0)


## Gemiddeld over heen en terug, voor het zoeken van een route.
func get_slope_cost(cell: Vector2i) -> float:
	return 1.0 + CLIMB_COST * 0.5 * clampf(get_slope(cell).length() / STEEP, 0.0, 1.0)


## Zoveel cellen verder reikt een wapen dat hoger staat dan zijn doel.
func get_extra_reach(from: Vector2, to: Vector2) -> float:
	return EXTRA_REACH if get_height(from) - get_height(to) >= HIGH_GROUND else 0.0


## Of er een gebouw op dit gebied kan staan.
func is_level(area: Rect2i) -> bool:
	var low: float = INF
	var high: float = -INF
	for cell: Vector2i in MapData.cells_in(area):
		var height: float = get_height(cell)
		low = minf(low, height)
		high = maxf(high, height)
	return high - low <= LEVEL


## Schuift een punt op het scherm terug naar waar het zonder heuvels zou liggen. De grond
## achter een top blijft altijd in beeld, dus er is precies één antwoord.
func flatten(point: Vector2) -> Vector2:
	var low: float = 0.0
	var high: float = highest * PIXELS_PER_HEIGHT
	for step: int in range(12):
		var middle: float = (low + high) * 0.5
		var cell: Vector2 = IsoMath.screen_to_cell(point + Vector2(0.0, middle))
		if get_height(cell) * PIXELS_PER_HEIGHT > middle:
			low = middle
		else:
			high = middle
	return point + Vector2(0.0, (low + high) * 0.5)


## Maakt een sprite scheef, zodat hij met zijn onderkant op de helling ligt.
static func get_tilt(slope: Vector2) -> Transform2D:
	slope = slope.limit_length(MOST_TILT)
	# Wat plat op de grond ligt, volgt de helling precies. Naar boven toe minder, want een
	# voertuig is ook hoog en rekt anders uit.
	var across: float = -(slope.x - slope.y) * PIXELS_PER_HEIGHT / IsoMath.TILE_SIZE.x
	var along: float = -(slope.x + slope.y) * PIXELS_PER_HEIGHT / IsoMath.TILE_SIZE.y
	return Transform2D(Vector2(1.0, across), Vector2(0.0, 1.0 + along * 0.35), Vector2.ZERO)


static func _fold(at: float, length: int) -> float:
	at = fposmod(at + 0.5, 2.0 * length)
	return clampf(minf(at, 2.0 * length - at) - 0.5, 0.0, length - 1.0)


## Rood en groen vormen samen een getal van 16 bits, want een png kent er maar 8.
static func _load_numbers(path: String) -> Image:
	var image: Image = (load(path) as Texture2D).get_image()
	image.convert(Image.FORMAT_RG8)
	return Image.create_from_data(
		image.get_width(), image.get_height(), false, Image.FORMAT_RH, image.get_data()
	)
