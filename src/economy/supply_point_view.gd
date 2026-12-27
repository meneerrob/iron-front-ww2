class_name SupplyPointView
extends Node2D
## Tekent een voorraadpunt met een balk voor wat er nog over is.

const TEXTURE: Texture2D = preload("res://assets/sprites/supply_point.png")
const ANCHOR: Vector2 = Vector2(152, 30)
const SHADOW: Texture2D = preload("res://assets/sprites/supply_point_shadow.png")
const SHADOW_ANCHOR: Vector2 = Vector2(152, 45)
const EMPTY_COLOR: Color = Color(0.5, 0.48, 0.45, 0.6)
const BAR_COLOR: Color = Color(0.92, 0.76, 0.32)

var _point: SupplyPoint
var _bar: HealthBar


func setup(point: SupplyPoint) -> void:
	_point = point
	position = StripSprites.get_corner(point.cell, SupplyPoint.FOOTPRINT)
	StripSprites.add_to(self, TEXTURE, ANCHOR, SupplyPoint.FOOTPRINT)
	_bar = HealthBar.new()
	_bar.setup(80.0, BAR_COLOR, BAR_COLOR)
	_bar.position = Vector2(0.0, -44.0)
	add_child(_bar)


func refresh() -> void:
	_bar.update(float(_point.amount) / _point.initial_amount, false)
	modulate = EMPTY_COLOR if _point.is_empty() else Color.WHITE
