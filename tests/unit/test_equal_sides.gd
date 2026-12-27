extends "res://tests/test_case.gd"
## Beide partijen hebben dezelfde mogelijkheden, en de computer gebruikt ze.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const HALFTRACK: UnitType = preload("res://data/units/sdkfz_251.tres")
const MEDIC: UnitType = preload("res://data/units/german_medic.tres")
const AID_POST: BuildingType = preload("res://data/buildings/german_first_aid_post.tres")
const COMMAND_POST: BuildingType = preload("res://data/buildings/german_command_post.tres")
const FACTION: Faction = preload("res://data/factions/usa.tres")
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
## Amerikaans en de Duitse tegenhanger.
const UNITS: Dictionary[String, String] = {
	"rifle_infantry": "german_infantry",
	"bazooka_infantry": "german_rocket",
	"mortar_infantry": "german_mortar",
	"sniper": "german_sniper",
	"medic": "german_medic",
	"engineer": "german_engineer",
	"m8_greyhound": "sdkfz_222",
	"m3_halftrack": "sdkfz_251",
	"m5_stuart": "panzer_ii_luchs",
	"m4_sherman": "panzer_iv",
	"m12_gmc": "hummel",
	"supply_truck": "german_truck",
}
const BUILDINGS: Dictionary[String, String] = {
	"power_plant": "german_power_plant",
	"supply_depot": "german_supply_depot",
	"barracks": "german_barracks",
	"war_factory": "german_war_factory",
	"first_aid_post": "german_first_aid_post",
	"ammunition_depot": "german_ammunition_depot",
	"command_post": "german_command_post",
	"engineering_centre": "german_engineering_centre",
	"mg_post": "german_mg_post",
	"gun_turret": "german_gun",
	"anti_air_gun": "german_flak",
}
## Alleen in missie 8, waar de speler zelf vliegt en aanvallen ziet aankomen.
const ONLY_AMERICAN: Array[String] = ["radar_post", "p47"]
## In een vrij gevecht vliegt er niets, dus daar bouwt niemand luchtafweer.
const ONLY_IN_MISSIONS: Array[String] = ["german_flak"]


func test_every_american_product_has_a_german_counterpart() -> void:
	for unit: UnitType in FACTION.units:
		check(UNITS.has(_get_name(unit)), "tegenhanger voor %s" % unit.display_name)
	for building: BuildingType in FACTION.buildings:
		if ONLY_AMERICAN.has(_get_name(building)):
			continue
		check(BUILDINGS.has(_get_name(building)), "tegenhanger voor %s" % building.display_name)
	for file_name: String in UNITS:
		_check_equal_value("units", file_name, UNITS[file_name])
	for file_name: String in BUILDINGS:
		_check_equal_value("buildings", file_name, BUILDINGS[file_name])


func test_free_battles_offer_everything_to_the_enemy() -> void:
	for scenario: CountryScenario in [SkirmishScenario.new(), FirstStrikeScenario.new()]:
		var profile: AiProfile = scenario.create_enemy_profile()
		check_equal(profile.start_credits, scenario.get_start_credits(), "zelfde startgeld")
		var types: Array[ProductType] = [
			profile.infantry, profile.rocket, profile.mortar, profile.sniper, profile.medic,
			profile.scout, profile.transport, profile.light_tank, profile.tank, profile.truck,
			profile.howitzer, profile.engineer,
		]
		types.append_array(profile.build_order)
		for file_name: String in UNITS.values() + BUILDINGS.values():
			if not ONLY_IN_MISSIONS.has(file_name):
				check(types.map(_get_name).has(file_name), "%s ontbreekt" % file_name)


func test_the_computer_trains_its_new_units() -> void:
	var simulation: Simulation = ScenarioLoader.create_simulation(
		BaseScenario.new(), load(CATALOG_PATH)
	)
	var profile: AiProfile = load("res://data/ai/medium.tres")
	var ai: AiPlayer = AiPlayer.new(simulation, ENEMY, profile)
	var seen: Dictionary[UnitType, bool] = {}
	simulation.unit_added.connect(func(unit: Unit) -> void: seen[unit.type] = true)
	for i: int in range(20 * 480):
		simulation.teams[ENEMY].credits = maxi(simulation.teams[ENEMY].credits, 1500)
		simulation.tick()
		ai.tick()
	for type: UnitType in [
		profile.rocket, profile.sniper, profile.medic, profile.light_tank, profile.transport
	]:
		check(seen.has(type), "%s getraind" % type.display_name)
	check(simulation.teams[ENEMY].owns(COMMAND_POST), "commandopost gebouwd")


