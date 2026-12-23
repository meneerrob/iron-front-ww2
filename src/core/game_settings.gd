class_name GameSettings
extends RefCounted
## Instellingen van de speler, bewaard als JSON in de gebruikersmap.

const PATH: String = "user://settings.json"
const EFFECTS_BUS: StringName = &"Effecten"
const INTERFACE_BUS: StringName = &"Interface"
const MUSIC_BUS: StringName = &"Sfeer"
const DEFAULTS: Dictionary[String, Variant] = {
	"effects_volume": 0.8,
	"interface_volume": 0.7,
	"music_volume": 0.6,
	"is_fullscreen": false,
}

static var _values: Dictionary[String, Variant] = DEFAULTS.duplicate()


static func get_value(key: String) -> Variant:
	return _values[key]


static func set_value(key: String, value: Variant) -> void:
	_values[key] = value
	apply()


static func load_from_disk() -> void:
	_values = parse(FileAccess.get_file_as_string(PATH) if FileAccess.file_exists(PATH) else "")
	apply()


static func save_to_disk() -> void:
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_values, "\t"))


## Leest instellingen; onbekende of ongeldige waarden worden de standaard.
static func parse(json: String) -> Dictionary[String, Variant]:
	var values: Dictionary[String, Variant] = DEFAULTS.duplicate()
	var reader: JSON = JSON.new()
	if reader.parse(json) != OK or reader.data is not Dictionary:
		return values
	var stored: Dictionary = reader.data
	for key: String in DEFAULTS:
		var value: Variant = stored.get(key)
		if value is float and DEFAULTS[key] is float:
			values[key] = clampf(value, 0.0, 1.0)
		elif value is bool and DEFAULTS[key] is bool:
			values[key] = value
	return values


static func apply() -> void:
	_set_volume(EFFECTS_BUS, _values["effects_volume"])
	_set_volume(INTERFACE_BUS, _values["interface_volume"])
	_set_volume(MUSIC_BUS, _values["music_volume"])
	_apply_window_mode()


static func _set_volume(bus_name: StringName, volume: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(index, volume <= 0.0)


## In de editor blijft het venster zoals het is, omdat de game daar ingebed is.
static func _apply_window_mode() -> void:
	if OS.has_feature("editor") or DisplayServer.get_name() == "headless":
		return
	var is_fullscreen: bool = (
		DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	)
	if _values["is_fullscreen"] != is_fullscreen:
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if _values["is_fullscreen"]
			else DisplayServer.WINDOW_MODE_MAXIMIZED
		)
