class_name SkirmishCoastScenario
extends SkirmishScenario
## Vrij gevecht op de kaart van Het bruggenhoofd.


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
