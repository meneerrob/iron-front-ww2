class_name Obstacle
extends Entity
## Een geplaatst obstakel, zoals een huis of een boom. De cel is de achterste cel
## van de voetafdruk. Hoort bij geen partij; sommige kunnen kapotgeschoten worden.

var type: ObstacleType
var cell: Vector2i


func _init(obstacle_type: ObstacleType, at_cell: Vector2i) -> void:
	type = obstacle_type
	cell = at_cell
	team = Team.NEUTRAL
	position = Vector2(cell) + Vector2(type.footprint - Vector2i.ONE) * 0.5
	previous_position = position
	combat = CombatState.new(maxf(type.max_health, 1.0), 0.0)


func is_destructible() -> bool:
	return type.max_health > 0.0


func can_be_attacked_by(_other: Entity) -> bool:
	return is_destructible()


func blocks_fire_at(_at_cell: Vector2i) -> bool:
	return type.blocks_fire


func get_area() -> Rect2i:
	return Rect2i(cell, type.footprint)


func get_display_name() -> String:
	return type.display_name


func get_max_health() -> float:
	return maxf(type.max_health, 1.0)


func get_armor() -> WeaponType.Armor:
	return WeaponType.Armor.BUILDING


func get_closest_point(from: Vector2) -> Vector2:
	var half: Vector2 = Vector2(0.5, 0.5)
	return from.clamp(Vector2(cell) - half, Vector2(cell + type.footprint) - half)
