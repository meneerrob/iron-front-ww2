class_name SaveGames
extends RefCounted
## Opgeslagen spellen op schijf. Een bestand heeft twee regels: een korte
## beschrijving voor de lijst, en daaronder het spel zelf met een controlegetal.

const FORMAT: int = 1
const AUTOMATIC: String = "automatisch"
const SLOTS: Array[String] = ["1", "2", "3", "4", "5"]

## Tests gebruiken een eigen map.
static var folder: String = "user://saves"


## Schrijft eerst een tijdelijk bestand, zodat een oud spel heel blijft als het misgaat.
static func write(slot: String, header: Dictionary, state: Dictionary) -> bool:
	var text: String = encode(state)
	var full_header: Dictionary = header.duplicate()
	full_header["format"] = FORMAT
	full_header["checksum"] = text.md5_text()
	DirAccess.make_dir_recursive_absolute(folder)
	var temporary: String = _get_path(slot) + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_line(JSON.stringify(full_header))
	file.store_line(text)
	var is_written: bool = file.get_error() == OK
	file.close()
	return is_written and DirAccess.rename_absolute(temporary, _get_path(slot)) == OK


## Leeg als er niets is opgeslagen of de beschrijving onleesbaar is.
static func read_header(slot: String) -> Dictionary:
	var file: FileAccess = FileAccess.open(_get_path(slot), FileAccess.READ)
	if file == null:
		return {}
	var reader: JSON = JSON.new()
	if reader.parse(file.get_line()) != OK or reader.data is not Dictionary:
		return {}
	var header: Dictionary = reader.data
	for key: String in ["format", "checksum", "scenario", "difficulty", "seconds", "date", "map"]:
		if not header.has(key):
			return {}
	return header


## Of het spel bij deze versie van de game past.
static func is_usable(header: Dictionary) -> bool:
	if header.is_empty() or int(header["format"]) != FORMAT:
		return false
	var script: GDScript = GameSession.find_scenario(str(header["scenario"]))
	return script != null and (script.new() as Scenario).get_map_hash() == header["map"]


## Leeg als het spel ontbreekt, beschadigd is of niet meer past.
static func read_state(slot: String) -> Dictionary:
	var header: Dictionary = read_header(slot)
	if not is_usable(header):
		return {}
	var file: FileAccess = FileAccess.open(_get_path(slot), FileAccess.READ)
	file.get_line()
	var text: String = file.get_line()
	return decode(text) if text.md5_text() == header["checksum"] else {}


## Er is iets om te laden.
static func has_any() -> bool:
	return ([AUTOMATIC] + SLOTS).any(
		func(slot: String) -> bool: return is_usable(read_header(slot))
	)


## JSON kent geen cellen of hele getallen; from_native schrijft het soort erbij.
static func encode(state: Dictionary) -> String:
	return JSON.stringify(JSON.from_native(state), "", false, true)


static func decode(text: String) -> Dictionary:
	var reader: JSON = JSON.new()
	if reader.parse(text) != OK:
		return {}
	var state: Variant = JSON.to_native(reader.data)
	return state if state is Dictionary else {}


static func _get_path(slot: String) -> String:
	return folder.path_join("spel_%s.json" % slot)
