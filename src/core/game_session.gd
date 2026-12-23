class_name GameSession
extends RefCounted
## Onthoudt tussen de scenes welk scenario gespeeld wordt.

const GAME_SCENE: String = "res://scenes/main/main.tscn"
const MENU_SCENE: String = "res://scenes/menu/main_menu.tscn"

## Klasse van het scenario; elke start maakt een nieuw exemplaar.
static var scenario_script: GDScript = FirstStrikeScenario


static func create_scenario() -> Scenario:
	return scenario_script.new() as Scenario


static func start(tree: SceneTree, script: GDScript) -> void:
	scenario_script = script
	restart(tree)


static func restart(tree: SceneTree) -> void:
	tree.paused = false
	tree.change_scene_to_file(GAME_SCENE)


static func open_menu(tree: SceneTree) -> void:
	tree.paused = false
	tree.change_scene_to_file(MENU_SCENE)
