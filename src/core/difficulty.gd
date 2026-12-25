class_name Difficulty
extends RefCounted
## Moeilijkheid van de computer. Hij houdt zich altijd aan dezelfde regels als de
## speler; alleen zijn tempo en zijn aanvallen verschillen.

enum Level { EASY, NORMAL, HARD }

const NAMES: Dictionary[Level, String] = {
	Level.EASY: "Makkelijk",
	Level.NORMAL: "Gemiddeld",
	Level.HARD: "Moeilijk",
}
const DESCRIPTIONS: Dictionary[Level, String] = {
	Level.EASY: "Minder vijanden, kleinere aanvallen en weinig geschut.",
	Level.NORMAL: "Een gelijkwaardige tegenstander.",
	Level.HARD: "Meer vijanden, grote aanvallen en een zware verdediging.",
}


## Geeft een aangepaste kopie; het profiel zelf blijft zoals het is.
static func adjust(profile: AiProfile, level: Level) -> AiProfile:
	var result: AiProfile = profile.duplicate()
	match level:
		Level.EASY:
			_make_easy(result)
		Level.HARD:
			_make_hard(result)
	return result


## Kleine groepjes die de speler één voor één kan verslaan, en weinig geschut.
static func _make_easy(profile: AiProfile) -> void:
	profile.truck_count = 1
	profile.max_scouts = 1
	profile.max_mortars = 2
	profile.mortar_seconds += 240.0
	profile.army_per_minute *= 0.55
	profile.max_army = roundi(profile.max_army * 0.55)
	profile.first_attack_seconds += 60.0
	profile.first_attack_size = maxi(2, profile.first_attack_size - 2)
	profile.attack_growth = 1
	profile.max_attack_size = roundi(profile.max_attack_size * 0.5)
	profile.artillery_worth *= 2
	var order: Array[BuildingType] = []
	var guns: Array[BuildingType] = []
	for type: BuildingType in profile.build_order:
		if type.weapon != null:
			if guns.has(type):
				continue
			guns.append(type)
		order.append(type)
	profile.build_order = order


## Een groter leger, grotere golven en altijd een wacht bij de basis.
static func _make_hard(profile: AiProfile) -> void:
	profile.truck_count += 2
	profile.max_scouts += 2
	profile.max_mortars += 2
	profile.mortar_seconds *= 0.7
	profile.starting_army += 4.0
	profile.army_per_minute *= 2.2
	profile.max_army = roundi(profile.max_army * 1.9)
	profile.home_guard = 10
	profile.first_attack_size += 4
	profile.attack_growth += 4
	profile.max_attack_size *= 2
	var order: Array[BuildingType] = profile.build_order.duplicate()
	order.append(profile.power_plant)
	for type: BuildingType in profile.build_order:
		if type.weapon != null and order.count(type) <= profile.build_order.count(type):
			order.append(type)
	profile.build_order = order
