class_name UnitView
extends Node2D
## Tekent een unit op basis van zijn toestand.

const RING_COLOR: Color = Color(0.55, 1.0, 0.45)
const RING_WIDTH: float = 2.5
const RING_POINTS: int = 32
## Looppassen per afgelegde cel.
const STRIDES_PER_CELL: float = 1.6

var is_selected: bool = false:
	set(value):
		is_selected = value
		queue_redraw()

var _unit: Unit
var _body: Sprite2D
var _turret: Sprite2D
var _health_bar: HealthBar
var _walked: float = 0.0
var _last_position: Vector2


func setup(unit: Unit) -> void:
	_unit = unit
	_last_position = unit.position
	_body = _create_sprite(unit.type.texture, unit.type.direction_count)
	_body.vframes = unit.type.walk_frames + 1
	if unit.type.has_turret():
		_turret = _create_sprite(unit.type.turret_texture, unit.type.turret_direction_count)
	_health_bar = HealthBar.new()
	_health_bar.setup_for(unit, unit.type.body_rect.size.x * 0.8)
	_health_bar.position.y = unit.type.body_rect.position.y - 12.0
	add_child(_health_bar)
	refresh()


## Weight is hoever we tussen de vorige en de huidige simulatietik zitten.
func refresh(weight: float = 1.0) -> void:
	var cell_position: Vector2 = _unit.previous_position.lerp(_unit.position, weight)
	position = IsoMath.cell_to_screen(cell_position)
	_walked += cell_position.distance_to(_last_position)
	_last_position = cell_position

	_body.frame_coords = Vector2i(
		Facing.to_index(_unit.facing, _unit.type.direction_count), _get_walk_row()
	)
	if _turret != null:
		var direction: Vector2 = Vector2.from_angle(_unit.combat.turret_angle)
		_turret.frame = Facing.to_index(direction, _unit.type.turret_direction_count)
	_health_bar.update(_unit.combat.health / _unit.type.max_health, is_selected)


## Maakt de losse sprites vrij voor een wrak. De view zelf is daarna leeg.
func release_sprites() -> Array[Sprite2D]:
	var sprites: Array[Sprite2D] = [_body]
	if _turret != null:
		sprites.append(_turret)
	for sprite: Sprite2D in sprites:
		remove_child(sprite)
	return sprites


func _get_walk_row() -> int:
	if _unit.type.walk_frames == 0 or not _unit.movement.is_stepping:
		return 0
	var phase: float = fposmod(_walked * STRIDES_PER_CELL, 1.0)
	return 1 + mini(floori(phase * _unit.type.walk_frames), _unit.type.walk_frames - 1)


func _create_sprite(texture: Texture2D, direction_count: int) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.hframes = direction_count
	sprite.centered = false
	sprite.offset = -_unit.type.anchor
	add_child(sprite)
	return sprite


# De ring ligt op de grond en wordt vóór de sprites getekend, dus eronder.
func _draw() -> void:
	if not is_selected:
		return
	var ring: PackedVector2Array = PackedVector2Array()
	for i: int in range(RING_POINTS + 1):
		var angle: float = TAU * i / RING_POINTS
		ring.append(Vector2(cos(angle), sin(angle) * 0.5) * _unit.type.ring_radius)
	draw_polyline(ring, RING_COLOR, RING_WIDTH, true)
