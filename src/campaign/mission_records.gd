class_name MissionRecords
extends RefCounted
## Wat de speler per gevecht en per niveau heeft bereikt: de beste tijd en de meeste extra
## doelen. Staat los van de voortgang in Campaign.

## Tests gebruiken een eigen bestand.
static var path: String = "user://records.json"


## Bewaart een overwinning. Geeft true als dit de snelste is op dit niveau.
static func add(key: String, level: Difficulty.Level, seconds: float, extras: int) -> bool:
	if key.is_empty():
		return false
	var records: Dictionary = _read()
	var levels: Dictionary = records.get_or_add(key, {})
	var old: Dictionary = get_record(key, level)
	var is_fastest: bool = old.is_empty() or seconds < old["seconds"]
	levels[str(int(level))] = {
		"seconds": seconds if is_fastest else old["seconds"],
		"extras": maxi(extras, old.get("extras", 0)),
	}
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(records))
	return is_fastest


## "seconds" en "extras" op dit niveau, of leeg als het nog niet gewonnen is.
static func get_record(key: String, level: Difficulty.Level) -> Dictionary:
	var levels: Variant = _read().get(key)
	if levels is not Dictionary:
		return {}
	var record: Variant = (levels as Dictionary).get(str(int(level)))
	if record is not Dictionary or not (record as Dictionary).has_all(["seconds", "extras"]):
		return {}
	return {"seconds": float(record["seconds"]), "extras": int(record["extras"])}


## Het zwaarste niveau waarop dit gevecht gewonnen is, of -1.
static func get_best_level(key: String) -> int:
	var best: int = -1
	for level: Difficulty.Level in Difficulty.NAMES:
		if not get_record(key, level).is_empty():
			best = maxi(best, level)
	return best


static func _read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var reader: JSON = JSON.new()
	if reader.parse(FileAccess.get_file_as_string(path)) != OK or reader.data is not Dictionary:
		return {}
	return reader.data
