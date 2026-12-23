class_name Scenario
extends RefCounted
## Beginsituatie van een spel. Subklassen vullen in wat ze nodig hebben.


func get_title() -> String:
	return ""


## Tekst vooraf. Leeg betekent meteen beginnen.
func get_briefing() -> String:
	return ""


func create_objectives() -> Array[Objective]:
	return []


func create_map(catalog: TerrainCatalog) -> MapData:
	return TestMapBuilder.build(catalog)


## Kliffen en bruggen: alleen beeld, het terrein bepaalt al waar units komen.
func create_scenery() -> Array[Obstacle]:
	return TestMapBuilder.create_scenery()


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
