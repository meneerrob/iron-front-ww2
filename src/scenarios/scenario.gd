class_name Scenario
extends RefCounted
## Beginsituatie van een spel. Subklassen vullen in wat ze nodig hebben.


func create_obstacles() -> Array[Obstacle]:
	return []


func create_units() -> Array[Unit]:
	return []


func create_buildings() -> Array[Building]:
	return []


func create_supply_points() -> Array[SupplyPoint]:
	return []


func get_start_credits() -> int:
	return 0


## De computertegenstander, of null als er geen is.
func get_enemy_profile() -> AiProfile:
	return null


## Cel waar de camera begint.
func get_start_cell() -> Vector2:
	return Vector2(31.5, 31.5)
