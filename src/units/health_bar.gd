class_name HealthBar
extends Node2D
## Levensbalk boven een unit. Verschijnt bij selectie of schade.

const HEIGHT: float = 5.0
const BACKGROUND: Color = Color(0.05, 0.06, 0.05, 0.8)
const PLAYER_COLOR: Color = Color(0.45, 0.9, 0.35)
const ENEMY_COLOR: Color = Color(0.92, 0.3, 0.24)
const LOW_COLOR: Color = Color(0.95, 0.75, 0.25)

var _fraction: float = 1.0
var _width: float = 40.0
var _color: Color = PLAYER_COLOR


func setup(unit: Unit) -> void:
	# Boven alles, ook boven objecten die voor de unit staan.
	z_index = 1
	_width = unit.type.body_rect.size.x * 0.8
	_color = PLAYER_COLOR if unit.team == Unit.Team.PLAYER else ENEMY_COLOR
	position.y = unit.type.body_rect.position.y - 12.0


func update(fraction: float, is_selected: bool) -> void:
	visible = is_selected or fraction < 1.0
	if fraction != _fraction:
		_fraction = fraction
		queue_redraw()


func _draw() -> void:
	var is_low: bool = _color == PLAYER_COLOR and _fraction < 0.35
	draw_rect(Rect2(-_width / 2 - 1, -1, _width + 2, HEIGHT + 2), BACKGROUND)
	draw_rect(
		Rect2(-_width / 2, 0, _width * maxf(_fraction, 0.0), HEIGHT),
		LOW_COLOR if is_low else _color
	)
