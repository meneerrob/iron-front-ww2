class_name RadioMessage
extends RefCounted
## Iets wat een personage over de radio zegt.

enum Speaker { CAPTAIN, SERGEANT }

const NAMES: Dictionary[Speaker, String] = {
	Speaker.CAPTAIN: "Kapitein Walker",
	Speaker.SERGEANT: "Sergeant Riley",
}
const PORTRAITS: Dictionary[Speaker, Texture2D] = {
	Speaker.CAPTAIN: preload("res://assets/sprites/portrait_captain.png"),
	Speaker.SERGEANT: preload("res://assets/sprites/portrait_sergeant.png"),
}

var speaker: Speaker
var text: String
## Speltijd waarop het bericht kwam, voor het teruglezen.
var seconds: float = 0.0


func _init(who: Speaker, what: String) -> void:
	speaker = who
	text = what


## Leestijd in seconden.
func get_duration() -> float:
	return 2.5 + text.length() * 0.055
