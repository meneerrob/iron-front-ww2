class_name SkirmishScenario
extends CountryScenario
## Vrij gevecht zonder doelen: wie zijn basis verliest, verliest het gevecht.

const ENEMY_PROFILE: AiProfile = preload("res://data/ai/medium.tres")


func get_key() -> String:
	return "skirmish"


func get_title() -> String:
	return "VRIJ GEVECHT"


func get_enemy_profile() -> AiProfile:
	return ENEMY_PROFILE
