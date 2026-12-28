class_name SkirmishScenario
extends CountryScenario
## Vrij gevecht zonder doelen: wie zijn basis verliest, verliest het gevecht. Subklassen geven
## een andere kaart.

const ENEMY_PROFILE: AiProfile = preload("res://data/ai/medium.tres")


func get_key() -> String:
	return "skirmish"


func get_title() -> String:
	return "VRIJ GEVECHT: %s" % get_map_name().to_upper()


func get_map_name() -> String:
	return "Akkerland"


func get_map_description() -> String:
	return "Klein en open, met twee bruggen. De vijand staat al snel voor de deur."


func get_briefing_map() -> Texture2D:
	return load(BRIEFING_MAP % get_key()) as Texture2D


## De kaarten waar de speler uit kan kiezen.
static func get_maps() -> Array[GDScript]:
	return [SkirmishScenario, SkirmishRiverScenario, SkirmishCoastScenario, SkirmishHarbourScenario]


## Lichte tanks: de zware moet je eerst verdienen.
func get_start_tank() -> UnitType:
	return STUART


func get_enemy_profile() -> AiProfile:
	return ENEMY_PROFILE
