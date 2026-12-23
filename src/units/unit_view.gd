class_name UnitView
extends Node2D
## Tekent een unit op basis van zijn toestand.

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
