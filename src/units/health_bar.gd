class_name HealthBar
extends Node2D
## Balk boven een unit, gebouw of voorraad. Verschijnt bij selectie of als hij
## niet vol is.

const HEIGHT: float = 5.0
const LOW_FRACTION: float = 0.35
const BACKGROUND: Color = Color(0.05, 0.06, 0.05, 0.8)
const PLAYER_COLOR: Color = Color(0.45, 0.9, 0.35)
const PLAYER_LOW_COLOR: Color = Color(0.95, 0.75, 0.25)
const ENEMY_COLOR: Color = Color(0.92, 0.3, 0.24)

var _fraction: float = 1.0
var _width: float = 40.0
var _color: Color = PLAYER_COLOR
var _low_color: Color = PLAYER_LOW_COLOR


func setup(width: float, color: Color, low_color: Color) -> void:
	# Boven alles, ook boven objecten die ervoor staan.
	z_index = 1
	_width = width
	_color = color
	_low_color = low_color


func setup_for(entity: Entity, width: float) -> void:
	if entity.team == Entity.Team.PLAYER:
		setup(width, PLAYER_COLOR, PLAYER_LOW_COLOR)
	else:
		setup(width, ENEMY_COLOR, ENEMY_COLOR)


func update(fraction: float, is_selected: bool) -> void:
	visible = is_selected or fraction < 1.0
	if fraction != _fraction:
		_fraction = fraction
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-_width / 2 - 1, -1, _width + 2, HEIGHT + 2), BACKGROUND)
	draw_rect(
		Rect2(-_width / 2, 0, _width * maxf(_fraction, 0.0), HEIGHT),
		_low_color if _fraction < LOW_FRACTION else _color
	)
