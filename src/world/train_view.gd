class_name TrainView
extends Node2D
## Tekent een trein, wagon voor wagon, met stoom uit de schoorsteen.

const TEXTURE_PATH: String = "res://assets/sprites/%s.png"
const SHADOW_PATH: String = "res://assets/sprites/%s_shadow.png"
const ANCHOR_X: float = 88.0
const LOCOMOTIVE_TOP: float = 80.0
const WAGON_TOP: float = 70.0
const SHADOW_DROP: float = 20.0
## Schoorsteen in cellen vanaf de westkant van de locomotief, en de hoogte in pixels.
const CHIMNEY_WEST: Vector2 = Vector2(0.52, 0.5)
const CHIMNEY_EAST: Vector2 = Vector2(4.48, 0.5)
const CHIMNEY_HEIGHT: float = 57.0
## Over zoveel cellen buiten de kaart lost een wagon op.
const FADE_CELLS: float = 4.0
const PUFF_MOVING: float = 0.13
const PUFF_STANDING: float = 0.55
## Rook blijft hangen terwijl de trein doorrijdt.
const TRAIL_SECONDS: float = 1.5

var _train: Train
var _map_width: float
var _cars: Array[Node2D] = []
var _shadows: Array[Sprite2D] = []
var _smoke: SmokeSource


func setup(train: Train, map_width: int, ground: Node2D) -> void:
	_train = train
	_map_width = map_width
	y_sort_enabled = true
	for car: String in train.cars:
		var is_locomotive: bool = car.begins_with(Train.LOCOMOTIVE)
		var anchor: Vector2 = Vector2(ANCHOR_X, LOCOMOTIVE_TOP if is_locomotive else WAGON_TOP)
		var node: Node2D = Node2D.new()
		StripSprites.add_to(
			node, load(TEXTURE_PATH % car), anchor, Vector2i(Train.get_car_length(car), 1)
		)
		add_child(node)
		_cars.append(node)
		var shadow: Sprite2D = StripSprites.create_shadow(
			load(SHADOW_PATH % car), anchor + Vector2(0.0, SHADOW_DROP), Vector2i.ZERO
		)
		ground.add_child(shadow)
		_shadows.append(shadow)
		if is_locomotive:
			_smoke = SmokeSource.new()
			_smoke.size = 1.15
			var chimney: Vector2 = CHIMNEY_WEST if node == _cars[0] else CHIMNEY_EAST
			_smoke.position = IsoMath.cell_to_screen(chimney) - Vector2(0.0, CHIMNEY_HEIGHT)
			node.add_child(_smoke)
	refresh(1.0)


func refresh(weight: float) -> void:
	var x: float = lerpf(_train.previous_position, _train.position, weight)
	var velocity: float = _train.position - _train.previous_position
	_smoke.interval = PUFF_STANDING if velocity == 0.0 else PUFF_MOVING
	_smoke.wind = (
		-IsoMath.cell_to_screen(Vector2(velocity / Simulation.TICK_SECONDS, 0.0)) * TRAIL_SECONDS
	)
	for i: int in range(_cars.size()):
		var length: float = Train.get_car_length(_train.cars[i])
		_cars[i].position = IsoMath.cell_to_screen(Vector2(x - 0.5, _train.row - 0.5))
		_cars[i].modulate.a = _get_alpha(x, length)
		_cars[i].visible = _cars[i].modulate.a > 0.0
		_shadows[i].position = _cars[i].position
		_shadows[i].modulate.a = _cars[i].modulate.a
		x += length


## De schaduwen liggen in de grondlaag en verdwijnen dus niet vanzelf mee.
func remove() -> void:
	for shadow: Sprite2D in _shadows:
		shadow.queue_free()
	queue_free()


func _get_alpha(west: float, length: float) -> float:
	var outside: float = maxf(-west, west + length - _map_width)
	return 1.0 - smoothstep(0.0, FADE_CELLS, outside)
