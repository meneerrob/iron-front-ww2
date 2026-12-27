class_name Matchup
extends RefCounted
## Zegt in één regel waar iets goed en slecht tegen is. Volgt uit de schadefactoren van
## het wapen, zodat de uitleg altijd bij de echte waarden past.

const GOOD_FROM: float = 0.9
const WEAK_UNTIL: float = 0.5
const GOOD: String = "Goed tegen: "
const WEAK: String = "Slecht tegen: "
const WEAK_FLANKS: String = "Kwetsbaar van opzij en van achteren"
const HITS_FLANKS: String = "Doet tanks meer schade van opzij en van achteren"
const NAMES: Dictionary[WeaponType.Armor, String] = {
	WeaponType.Armor.NONE: "infanterie",
	WeaponType.Armor.LIGHT: "lichte voertuigen",
	WeaponType.Armor.HEAVY: "tanks",
	WeaponType.Armor.GUN: "geschut",
	WeaponType.Armor.BUILDING: "gebouwen",
}


## Nul tot vier regels voor in een tooltip.
static func describe(type: ProductType) -> PackedStringArray:
	var building: BuildingType = type as BuildingType
	if building != null and building.air_defense_range > 0.0:
		return [GOOD + "vliegtuigen"]
	var weapon: WeaponType = get_weapon(type)
	if weapon == null:
		return []
	var lines: PackedStringArray = []
	var good: PackedStringArray = _list(weapon, func(factor: float) -> bool: return factor >= GOOD_FROM)
	var weak: PackedStringArray = _list(weapon, func(factor: float) -> bool: return factor <= WEAK_UNTIL)
	if not good.is_empty():
		lines.append(GOOD + _join(good))
	if not weak.is_empty():
		lines.append(WEAK + _join(weak))
	var unit: UnitType = type as UnitType
	if unit != null and unit.has_weak_flanks:
		lines.append(WEAK_FLANKS)
	elif weapon.projectile_speed > 0.0 and not weapon.is_indirect:
		if weapon.get_damage_against(WeaponType.Armor.HEAVY) >= weapon.damage * GOOD_FROM:
			lines.append(HITS_FLANKS)
	if weapon.min_range > 0.0:
		lines.append("Schiet niet op doelen binnen %d vakjes" % roundi(weapon.min_range))
	return lines


static func get_weapon(type: ProductType) -> WeaponType:
	if type is BuildingType:
		return (type as BuildingType).weapon
	return (type as UnitType).weapon if type is UnitType else null


static func _list(weapon: WeaponType, belongs: Callable) -> PackedStringArray:
	var names: PackedStringArray = []
	for armor: WeaponType.Armor in NAMES:
		if belongs.call(weapon.get_damage_against(armor) / weapon.damage):
			names.append(NAMES[armor])
	# Granaten die op een plek vallen, missen wie alleen loopt.
	if weapon.is_indirect and names.has(NAMES[WeaponType.Armor.NONE]):
		names[names.find(NAMES[WeaponType.Armor.NONE])] = "groepen infanterie"
	var light: int = names.find(NAMES[WeaponType.Armor.LIGHT])
	if light >= 0 and names.has(NAMES[WeaponType.Armor.HEAVY]):
		names[light] = "voertuigen"
		names.remove_at(light + 1)
	return names


static func _join(names: PackedStringArray) -> String:
	if names.size() == 1:
		return names[0]
	return ", ".join(names.slice(0, -1)) + " en " + names[-1]
