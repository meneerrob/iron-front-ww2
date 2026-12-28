class_name Building
extends Entity
## Een geplaatst gebouw. De cel is de achterste cel van de voetafdruk.

const TURRET_SPEED: float = 160.0

var type: BuildingType
var cell: Vector2i
## Uit bij gebouwen uit een opgeslagen spel van vóór 0.18.1: daar kan de grond bezet zijn.
var has_yard: bool
var is_repairing: bool = false
## Reparatiekosten die nog geen hele dollar zijn.
var repair_debt: float = 0.0
## Voor een eigen vliegtuig: seconden sinds het vertrok, of negatief als het op zijn plek staat.
var flight: float = -1.0


func _init(building_type: BuildingType, at_cell: Vector2i, of_team: Team = Team.PLAYER) -> void:
	type = building_type
	cell = at_cell
	has_yard = type.has_yard()
	team = of_team
	position = Vector2(cell) + Vector2(type.footprint - Vector2i.ONE) * 0.5
	previous_position = position
	combat = CombatState.new(type.max_health, 0.0)


## Een vliegtuig dat onderweg is, is geen doelwit.
func is_flying() -> bool:
	return flight >= 0.0


## Alle grond die bezet is, dus met het erf. Schoten mikken op het gebouw zelf.
func get_area() -> Rect2i:
	return Rect2i(cell, type.get_size() if has_yard else type.footprint)


## Over het erf heen kan gewoon geschoten worden.
func blocks_fire_at(at_cell: Vector2i) -> bool:
	return type.blocks_fire and Rect2i(cell, type.footprint).has_point(at_cell)


func get_display_name() -> String:
	return type.display_name


func is_protected() -> bool:
	return not type.can_be_destroyed or is_flying()


func get_max_health() -> float:
	return type.max_health


func get_armor() -> WeaponType.Armor:
	if type.is_open_post:
		return WeaponType.Armor.POST
	return WeaponType.Armor.GUN if type.weapon != null else WeaponType.Armor.BUILDING


func get_weapon() -> WeaponType:
	return type.weapon


func has_turret() -> bool:
	return type.turret_texture != null


func get_turret_speed() -> float:
	return TURRET_SPEED


func get_muzzle() -> Vector2:
	return type.muzzle


func get_closest_point(from: Vector2) -> Vector2:
	var half: Vector2 = Vector2(0.5, 0.5)
	return from.clamp(Vector2(cell) - half, Vector2(cell + type.footprint) - half)
