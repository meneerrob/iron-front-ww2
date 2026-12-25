class_name WeldingTorch
extends Node2D
## Blauwwit laslicht met vonken, binnen in een gebouw. Alles is alleen door de poort te
## zien; op de grond ervoor valt een zwakke gloed. Last in korte halen met pauzes.

const GLOW_COLOR: Color = Color(0.42, 0.66, 1.0)
const CORE_COLOR: Color = Color(0.92, 0.97, 1.0)
const SPARK_COLOR: Color = Color(1.0, 0.78, 0.4)
const SPILL_COLOR: Color = Color(0.10, 0.17, 0.28)
const GLOW_SIZE: float = 150.0
const CORE_SIZE: float = 15.0
const GRAVITY: float = 210.0
const SPARK_SECONDS: float = 0.45
const SPARKS_PER_SECOND: float = 45.0

static var _glow: GradientTexture2D

var is_active: bool = false

var _point: Vector2
var _door: PackedVector2Array
var _spill: PackedVector2Array
var _burning: bool = false
var _wait: float = 0.5
var _owed: float = 0.0
var _places: PackedVector2Array = PackedVector2Array()
var _speeds: PackedVector2Array = PackedVector2Array()
var _ages: PackedFloat32Array = PackedFloat32Array()


## Point is de plek van het lassen, door de vlakken van de poort en de grond ervoor.
## Van spill liggen de eerste twee punten tegen de poort.
func setup(point: Vector2, door: PackedVector2Array, spill: PackedVector2Array) -> void:
	_point = point
	_door = door
	_spill = spill
	if _glow == null:
		_create_glow()
	var add: CanvasItemMaterial = CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add


func _process(delta: float) -> void:
	if not is_active and _ages.is_empty() and not _burning:
		return
	_wait -= delta
	if _wait <= 0.0:
		_burning = is_active and not _burning
		_wait = randf_range(0.7, 1.9) if _burning else randf_range(0.4, 1.3)
	_move_sparks(delta)
	if _burning:
		_owed += delta * SPARKS_PER_SECOND
		while _owed >= 1.0:
			_owed -= 1.0
			_places.append(_point)
			_speeds.append(Vector2(randf_range(-60.0, 60.0), randf_range(-95.0, -15.0)))
			_ages.append(0.0)
	queue_redraw()


func _move_sparks(delta: float) -> void:
	for i: int in range(_ages.size() - 1, -1, -1):
		_ages[i] += delta
		if _ages[i] > SPARK_SECONDS:
			_ages.remove_at(i)
			_places.remove_at(i)
			_speeds.remove_at(i)
			continue
		_speeds[i] += Vector2(0.0, GRAVITY * delta)
		_places[i] += _speeds[i] * delta


func _draw() -> void:
	if _burning:
		var strength: float = randf_range(0.45, 1.0)
		var near: Color = SPILL_COLOR * strength
		draw_polygon(_spill, PackedColorArray([near, near, Color.BLACK, Color.BLACK]))
		_draw_glow(Vector2(1.0, 0.72) * GLOW_SIZE * (0.8 + 0.2 * strength), GLOW_COLOR * strength * 0.75)
		_draw_glow(Vector2.ONE * CORE_SIZE * (0.75 + 0.5 * strength), CORE_COLOR)
	for i: int in range(_ages.size()):
		var color: Color = SPARK_COLOR
		color.a = 1.0 - _ages[i] / SPARK_SECONDS
		var line: PackedVector2Array = [_places[i], _places[i] - _speeds[i] * 0.025]
		for part: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(line, _door):
			draw_polyline(part, color, 1.2)


## Tekent de gloed alleen binnen de poort.
func _draw_glow(size: Vector2, color: Color) -> void:
	var places: PackedVector2Array = PackedVector2Array()
	for corner: Vector2 in _door:
		places.append((corner - _point) / size + Vector2.ONE * 0.5)
	draw_colored_polygon(_door, color, places, _glow)


## Zachte bol zonder harde rand; wordt bij het beeld opgeteld.
static func _create_glow() -> void:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color.BLACK)
	gradient.add_point(0.18, Color(0.62, 0.62, 0.62))
	gradient.add_point(0.45, Color(0.17, 0.17, 0.17))
	_glow = GradientTexture2D.new()
	_glow.gradient = gradient
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(0.5, 0.0)
