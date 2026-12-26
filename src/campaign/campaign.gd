class_name Campaign
extends RefCounted
## Volgorde van de missies en welke de speler al gehaald heeft.

## Tests gebruiken een eigen bestand.
static var path: String = "user://campaign.json"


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
