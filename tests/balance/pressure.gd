extends SceneTree
## Meet hoe de computer in vrij gevecht aanvalt: uit welke hoek, hoe groot, en wat hij met zijn
## geld doet. De speler doet niets, behalve voorraden halen. Wie bij zijn basis komt, wordt
## genoteerd en verdwijnt, en zijn gebouwen gaan niet kapot: elke aanval telt even zwaar.
## Gebruik: --script res://tests/balance/pressure.gd -- skirmish 1

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const MINUTES: int = 30
const SEED: int = 1944
const TICKS_PER_MINUTE: int = 1200
## Zo dicht bij een gebouw van de speler is een aanvaller aangekomen.
const ARRIVAL: float = 9.0
const DEPOT: BuildingType = preload("res://data/buildings/supply_depot.tres")
const TRUCK: UnitType = preload("res://data/units/supply_truck.tres")
const TRUCK_COUNT: int = 3
const SIDES: Array[String] = ["O", "ZO", "Z", "ZW", "W", "NW", "N", "NO"]

var _maps: Dictionary[String, GDScript] = {
	"skirmish": SkirmishScenario, "skirmish_river": SkirmishRiverScenario,
	"skirmish_coast": SkirmishCoastScenario, "skirmish_hills": SkirmishHillsScenario, "first_strike": FirstStrikeScenario,
}


func _initialize() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	for key: String in _maps:
		if not arguments.is_empty() and arguments[0] != key:
			continue
		for level: Difficulty.Level in Difficulty.NAMES:
			if arguments.size() < 2 or arguments[1] == str(int(level)):
				_measure(key, level)
	quit()


func _measure(key: String, level: Difficulty.Level) -> void:
	print("== %s, %s" % [key, Difficulty.NAMES[level]])
	var scenario: Scenario = _maps[key].new()
	scenario.difficulty = level
	var simulation: Simulation = ScenarioLoader.create_simulation(scenario, load(CATALOG_PATH))
	var ai: AiPlayer = AiPlayer.new(
		simulation, Entity.Team.ENEMY, scenario.create_enemy_profile(), scenario
	)
	_give_income(simulation, scenario)
	var center: Vector2 = scenario.get_start_cell()
	var arrivals: Dictionary[String, int] = {}
	var trucks_lost: Array[int] = [0]
	ai.army.attack_launched.connect(
		func(size: int) -> void:
			print("  %5.1f min  aanval met %2d, kas $%d" % [
				simulation.get_seconds() / 60.0, size,
				simulation.teams[Entity.Team.ENEMY].credits,
			])
	)
	ai.army.dice = SEED
	ai.army.raids.raid_launched.connect(
		func(size: int) -> void:
			print("  %5.1f min  overval met %d op een vrachtwagen" % [simulation.get_seconds() / 60.0, size])
	)
	for minute: int in range(1, MINUTES + 1):
		for i: int in range(TICKS_PER_MINUTE):
			var before: int = _count_trucks(simulation)
			simulation.tick()
			ai.tick()
			for building: Building in simulation.teams[Entity.Team.PLAYER].buildings:
				building.combat.health = building.type.max_health
			trucks_lost[0] += maxi(0, before - _count_trucks(simulation))
			if i % 5 == 0:
				_remove_arrivals(simulation, ai.army, center, arrivals)
		if _count_trucks(simulation) < TRUCK_COUNT:
			simulation.add_unit(Unit.new(TRUCK, center + Vector2(4, 4), Vector2.RIGHT))
		if not arrivals.is_empty():
			print("  %2d min  aangekomen: %s" % [minute, arrivals])
			arrivals.clear()
		if minute % 3 == 0:
			var army: Array[Unit] = simulation.get_team_units(Entity.Team.ENEMY)
			print("  %2d min  kas $%d, %d units, %d trucks; speler verloor %d trucks" % [
				minute, simulation.teams[Entity.Team.ENEMY].credits, army.size(),
				army.filter(func(unit: Unit) -> bool: return unit.harvest != null).size(),
				trucks_lost[0],
			])


## Een depot bij de dichtstbijzijnde voorraad, met een paar vrachtwagens.
func _give_income(simulation: Simulation, scenario: Scenario) -> void:
	var home: Vector2 = scenario.get_start_cell()
	var nearest: SupplyPoint = simulation.supply_points[0]
	for point: SupplyPoint in simulation.supply_points:
		if home.distance_to(point.cell) < home.distance_to(nearest.cell):
			nearest = point
	for cell: Vector2i in MapData.cells_in(nearest.get_area().grow(7)):
		var is_apart: bool = not Rect2i(cell, DEPOT.get_size()).intersects(
			nearest.get_area().grow(2)
		)
		if is_apart and simulation.map.is_area_walkable(Rect2i(cell, DEPOT.get_size())):
			simulation.add_building(Building.new(DEPOT, cell))
			break
	for i: int in range(TRUCK_COUNT):
		simulation.add_unit(Unit.new(TRUCK, home + Vector2(3 + i, 4), Vector2.RIGHT))


func _count_trucks(simulation: Simulation) -> int:
	return simulation.get_team_units(Entity.Team.PLAYER).filter(
		func(unit: Unit) -> bool: return unit.harvest != null
	).size()


func _remove_arrivals(
	simulation: Simulation, army: ArmyCommander, center: Vector2, arrivals: Dictionary[String, int]
) -> void:
	for unit: Unit in simulation.get_team_units(Entity.Team.ENEMY):
		if unit.harvest != null or unit.combat.is_aboard or not army.attackers.has(unit):
			continue
		var is_near: bool = simulation.teams[Entity.Team.PLAYER].buildings.any(
			func(building: Building) -> bool:
				return building.distance_from(unit.position) < ARRIVAL
		)
		if not is_near:
			continue
		var turn: float = (unit.position - center).angle() / TAU * SIDES.size()
		var side: String = SIDES[posmod(roundi(turn), SIDES.size())]
		arrivals[side] = arrivals.get(side, 0) + 1 + unit.passengers.size()
		for passenger: Unit in unit.passengers:
			passenger.combat.health = 0.0
		unit.passengers.clear()
		unit.combat.health = 0.0
