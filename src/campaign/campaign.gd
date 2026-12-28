class_name Campaign
extends RefCounted
## Volgorde van de missies en welke de speler al gehaald heeft.

## Tests gebruiken een eigen bestand.
static var path: String = "user://campaign.json"

const FACTION: Faction = preload("res://data/factions/usa.tres")


static func get_missions() -> Array[GDScript]:
	return [
		BeachScenario, BridgeheadScenario, VillageScenario, LastStandScenario, ForestScenario,
		StationScenario, AirfieldScenario, CastleScenario,
	]


## De eerste missie kan altijd; een volgende pas na winst.
static func is_unlocked(index: int) -> bool:
	return index == 0 or is_completed(_get_key(index - 1))


static func is_completed(key: String) -> bool:
	return _read().has(key)


static func complete(key: String) -> void:
	var completed: Array = _read()
	if _find(key) < 0 or completed.has(key):
		return
	completed.append(key)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"completed": completed}))


## De missie na deze, of null als dit de laatste is of geen campagnemissie.
static func get_next(key: String) -> GDScript:
	var index: int = _find(key)
	var missions: Array[GDScript] = get_missions()
	return missions[index + 1] if index >= 0 and index + 1 < missions.size() else null


## Wat in deze missie voor het eerst te bouwen of te trainen is, in de volgorde van het menu.
static func get_new_products(key: String) -> Array[ProductType]:
	var known: Array[ProductType] = []
	for script: GDScript in get_missions():
		var scenario: Scenario = script.new()
		var products: Array[ProductType] = []
		if scenario.can_build():
			var faction: Faction = FACTION.limited_to(scenario.get_available_products()).without(
				scenario.get_later_products()
			)
			products.append_array(faction.buildings)
			products.append_array(faction.units)
		if scenario.get_key() == key:
			return products.filter(
				func(product: ProductType) -> bool: return not known.has(product)
			)
		known.append_array(products)
	return []


static func contains(key: String) -> bool:
	return _find(key) >= 0


static func _find(key: String) -> int:
	for i: int in range(get_missions().size()):
		if _get_key(i) == key:
			return i
	return -1


static func _get_key(index: int) -> String:
	return (get_missions()[index].new() as Scenario).get_key()


static func _read() -> Array:
	if not FileAccess.file_exists(path):
		return []
	var reader: JSON = JSON.new()
	if reader.parse(FileAccess.get_file_as_string(path)) != OK or reader.data is not Dictionary:
		return []
	var completed: Variant = (reader.data as Dictionary).get("completed")
	return completed if completed is Array else []
