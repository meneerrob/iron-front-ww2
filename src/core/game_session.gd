class_name GameSession
extends RefCounted
## Onthoudt tussen de scenes welk scenario gespeeld wordt, hoe moeilijk, en of er
## een opgeslagen spel verdergaat.

const GAME_SCENE: String = "res://scenes/main/main.tscn"
const MENU_SCENE: String = "res://scenes/menu/main_menu.tscn"

## Klasse van het scenario; elke start maakt een nieuw exemplaar.
static var scenario_script: GDScript = FirstStrikeScenario
static var difficulty: Difficulty.Level = Difficulty.Level.NORMAL
static var _saved_game: Dictionary = {}


static func create_scenario() -> Scenario:
	var scenario: Scenario = scenario_script.new()
	scenario.difficulty = difficulty
	return scenario


## Het scenario met deze naam in een opgeslagen spel, of null.
static func find_scenario(key: String) -> GDScript:
	var scripts: Array[GDScript] = [FirstStrikeScenario]
	scripts.append_array(SkirmishScenario.get_maps())
	scripts.append_array(Campaign.get_missions())
	for script: GDScript in scripts:
		if (script.new() as Scenario).get_key() == key:
			return script
	return null


static func start(tree: SceneTree, script: GDScript, level: Difficulty.Level) -> void:
	scenario_script = script
	difficulty = level
	restart(tree)


static func restart(tree: SceneTree) -> void:
	tree.paused = false
	tree.change_scene_to_file(GAME_SCENE)


## Geeft false als het bestand niet bruikbaar is.
static func load_game(tree: SceneTree, slot: String) -> bool:
	var header: Dictionary = SaveGames.read_header(slot)
	var state: Dictionary = SaveGames.read_state(slot)
	if state.is_empty():
		return false
	_saved_game = state
	start(tree, find_scenario(header["scenario"]), int(header["difficulty"]) as Difficulty.Level)
	return true


## Eénmalig, zodat "Opnieuw beginnen" weer een nieuw spel geeft.
static func take_saved_game() -> Dictionary:
	var state: Dictionary = _saved_game
	_saved_game = {}
	return state


static func open_menu(tree: SceneTree) -> void:
	tree.paused = false
	tree.change_scene_to_file(MENU_SCENE)
