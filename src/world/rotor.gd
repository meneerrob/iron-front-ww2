class_name Rotor
extends Node2D
## Draaiend rad, zoals molenwieken. De afbeelding is een plat vooraanzicht; de
## transformatie legt die in het isometrische vlak, met een meedraaiende schaduw.

const SPEED: float = deg_to_rad(20.0)
## Schermpixels per cel hoogte, bij de camera van de sprites (30 graden).
const HEIGHT: float = 78.4
## Hoeveel cellen de schaduw per cel hoogte opschuift. Zie de zon in studio.py.
const SHADOW_SLANT: Vector2 = Vector2(0.362, -0.903)
const SHADOW_COLOR: Color = Color(0.0, 0.0, 0.0, 0.42)

var _sprite: Sprite2D
var _shadow: Sprite2D
var _wall: Transform2D
var _ground: Transform2D
var _angle: float = randf_range(0.0, TAU)


## Hub is de as in cellen vanaf de achterste hoek van de voetafdruk, met de
## hoogte als z. Shadow_parent ligt op dezelfde hoek in de grondlaag.
func setup(type: ObstacleType, shadow_parent: Node2D) -> void:
	var pixels_per_cell: float = type.rotor_texture.get_width() * 0.5 / type.rotor_reach
	var right: Vector2 = IsoMath.cell_to_screen(Vector2(0.0, -1.0)) / pixels_per_cell
	var base: Vector2 = IsoMath.cell_to_screen(Vector2(type.rotor_hub.x, type.rotor_hub.y))
	var slant: Vector2 = IsoMath.cell_to_screen(SHADOW_SLANT)
	# Net vóór het gebouw zelf sorteren.
	position.y = get_sort_y(type.footprint)
	_wall = Transform2D(
		right, Vector2(0.0, HEIGHT) / pixels_per_cell,
		base - Vector2(0.0, type.rotor_hub.z * HEIGHT) - position
	)
	_ground = Transform2D(right, -slant / pixels_per_cell, base + slant * type.rotor_hub.z)
	_shadow = _create_sprite(type.rotor_texture)
	_shadow.modulate = SHADOW_COLOR
	shadow_parent.add_child(_shadow)
	_sprite = _create_sprite(type.rotor_texture)
	add_child(_sprite)
	_turn(0.0)


static func get_sort_y(footprint: Vector2i) -> float:
	var highest: float = 0.0
	for strip: int in range(DepthStrips.count(footprint)):
		highest = maxf(highest, DepthStrips.sort_y(footprint, strip))
	return highest + 0.5


func _process(delta: float) -> void:
	_turn(delta)


func _turn(delta: float) -> void:
	# Hollandse molens draaien van voren gezien linksom.
	_angle = fposmod(_angle - SPEED * delta, TAU)
	var turned: Transform2D = Transform2D(_angle, Vector2.ZERO)
	_sprite.transform = _wall * turned
	_shadow.transform = _ground * turned


func _create_sprite(texture: Texture2D) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	return sprite
