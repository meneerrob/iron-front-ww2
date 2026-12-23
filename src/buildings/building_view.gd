class_name BuildingView
extends Node2D
## Tekent een gebouw, zo nodig met draaiend geschut.

const RISE_SECONDS: float = 0.6
const TURRET_DIRECTIONS: int = 32

## Ligt in de grondlaag, dus niet onder deze node.
var shadow: Sprite2D

var _building: Building
var _turret: Sprite2D
var _health_bar: HealthBar


func setup(building: Building) -> void:
	_building = building
	var type: BuildingType = building.type
	position = StripSprites.get_corner(building.cell)
	StripSprites.add_to(self, type.texture, type.anchor, type.footprint)
	var center: Vector2 = IsoMath.cell_to_screen(Vector2(type.footprint) * 0.5)
	if type.turret_texture != null:
		# Net vóór het gebouw zelf sorteren.
		var forward: Vector2 = Vector2(0.0, 1.0)
		_turret = Art.create_sheet_sprite(
			type.turret_texture, TURRET_DIRECTIONS, type.turret_anchor + forward
		)
		_turret.position = center + forward
		add_child(_turret)
	_health_bar = HealthBar.new()
	_health_bar.setup_for(building, 40.0 + 24.0 * type.footprint.x)
	_health_bar.position = Vector2(center.x, -type.anchor.y * 0.7)
	add_child(_health_bar)
	refresh()


## Laat het gebouw kort opkomen na het plaatsen.
func play_construction() -> void:
	modulate = Color(1.0, 1.0, 1.0, 0.0)
	scale = Vector2(1.0, 0.75)
	shadow.modulate.a = 0.0
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(shadow, "modulate:a", 1.0, RISE_SECONDS)
	tween.tween_property(self, "modulate:a", 1.0, RISE_SECONDS * 0.5)
	tween.tween_property(self, "scale", Vector2.ONE, RISE_SECONDS).set_trans(Tween.TRANS_BACK)


func refresh() -> void:
	if _turret != null:
		var direction: Vector2 = Vector2.from_angle(_building.combat.turret_angle)
		_turret.frame = Facing.to_index(direction, TURRET_DIRECTIONS)
	_health_bar.update(_building.combat.health / _building.type.max_health, false)
