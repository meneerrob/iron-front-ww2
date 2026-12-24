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
	Level.EASY: "De vijand valt later aan, met kleine groepen.",
	Level.NORMAL: "Een gelijkwaardige tegenstander.",
	Level.HARD: "De vijand bouwt snel een groot leger en valt vaak aan.",
}


## Geeft een aangepaste kopie; het profiel zelf blijft zoals het is.
static func adjust(profile: AiProfile, level: Level) -> AiProfile:
	var result: AiProfile = profile.duplicate()
	match level:
		Level.EASY:
			result.truck_count = maxi(1, profile.truck_count - 1)
			result.max_scouts = 1
			result.max_mortars = 2
			result.mortar_seconds += 240.0
			result.army_per_minute *= 0.6
			result.max_army = roundi(profile.max_army * 0.6)
			result.first_attack_seconds += 120.0
			result.attack_interval *= 1.4
			result.first_attack_size = maxi(2, profile.first_attack_size - 2)
			result.attack_growth = 1
			result.max_attack_size = roundi(profile.max_attack_size * 0.6)
		Level.HARD:
			result.truck_count += 1
			result.max_scouts += 2
			result.max_mortars += 2
			result.mortar_seconds *= 0.7
			result.army_per_minute *= 1.6
			result.max_army = roundi(profile.max_army * 1.5)
			result.first_attack_seconds *= 0.8
			result.attack_interval *= 0.8
			result.first_attack_size += 2
			result.attack_growth += 1
			result.max_attack_size = roundi(profile.max_attack_size * 1.5)
	return result
