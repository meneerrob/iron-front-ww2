class_name SkirmishHarbourScenario
extends SkirmishScenario
## Vrij gevecht in Havenstad: de testkaart met nieuwe gebouwen, landschappen en regels. Haven,
## hospitaal en garage zijn te veroveren, en engineers kunnen de bruggen opblazen en herstellen.

const LARGE_MAP_PROFILE: AiProfile = preload("res://data/ai/medium_large_map.tres")
## Zelfde begin als op Akkerland: twee tanks naast de basis.
const TANKS: Array[Vector2i] = [Vector2i(20, 50), Vector2i(20, 59)]


func get_key() -> String:
	return "skirmish_harbour"


func get_map_path() -> String:
	return "res://data/maps/harbour_town.json"


func get_map_name() -> String:
	return "Havenstad"


func get_map_description() -> String:
	return "Groot. Verover de haven, het hospitaal en de garage. Engineers blazen bruggen op."


## Heldere zomerdag met overdrijvende wolken.
func get_mood() -> Mood:
	return Mood.create(Color(1.0, 0.99, 0.95), 0.0, Color.WHITE, 0.26)


func has_bridge_work() -> bool:
	return true


func get_enemy_profile() -> AiProfile:
	return LARGE_MAP_PROFILE


func create_units() -> Array[Unit]:
	var units: Array[Unit] = super()
	for cell: Vector2i in TANKS:
		units.append(Unit.new(get_start_tank(), cell, Vector2.RIGHT))
	return units
