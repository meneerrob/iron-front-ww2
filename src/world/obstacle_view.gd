class_name ObstacleView
extends Node2D
## Tekent een obstakel. Huizen krijgen begroeiing langs de muur en laten schade
## zien. Bomen worden doorzichtig bij units en vallen om.

const GROWTH: Texture2D = preload("res://assets/sprites/growth.png")
const GROWTH_ANCHOR: Vector2 = Vector2(52, 40)
const GROWTH_VARIANTS: int = 4
const GROWTH_CHANCE: float = 0.7
## Midden van de lens van een zoeklicht, vanaf de achterste hoek van zijn cel.
const LENS: Vector2 = Vector2(0.0, -10.0)
const FADED: float = 0.34
const FADE_SPEED: float = 5.0
const FALL_SECONDS: float = 0.85
const FALL_ANGLE: float = 1.3

## Liggen in de grondlaag, dus niet onder deze node.
var shadow: Sprite2D
var rotor_shadow: Node2D

var _obstacle: Obstacle
var _damage: DamageView
## Alleen bij bomen.
var _tree: Sprite2D


func setup(obstacle: Obstacle) -> void:
	_obstacle = obstacle
	var type: ObstacleType = obstacle.type
	position = StripSprites.get_corner(obstacle.cell, type.footprint)
	if type.is_forest:
		y_sort_enabled = true
		_tree = StripSprites.add_whole(
			self, type.get_texture_at(obstacle.cell), type.anchor, type.footprint
		)
		_catch_wind(type)
		return
	StripSprites.add_to(
		self, type.get_texture_at(obstacle.cell), type.anchor, type.footprint, type.strip_depths
	)
	_catch_wind(type)
	if type.rubble_texture != null and not type.is_crushable:
		_add_growth(type.footprint)
	if type.lights_texture != null:
		_add_lights(type)
	if type.has_searchlight:
		var beam: SearchlightBeam = SearchlightBeam.new()
		beam.setup(LENS, float(posmod(hash(obstacle.cell), 100)) / 16.0)
		add_child(beam)
	if obstacle.combat.health < obstacle.get_max_health():
		show_damage()


## Doorzichtig zolang er een unit achter of tussen de bomen staat. Geeft true als
## het beeld nog verandert.
func fade(is_faded: bool, delta: float) -> bool:
	var goal: float = FADED if is_faded else 1.0
	modulate.a = move_toward(modulate.a, goal, delta * FADE_SPEED)
	return is_faded or modulate.a < 1.0


## Laat de bomen omvallen en ruimt daarna op.
func fall() -> void:
	if shadow != null:
		shadow.queue_free()
	var side: float = 1.0 if (_obstacle.cell.x + _obstacle.cell.y) % 2 == 0 else -1.0
	var tween: Tween = create_tween()
	tween.tween_property(_tree, "rotation", side * FALL_ANGLE, FALL_SECONDS).set_trans(
		Tween.TRANS_QUAD
	).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "modulate:a", 0.0, 0.35)
	tween.tween_callback(queue_free)


func show_damage() -> void:
	# Heggetjes en karren gaan gewoon stuk, zonder rook en vuur.
	if _obstacle.type.rubble_texture == null or _obstacle.type.is_forest:
		return
	if _damage == null:
		_damage = DamageView.new()
		var type: ObstacleType = _obstacle.type
		_damage.setup(self, type.footprint, type.anchor.y, type.get_texture_at(_obstacle.cell), type.damaged_texture)
		add_child(_damage)
	_damage.show_health(_obstacle.combat.health / _obstacle.get_max_health())


func remove() -> void:
	if shadow != null:
		shadow.queue_free()
	if rotor_shadow != null:
		rotor_shadow.queue_free()
	queue_free()


## Ramen en lampen die in de schemering oplichten.
func _add_lights(type: ObstacleType) -> void:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = type.lights_texture
	sprite.centered = false
	sprite.position.y = (type.footprint.x + type.footprint.y) * IsoMath.HALF_TILE.y - 1.5
	sprite.offset = -type.anchor - sprite.position
	var glow: CanvasItemMaterial = CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sprite.material = glow
	add_child(sprite)


func _catch_wind(type: ObstacleType) -> void:
	if type.sway <= 0.0:
		return
	for child: Node in get_children():
		(child as Sprite2D).material = Wind.get_material(
			type.sway, Wind.get_foot(type.anchor, type.footprint)
		)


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
	var sprite: Sprite2D = Art.create_sheet_sprite(Season.dress(GROWTH), GROWTH_VARIANTS * 2, GROWTH_ANCHOR)
	sprite.frame = first_frame + random.randi_range(0, GROWTH_VARIANTS - 1)
	sprite.position = IsoMath.cell_to_screen(cell)
	add_child(sprite)
