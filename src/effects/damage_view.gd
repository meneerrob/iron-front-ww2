class_name DamageView
extends Node2D
## Laat aan een gebouw zien hoe kapot het is: roet en gaten, daarna rook en vuur.

const SHADER: Shader = preload("res://src/effects/damage.gdshader")
const NOISE: Texture2D = preload("res://assets/sprites/noise_soft.png")
const FIRE: Texture2D = preload("res://assets/sprites/fire.png")
const FIRE_FRAMES: int = 24
const FIRE_SPEED: float = 20.0
## Onder deze conditie verschijnt er rook, en daaronder vuur.
const SMOKE_BELOW: float = 0.62
const FIRE_BELOW: float = 0.38
const FIRE_SCALE: float = 0.9

var _owner: Node2D
var _material: ShaderMaterial
var _smokes: Array[SmokeSource] = []
var _fires: Array[LoopedSheet] = []
var _spots: Array[Vector2] = []
var _shown: float = 1.0


## Height is hoe hoog het gebouw is, in pixels.
func setup(target: Node2D, footprint: Vector2i, height: float) -> void:
	_owner = target
	var front: float = (footprint.x + footprint.y) * IsoMath.HALF_TILE.y
	# Vóór het gebouw sorteren.
	position.y = front - 1.0
	for i: int in range(maxi(2, footprint.x * footprint.y / 2)):
		var cell: Vector2 = Vector2(footprint) * Vector2(randf_range(0.25, 0.8), randf_range(0.25, 0.8))
		var lift: float = height * randf_range(0.3, 0.75)
		_spots.append(IsoMath.cell_to_screen(cell) - Vector2(0.0, lift) - position)


func show_health(health: float) -> void:
	if is_equal_approx(health, _shown):
		return
	_shown = health
	if _material == null:
		_create_material()
	_material.set_shader_parameter("damage", clampf(1.0 - health, 0.0, 1.0))
	_show_smoke(health < SMOKE_BELOW, health < FIRE_BELOW)


func _create_material() -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("noise", NOISE)
	_material.set_shader_parameter("shift", randf())
	for child: Node in _owner.get_children():
		if child is Sprite2D and not child is LoopedSheet:
			(child as Sprite2D).material = _material


func _show_smoke(has_smoke: bool, has_fire: bool) -> void:
	if has_smoke and _smokes.is_empty():
		for spot: Vector2 in _spots.slice(0, 2):
			var smoke: SmokeSource = SmokeSource.new()
			smoke.position = spot
			smoke.is_dark = true
			smoke.size = 1.0
			smoke.interval = 0.34
			add_child(smoke)
			_smokes.append(smoke)
	if has_fire and _fires.is_empty():
		for spot: Vector2 in _spots:
			var fire: LoopedSheet = LoopedSheet.new()
			fire.setup(FIRE, FIRE_FRAMES, FIRE_SPEED)
			fire.position = spot
			fire.scale = Vector2.ONE * FIRE_SCALE * randf_range(0.7, 1.2) * Art.SCALE
			fire.offset.y = -34.0
			add_child(fire)
			_fires.append(fire)
	for smoke: SmokeSource in _smokes:
		smoke.visible = has_smoke
	for fire: LoopedSheet in _fires:
		fire.visible = has_fire
