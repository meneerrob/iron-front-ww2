class_name LocalSounds
extends RefCounted
## Geluiden die alleen op deze computer staan en niet in de repository.
## Voor `cannon_heavy.wav` gelden `local/cannon_heavy_1.wav`, `_2.wav` en verder;
## staan die er niet, dan klinkt het gewone geluid.

const FOLDER: String = "res://assets/audio/local/"

static var _cache: Dictionary[AudioStream, Array] = {}


static func replace(choices: Array[AudioStream]) -> Array[AudioStream]:
	if choices.is_empty():
		return choices
	if not _cache.has(choices[0]):
		var found: Array[AudioStream] = load_variants(FOLDER, get_sound_name(choices[0].resource_path))
		_cache[choices[0]] = choices if found.is_empty() else found
	return _cache[choices[0]]


## `explosion_large_2.wav` hoort bij de soort `explosion_large`.
static func get_sound_name(path: String) -> String:
	var name: String = path.get_file().get_basename()
	return name.left(name.rfind("_")) if name.get_slice("_", name.get_slice_count("_") - 1).is_valid_int() else name


## De map heeft een .gdignore, dus Godot importeert de bestanden niet zelf.
static func load_variants(folder: String, name: String) -> Array[AudioStream]:
	var found: Array[AudioStream] = []
	while not name.is_empty():
		var path: String = "%s%s_%d.wav" % [folder, name, found.size() + 1]
		if not FileAccess.file_exists(path):
			break
		var stream: AudioStreamWAV = AudioStreamWAV.load_from_file(path)
		if stream == null:
			break
		found.append(stream)
	return found
