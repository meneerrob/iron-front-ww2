class_name Obstacle
extends Entity
## Een geplaatst obstakel, zoals een huis of een boom. De cel is de achterste cel
## van de voetafdruk. Hoort bij geen partij, behalve zolang er soldaten in zitten; sommige
## kunnen kapotgeschoten worden.

var type: ObstacleType
var cell: Vector2i
## Wie er binnen zit, op volgorde van binnenkomst. Alleen GarrisonSystem wijzigt dit.
var occupants: Array[Unit] = []


func _init(obstacle_type: ObstacleType, at_cell: Vector2i) -> void:
	type = obstacle_type
	cell = at_cell
	team = Team.NEUTRAL
	position = Vector2(cell) + Vector2(type.footprint - Vector2i.ONE) * 0.5
	previous_position = position
	combat = CombatState.new(maxf(type.max_health, 1.0), 0.0)


func is_destructible() -> bool:
	return type.max_health > 0.0


func can_be_attacked_by(other: Entity) -> bool:
	return is_destructible() and team != other.team


## Of er iemand binnen zit die terugschiet.
func is_armed() -> bool:
	return occupants.any(func(unit: Unit) -> bool: return unit.type.weapon != null)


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
