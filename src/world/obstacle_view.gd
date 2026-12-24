class_name ObstacleView
extends Node2D
## Tekent een obstakel. Huizen krijgen begroeiing langs de muur en laten schade zien.

const GROWTH: Texture2D = preload("res://assets/sprites/growth.png")
const GROWTH_ANCHOR: Vector2 = Vector2(52, 40)
const GROWTH_VARIANTS: int = 4
const GROWTH_CHANCE: float = 0.7

## Liggen in de grondlaag, dus niet onder deze node.
var shadow: Sprite2D
var rotor_shadow: Node2D

var _obstacle: Obstacle
var _damage: DamageView


func setup(obstacle: Obstacle) -> void:
	_obstacle = obstacle
	var type: ObstacleType = obstacle.type
	position = StripSprites.get_corner(obstacle.cell)
	StripSprites.add_to(self, type.texture, type.anchor, type.footprint, type.strip_depths)
	if type.rubble_texture != null:
		_add_growth(type.footprint)
	if obstacle.combat.health < obstacle.get_max_health():
		show_damage()


func show_damage() -> void:
	# Heggetjes en karren gaan gewoon stuk, zonder rook en vuur.
	if _obstacle.type.rubble_texture == null:
		return
	if _damage == null:
		_damage = DamageView.new()
		_damage.setup(self, _obstacle.type.footprint, _obstacle.type.anchor.y)
		add_child(_damage)
	_damage.show_health(_obstacle.combat.health / _obstacle.get_max_health())


func remove() -> void:
	if shadow != null:
		shadow.queue_free()
	if rotor_shadow != null:
		rotor_shadow.queue_free()
	queue_free()


## Gras langs de twee muren die in beeld zijn. Steeds hetzelfde voor dezelfde plek.
func _add_growth(footprint: Vector2i) -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = _obstacle.cell.x * 1009 + _obstacle.cell.y
	for i: int in range(footprint.x):
		_add_tuft(Vector2(i + 0.5, footprint.y - 0.1), 0, random)
	for j: int in range(footprint.y):
		_add_tuft(Vector2(footprint.x - 0.1, j + 0.5), GROWTH_VARIANTS, random)


func _add_tuft(cell: Vector2, first_frame: int, random: RandomNumberGenerator) -> void:
	if random.randf() > GROWTH_CHANCE:
		return
	var sprite: Sprite2D = Art.create_sheet_sprite(GROWTH, GROWTH_VARIANTS * 2, GROWTH_ANCHOR)
	sprite.frame = first_frame + random.randi_range(0, GROWTH_VARIANTS - 1)
	sprite.position = IsoMath.cell_to_screen(cell)
	add_child(sprite)
