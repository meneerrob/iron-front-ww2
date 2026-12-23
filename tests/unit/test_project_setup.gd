extends "res://tests/test_case.gd"
## Bewaakt dat het project start met de afgesproken instellingen.

const BuildInfoLabel := preload("res://src/ui/build_info_label.gd")


func test_engine_version_is_4_8() -> void:
	var version: Dictionary = Engine.get_version_info()
	check_equal(int(version["major"]), 4, "Godot hoofdversie")
	check_equal(int(version["minor"]), 8, "Godot subversie")


func test_main_scene_can_be_instantiated() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene", "")
	var scene: PackedScene = load(path) as PackedScene
	check(scene != null, "hoofdscene laadt niet: %s" % path)
	if scene == null:
		return
	var root: Node = scene.instantiate()
	check(root != null, "hoofdscene kan niet worden aangemaakt")
	if root != null:
		root.free()


func test_build_info_shows_project_version() -> void:
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	check(not version.is_empty(), "projectversie ontbreekt")
	var info: String = BuildInfoLabel.build_info()
	check(info.contains(version), "versie-informatie toont de projectversie niet")
