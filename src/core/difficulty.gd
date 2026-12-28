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
## Zoveel van elk soort geschut zet de computer er op Makkelijk bij.
const MAX_EASY_GUNS: int = 2
## Zoveel huizen houdt de computer bezet, met hooguit zoveel soldaten per huis.
const HELD_HOUSES: Dictionary[Level, int] = {Level.EASY: 2, Level.NORMAL: 4, Level.HARD: 6}
const HOUSE_SQUAD: Dictionary[Level, int] = {Level.EASY: 2, Level.NORMAL: 3, Level.HARD: 4}
const DESCRIPTIONS: Dictionary[Level, String] = {
	Level.EASY: "Minder vijanden, kleinere aanvallen en weinig geschut.",
	Level.NORMAL: "Een gelijkwaardige tegenstander.",
	Level.HARD: "Meer vijanden, grote aanvallen en een zware verdediging.",
}


## Geeft een aangepaste kopie; het profiel zelf blijft zoals het is.
static func adjust(profile: AiProfile, level: Level) -> AiProfile:
	var result: AiProfile = profile.duplicate()
	result.held_houses = HELD_HOUSES[level]
	result.house_squad = HOUSE_SQUAD[level]
	match level:
		Level.EASY:
			_make_easy(result)
		Level.HARD:
			_make_hard(result)
	return result


## Kleinere aanvallen die later zwaarder worden, en weinig geschut.
static func _make_easy(profile: AiProfile) -> void:
	profile.truck_count = mini(profile.truck_count, 2)
	profile.max_scouts = 1
	profile.max_mortars = 2
	profile.max_snipers = 1
	profile.max_engineers = 1
	profile.max_howitzers = 1
	profile.mortar_seconds += 240.0
	profile.army_per_minute *= 0.75
	profile.max_army = roundi(profile.max_army * 0.75)
	profile.first_attack_seconds += 30.0
	profile.armor_seconds += 90.0
	profile.first_attack_size = maxi(2, profile.first_attack_size - 2)
	profile.attack_growth = mini(profile.attack_growth, 2)
	profile.max_attack_size = roundi(profile.max_attack_size * 0.7)
	profile.offensive_scale = minf(profile.offensive_scale, 1.5)
	profile.artillery_worth *= 2
	profile.extra_trucks = 0
	profile.surplus_army = 0
	profile.flank_chance *= 0.5
	profile.splits_offensives = false
	profile.raid_size = mini(profile.raid_size, 1)
	profile.first_raid_seconds += 240.0
	profile.raid_interval *= 2.0
	var order: Array[BuildingType] = []
	var guns: Array[BuildingType] = []
	for type: BuildingType in profile.build_order:
		if type.weapon != null:
			if guns.count(type) >= MAX_EASY_GUNS:
				continue
			guns.append(type)
		order.append(type)
	profile.build_order = order


## Een groter leger, grotere golven en altijd een wacht bij de basis.
static func _make_hard(profile: AiProfile) -> void:
	profile.truck_count += 2
	profile.max_scouts += 2
	profile.max_mortars += 2
	profile.max_snipers += 1
	profile.max_engineers += 1
	profile.max_howitzers += 1
	profile.mortar_seconds *= 0.7
	profile.starting_army += 4.0
	profile.army_per_minute *= 2.2
	profile.max_army = roundi(profile.max_army * 1.9)
	profile.home_guard = 10
	if profile.raid_size > 0:
		profile.raid_size += 1
	profile.raid_interval *= 0.75
	profile.flank_chance = minf(1.0, profile.flank_chance * 1.3)
	profile.first_attack_size += 4
	profile.attack_growth += 4
	profile.max_attack_size *= 2
	var order: Array[BuildingType] = profile.build_order.duplicate()
	order.append(profile.power_plant)
	for type: BuildingType in profile.build_order:
		if type.weapon != null and order.count(type) <= profile.build_order.count(type):
			order.append(type)
	profile.build_order = order
