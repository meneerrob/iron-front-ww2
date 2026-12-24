extends SceneTree
## Laat twee computerspelers tegen elkaar spelen en toont het verloop. Handig om
## tempo en balans te beoordelen zonder zelf te spelen.

const PROFILE: AiProfile = preload("res://data/ai/medium.tres")
const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const MINUTES: int = 36
const TICKS_PER_MINUTE: int = 1200
## Dan verovert de speler een licht bewaakte voorraad.
const CAPTURE_MINUTE: int = 4

var _capture_cells: Dictionary[GDScript, Vector2i] = {
	SkirmishScenario: Vector2i(48, 22),
	FirstStrikeScenario: Vector2i(31, 53),
}
var _script: GDScript = SkirmishScenario


func _initialize() -> void:
	print("== Vrij gevecht")
	_play_all()
	print("== Operation First Strike")
	_script = FirstStrikeScenario
	_play_all()
	quit()


func _play_all() -> void:
	print("Speler die even sterk speelt")
	_play(_create_player_profile())
	for level: Difficulty.Level in Difficulty.NAMES:
		print("Speler die goed doorbouwt en laat aanvalt, vijand %s" % Difficulty.NAMES[level])
		_play(_create_strong_profile(), level)
		print("Speler die niets doet, vijand %s" % Difficulty.NAMES[level])
		_play(null, level)


func _create_strong_profile() -> AiProfile:
	var strong: AiProfile = _create_player_profile()
	strong.army_per_minute = 4.5
	strong.max_army = 45
	strong.truck_count = 4
	strong.first_attack_seconds = 420.0
	strong.first_attack_size = 22
	strong.attack_growth = 5
	strong.max_attack_size = 40
	return strong


## Zonder profiel doet de speler niets.
func _play(
	profile: AiProfile, level: Difficulty.Level = Difficulty.Level.NORMAL
) -> void:
	var scenario: Scenario = _script.new()
	scenario.difficulty = level
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var enemy: AiProfile = scenario.create_enemy_profile()
	var ai: AiPlayer = AiPlayer.new(simulation, Entity.Team.ENEMY, enemy)
	var player: AiPlayer = null
	if profile != null:
		player = AiPlayer.new(simulation, Entity.Team.PLAYER, profile)
	var state: Dictionary[String, String] = {"result": ""}
	ai.army.attack_launched.connect(
		func(size: int) -> void: print("    aanval van de computer met %d units" % size)
	)
	simulation.team_defeated.connect(
		func(team: Entity.Team) -> void:
			state["result"] = "speler verslagen" if team == Entity.Team.PLAYER else "computer verslagen"
	)
	var started: int = Time.get_ticks_msec()
	for minute: int in range(1, MINUTES + 1):
		var slowest: int = 0
		if player != null and minute == CAPTURE_MINUTE:
			var group: Array[Unit] = simulation.get_team_units(Entity.Team.PLAYER)
			simulation.execute(AttackMoveCommand.new(group, _capture_cells[_script]))
		for i: int in range(TICKS_PER_MINUTE):
			var before: int = Time.get_ticks_usec()
			simulation.tick()
			ai.tick()
			if player != null:
				player.tick()
			slowest = maxi(slowest, Time.get_ticks_usec() - before)
			if not state["result"].is_empty():
				break
		print("  %2d min  speler: %s   computer: %s   traagste tik %.1f ms" % [
			minute, _describe(simulation, Entity.Team.PLAYER),
			_describe(simulation, Entity.Team.ENEMY), slowest / 1000.0,
		])
		if not state["result"].is_empty():
			print("  UITSLAG na %d min: %s" % [minute, state["result"]])
			break
	print("  duur %.1f s" % ((Time.get_ticks_msec() - started) / 1000.0))


func _describe(simulation: Simulation, team: Entity.Team) -> String:
	var units: Array[Unit] = simulation.get_team_units(team)
	var tanks: int = units.filter(
		func(unit: Unit) -> bool: return unit.type.armor == WeaponType.Armor.HEAVY
	).size()
	return "$%5d %2d gebouwen %2d units (%d tanks)" % [
		simulation.teams[team].credits, simulation.teams[team].buildings.size(), units.size(), tanks
	]


## Dezelfde speelstijl met Amerikaanse gebouwen en units.
func _create_player_profile() -> AiProfile:
	var profile: AiProfile = PROFILE.duplicate()
	var order: Array[BuildingType] = []
	for file_name: String in [
		"power_plant", "supply_depot", "barracks", "war_factory", "gun_turret", "mg_post",
		"power_plant", "gun_turret",
	]:
		order.append(load("res://data/buildings/%s.tres" % file_name))
	profile.build_order = order
	profile.power_plant = order[0]
	profile.truck = load("res://data/units/supply_truck.tres")
	profile.infantry = TestScenario.RIFLEMAN
	profile.mortar = load("res://data/units/mortar_infantry.tres")
	profile.scout = load("res://data/units/m8_greyhound.tres")
	profile.tank = TestScenario.SHERMAN
	return profile
