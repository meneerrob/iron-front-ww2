class_name MissionStatus
extends RefCounted
## Teller die tijdens een missie in beeld staat, zoals de volgende aanval.

var title: String
var text: String
## Rood in beeld, met een waarschuwing als het begint.
var is_warning: bool


func _init(heading: String, line: String, warning: bool = false) -> void:
	title = heading
	text = line
	is_warning = warning
