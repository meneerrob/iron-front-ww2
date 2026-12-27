class_name SkirmishRiverScenario
extends SkirmishScenario
## Vrij gevecht op de kaart van Operation First Strike.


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
