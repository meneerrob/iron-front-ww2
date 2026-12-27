class_name SkirmishHillsScenario
extends SkirmishScenario
## Vrij gevecht op een kaart met heuvels waar je overheen kunt rijden.

const LARGE_MAP_PROFILE: AiProfile = preload("res://data/ai/medium_large_map.tres")
const TANKS: Array[Vector2i] = [Vector2i(20, 88), Vector2i(20, 91)]


func get_key() -> String:
	return "skirmish_hills"


func get_map_path() -> String:
	return "res://data/maps/heights.json"


func get_map_name() -> String:
	return "Heuvelland"


func get_map_description() -> String:
	return "Groot. Vanaf een top schiet je verder, achter een heuvel ben je veilig voor kanonnen."


func get_enemy_profile() -> AiProfile:
	return LARGE_MAP_PROFILE


func create_units() -> Array[Unit]:
	var units: Array[Unit] = super()
	for cell: Vector2i in TANKS:
		units.append(Unit.new(get_start_tank(), cell, Vector2.RIGHT))
	return units
