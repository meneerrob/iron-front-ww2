class_name SkirmishRiverScenario
extends SkirmishScenario
## Vrij gevecht op de kaart van Operation First Strike.

const LARGE_MAP_PROFILE: AiProfile = preload("res://data/ai/medium_large_map.tres")
## Zelfde begin als op Akkerland: twee tanks naast de basis.
const TANKS: Array[Vector2i] = [Vector2i(25, 90), Vector2i(25, 93)]


func get_key() -> String:
	return "skirmish_river"


func get_map_path() -> String:
	return "res://data/maps/first_strike.json"


func get_map_name() -> String:
	return "Drie bruggen"


func get_map_description() -> String:
	return "Middelgroot. De vijand bewaakt elke brug en heeft al een paar tanks."


## Najaar: laag licht en dunne nevel.
func get_mood() -> Mood:
	return Mood.create(Color(1.0, 0.94, 0.84), 0.12, Color(0.8, 0.78, 0.72), 0.2)


func get_season() -> Season.Kind:
	return Season.Kind.AUTUMN


func get_enemy_profile() -> AiProfile:
	return LARGE_MAP_PROFILE


func create_units() -> Array[Unit]:
	var units: Array[Unit] = super()
	for cell: Vector2i in TANKS:
		units.append(Unit.new(get_start_tank(), cell, Vector2.RIGHT))
	return units
