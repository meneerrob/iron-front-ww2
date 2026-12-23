extends Label
## Toont projectnaam, projectversie en engineversie, zodat bij een speeltest
## altijd zichtbaar is welke build draait.


func _ready() -> void:
	text = build_info()


static func build_info() -> String:
	var project_name: String = ProjectSettings.get_setting("application/config/name", "")
	var project_version: String = ProjectSettings.get_setting("application/config/version", "")
	var engine_version: String = Engine.get_version_info()["string"]
	return "%s\nVersie %s\nGodot %s" % [project_name, project_version, engine_version]
