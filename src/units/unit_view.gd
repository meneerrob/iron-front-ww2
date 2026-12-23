class_name UnitView
extends Node2D
## Tekent een unit op basis van zijn toestand.

const RING_COLOR: Color = Color(0.55, 1.0, 0.45)
const RING_WIDTH: float = 2.5
const RING_POINTS: int = 32

var is_selected: bool = false:
	set(value):
		is_selected = value
		queue_redraw()

var _unit: Unit
var _sprite: Sprite2D


func setup(unit: Unit) -> void:
	_unit = unit
	_sprite = Sprite2D.new()
	_sprite.texture = unit.type.texture
	_sprite.hframes = unit.type.direction_count
	_sprite.centered = false
	_sprite.offset = -unit.type.anchor
	add_child(_sprite)
	refresh()


func refresh() -> void:
	position = IsoMath.cell_to_screen(_unit.position)
	_sprite.frame = Facing.to_index(_unit.facing, _unit.type.direction_count)


# De ring ligt op de grond en wordt vóór de sprite getekend, dus eronder.
func _draw() -> void:
	if not is_selected:
		return
	var ring: PackedVector2Array = PackedVector2Array()
	for i: int in range(RING_POINTS + 1):
		var angle: float = TAU * i / RING_POINTS
		ring.append(Vector2(cos(angle), sin(angle) * 0.5) * _unit.type.ring_radius)
	draw_polyline(ring, RING_COLOR, RING_WIDTH, true)
