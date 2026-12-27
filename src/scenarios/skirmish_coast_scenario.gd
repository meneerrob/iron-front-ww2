class_name SkirmishCoastScenario
extends SkirmishScenario
## Vrij gevecht op de kaart van Het bruggenhoofd.

const LARGE_MAP_PROFILE: AiProfile = preload("res://data/ai/medium_large_map.tres")
## Zelfde begin als op Akkerland: twee tanks naast de basis.
const TANKS: Array[Vector2i] = [Vector2i(42, 67), Vector2i(42, 70)]


func get_key() -> String:
	return "skirmish_coast"


func get_map_path() -> String:
	return "res://data/maps/bridgehead.json"


func get_map_name() -> String:
	return "Achter de kust"


func get_map_description() -> String:
	return "Groot, met dorpen en lange wegen. Je hebt meer tijd om op te bouwen."


## Heldere dag met overdrijvende wolken.
func get_mood() -> Mood:
	return Mood.create(Color(1.0, 0.99, 0.95), 0.0, Color.WHITE, 0.26)


func get_enemy_profile() -> AiProfile:
	return LARGE_MAP_PROFILE


func create_units() -> Array[Unit]:
	var units: Array[Unit] = super()
	for cell: Vector2i in TANKS:
		units.append(Unit.new(get_start_tank(), cell, Vector2.RIGHT))
	return units
