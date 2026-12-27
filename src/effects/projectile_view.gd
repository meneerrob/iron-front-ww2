class_name ProjectileView
extends Node2D
## Tekent een granaat of raket onderweg.

signal smoke_left(at: Vector2)

const SHELL_COLOR: Color = Color(1.0, 0.87, 0.5)
const MORTAR_COLOR: Color = Color(0.16, 0.16, 0.14)
## Hoogte van de boog van een mortier, in pixels per cel afstand.
const ARC_HEIGHT: float = 34.0
const SMOKE_INTERVAL: float = 0.03

var projectile: Projectile

var _height: float = 0.0
var _offset: Vector2 = Vector2.ZERO
var _since_smoke: float = 0.0
var _total_distance: float = 1.0
## Hoogte van de grond bij de schutter en bij het doel, in pixels.
var _start_lift: float = 0.0
var _goal_lift: float = 0.0


func setup(for_projectile: Projectile) -> void:
	z_index = 1
	projectile = for_projectile
	_height = projectile.shooter.get_muzzle().y
	_total_distance = maxf(projectile.position.distance_to(projectile.goal), 0.1)
	_start_lift = _get_lift(projectile.position)
	refresh(1.0)


func refresh(weight: float) -> void:
	var cell_position: Vector2 = projectile.previous_position.lerp(projectile.position, weight)
	# Van loophoogte naar romphoogte van het doel.
	var left: float = clampf(cell_position.distance_to(projectile.goal) / _total_distance, 0.0, 1.0)
	var height: float = lerpf(12.0, _height, left)
	if projectile.weapon.is_indirect:
		height += sin(PI * left) * _total_distance * ARC_HEIGHT
	# Het doel kan intussen een heuvel op rijden. Het schot zelf volgt de grond niet.
	_goal_lift = _get_lift(projectile.goal)
	height += lerpf(_goal_lift, _start_lift, left)
	var next: Vector2 = IsoMath.cell_to_screen(cell_position) + Vector2(0.0, -height)
	if next != position:
		_offset = (next - position).normalized()
	position = next
	queue_redraw()


static func _get_lift(cell: Vector2) -> float:
	return (IsoMath.cell_to_screen(cell) - IsoMath.ground_to_screen(cell)).y


func _process(delta: float) -> void:
	if not projectile.weapon.is_rocket:
		return
	_since_smoke += delta
	if _since_smoke >= SMOKE_INTERVAL:
		_since_smoke = 0.0
		smoke_left.emit(position)


func _draw() -> void:
	if projectile.weapon.is_heavy_shell():
		draw_line(-_offset * 15.0, _offset * 5.0, MORTAR_COLOR, 7.0, true)
		return
	if projectile.weapon.is_indirect:
		draw_line(-_offset * 11.0, _offset * 3.0, MORTAR_COLOR, 5.0, true)
		return
	var length: float = 10.0 if projectile.weapon.is_rocket else 16.0
	draw_line(-_offset * length, Vector2.ZERO, SHELL_COLOR, 3.5, true)
	draw_circle(Vector2.ZERO, 2.5, Color.WHITE)