func test_the_computer_rides_to_the_front() -> void:
	var simulation: Simulation = _create()
	var planner: TransportPlanner = TransportPlanner.new(simulation)
	var group: Array[Unit] = [_add(simulation, HALFTRACK, Vector2(30, 10), ENEMY)]
	for i: int in range(4):
		group.append(_add(simulation, TestScenario.GERMAN, Vector2(31, 8 + i), ENEMY))
	planner.load_group(group)
	check(TransportPlanner.is_busy(group[0], simulation), "wacht op zijn soldaten")
	_advance(simulation, 100)
	check_equal(group[0].passengers.size(), 4, "iedereen zit")
	check(not TransportPlanner.is_busy(group[0], simulation), "klaar om te rijden")
	var goal: Unit = _add(simulation, TestScenario.RIFLEMAN, Vector2(4, 10))
	planner.think(group, 30.0, func(_from: Vector2) -> Entity: return goal)
	check(not group[0].is_unloading, "nog te ver")
	planner.think(group, 30.0, func(_from: Vector2) -> Entity: return group[1])
	check(group[0].is_unloading, "bij het doel stapt iedereen uit")
	_advance(simulation, 60)
	check(group[0].passengers.is_empty(), "wagen is leeg")


func test_the_computer_aims_its_howitzers_with_care() -> void:
	var simulation: Simulation = _create()
	check(simulation.add_building(Building.new(COMMAND_POST, Vector2i(24, 10), ENEMY)), "post past")
	var planner: ArtilleryPlanner = ArtilleryPlanner.new(simulation, ENEMY, 4)
	var nobody: Array[Unit] = []
	for i: int in range(3):
		_add(simulation, TestScenario.RIFLEMAN, Vector2(16, 9 + i))
	check_equal(planner.find_cell(nobody), Vector2i.MIN, "drie soldaten zijn te weinig")
	_add(simulation, TestScenario.RIFLEMAN, Vector2(16, 12))
	check(planner.find_cell(nobody) != Vector2i.MIN, "vier zijn genoeg")
	planner.think(nobody)
	check_equal(simulation.barrages.size(), 1, "houwitsers schieten")
	planner.think(nobody)
	check_equal(simulation.barrages.size(), 1, "daarna laden")
	_add(simulation, TestScenario.GERMAN, Vector2(18, 11), ENEMY)
	check_equal(planner.find_cell(nobody), Vector2i.MIN, "niet op eigen troepen")


func test_unseen_troops_are_left_alone() -> void:
	var simulation: Simulation = _create()
	check(simulation.add_building(Building.new(COMMAND_POST, Vector2i(34, 10), ENEMY)), "post past")
	var planner: ArtilleryPlanner = ArtilleryPlanner.new(simulation, ENEMY, 4)
	for i: int in range(6):
		_add(simulation, TestScenario.RIFLEMAN, Vector2(4, 6 + i))
	check_equal(planner.find_cell([]), Vector2i.MIN, "buiten zicht")


func test_reinforcements_arrive_in_their_halftrack() -> void:
	var simulation: Simulation = _create()
	var types: Array[UnitType] = [HALFTRACK, TestScenario.GERMAN, TestScenario.GERMAN, MEDIC]
	simulation.spawn_group(ENEMY, types, Vector2i(30, 10), Vector2i(10, 10))
	var units: Array[Unit] = simulation.get_team_units(ENEMY)
	check_equal(units.size(), 2, "alleen de wagen en de hospik staan op de kaart")
	check_equal(units[0].passengers.size(), 2, "de rest rijdt mee")


func _check_equal_value(folder: String, ours: String, theirs: String) -> void:
	var first: ProductType = load("res://data/%s/%s.tres" % [folder, ours])
	var second: ProductType = load("res://data/%s/%s.tres" % [folder, theirs])
	check_equal(second.cost, first.cost, "%s: prijs" % theirs)
	check_equal(second.build_time, first.build_time, "%s: bouwtijd" % theirs)
	check_equal(second.get("max_health"), first.get("max_health"), "%s: conditie" % theirs)
	check_equal(
		second.prerequisites.is_empty(), first.prerequisites.is_empty(), "%s: voorwaarden" % theirs
	)


static func _get_name(type: ProductType) -> String:
	return type.resource_path.get_file().get_basename()


func _create() -> Simulation:
	return Simulation.new(MapData.new(Vector2i(40, 30), load(CATALOG_PATH)))


func _add(
	simulation: Simulation, type: UnitType, at: Vector2, team: Entity.Team = PLAYER
) -> Unit:
	var unit: Unit = Unit.new(type, at, Vector2.RIGHT, team)
	check(simulation.add_unit(unit), "%s past" % type.display_name)
	return unit


func _advance(simulation: Simulation, ticks: int) -> void:
	for i: int in range(ticks):
		simulation.tick()
