class_name BattleArchive
extends RefCounted
## Bewaart de verslagen van gespeelde gevechten, om de moeilijkheid mee af te stellen.
## De speler zegt er zelf bij hoe het ging, want de cijfers van een rustig gespeeld
## gevecht zeggen niets over de zwaarte.

enum Verdict { NONE, RELAXED, TOO_EASY, RIGHT, TOO_HARD }

const VERDICTS: Dictionary[Verdict, String] = {
	Verdict.RELAXED: "Rustig aan gedaan",
	Verdict.TOO_EASY: "Te makkelijk",
	Verdict.RIGHT: "Precies goed",
	Verdict.TOO_HARD: "Te zwaar",
}
## Namen in het bestand, zodat het los van het spel te lezen is.
const KEYS: Dictionary[Verdict, String] = {
	Verdict.NONE: "", Verdict.RELAXED: "relaxed", Verdict.TOO_EASY: "too_easy",
	Verdict.RIGHT: "right", Verdict.TOO_HARD: "too_hard",
}
const MOST: int = 200

## Tests gebruiken een eigen bestand.
static var path: String = "user://battle_reports.json"


## Header is de beschrijving uit GameSaver: gevecht, niveau, tijd, datum en versie.
static func add(header: Dictionary, has_won: bool, report: BattleReport) -> void:
	var entries: Array = read()
	var entry: Dictionary = header.duplicate()
	entry.merge(report.get_state())
	entry["has_won"] = has_won
	entry["verdict"] = KEYS[Verdict.NONE]
	entries.append(entry)
	_write(entries.slice(-MOST))


## Het oordeel hoort bij het laatst gespeelde gevecht.
static func judge(verdict: Verdict) -> void:
	var entries: Array = read()
	if not entries.is_empty():
		entries[-1]["verdict"] = KEYS[verdict]
		_write(entries)


static func read() -> Array:
	if not FileAccess.file_exists(path):
		return []
	var reader: JSON = JSON.new()
	if reader.parse(FileAccess.get_file_as_string(path)) != OK or reader.data is not Array:
		return []
	return reader.data


static func _write(entries: Array) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(entries))
