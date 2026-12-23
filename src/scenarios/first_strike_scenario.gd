class_name FirstStrikeScenario
extends Scenario
## Eerste missie: bouw een basis op, verover de zuidelijke brug en vernietig de
## Duitse basis.

const CATALOG: TerrainCatalog = preload("res://data/terrain/terrain_catalog.tres")
const YARD: BuildingType = preload("res://data/buildings/construction_yard.tres")
const GERMAN_YARD: BuildingType = preload("res://data/buildings/german_construction_yard.tres")
const GERMAN_GUN: BuildingType = preload("res://data/buildings/german_gun.tres")
const ENEMY_PROFILE: AiProfile = preload("res://data/ai/first_strike.tres")

const START_CREDITS: int = 3500
const YARD_CELL: Vector2i = Vector2i(13, 54)
const ENEMY_YARD_CELL: Vector2i = Vector2i(57, 11)
const VILLAGE: Vector2i = Vector2i(22, 32)
## Geschut dat de zuidelijke brug bewaakt; het tweede doel van de missie.
const BRIDGE_GUNS: Array[Vector2i] = [Vector2i(42, 44), Vector2i(42, 49)]
const OTHER_GUNS: Array[Vector2i] = [Vector2i(46, 16), Vector2i(46, 21)]
const PANZERS: Array[Vector2i] = [Vector2i(45, 47), Vector2i(48, 19), Vector2i(61, 16)]
const SOLDIERS: Array[Vector2i] = [
	Vector2i(43, 43), Vector2i(43, 50), Vector2i(44, 46), # Zuidelijke brug
	Vector2i(47, 17), Vector2i(47, 21), # Noordelijke brug
	Vector2i(20, 32), Vector2i(24, 31), Vector2i(23, 36), # Dorp
	Vector2i(9, 24), Vector2i(12, 21), # Voorraad in het noordwesten
	Vector2i(57, 55), Vector2i(62, 57), # Voorraad in het zuidoosten
	Vector2i(58, 17), Vector2i(63, 15), # Basis
]
const FORESTS: Array[Vector3i] = [
	Vector3i(4, 44, 5), Vector3i(24, 12, 6), Vector3i(29, 53, 4), Vector3i(48, 6, 5),
	Vector3i(67, 26, 5), Vector3i(50, 25, 4), Vector3i(65, 45, 6), Vector3i(42, 63, 5),
	Vector3i(6, 14, 4), Vector3i(29, 40, 4), Vector3i(52, 39, 5), Vector3i(63, 66, 5),
	Vector3i(20, 67, 4), Vector3i(68, 6, 4), Vector3i(10, 3, 5), Vector3i(28, 27, 3),
]


func get_title() -> String:
	return "OPERATION FIRST STRIKE"


func get_briefing() -> String:
	return (
		"West-Europa, najaar 1944. De Duitsers hebben zich achter de rivier ingegraven en houden "
		+ "beide bruggen bezet. Jij leidt de eerste aanval.\n\n"
		+ "Zet in het zuidwesten een basis op. Reken na ongeveer vijf minuten op een tegenaanval. "
		+ "Verkenners melden extra voorraden bij het dorp en in het noordwesten; ze worden licht "
		+ "bewaakt."
	)


func create_objectives() -> Array[Objective]:
	return [
		Objective.new("Bouw een Supply Depot en Barracks", _has_base),
		Objective.new("Schakel het geschut bij de zuidelijke brug uit", _is_bridge_taken),
		Objective.new("Vernietig de vijandelijke basis", _is_enemy_defeated),
	]


func create_map(catalog: TerrainCatalog) -> MapData:
	return FirstStrikeMap.build(catalog)


func create_scenery() -> Array[Obstacle]:
	return FirstStrikeMap.create_scenery()


func create_obstacles() -> Array[Obstacle]:
	var obstacles: Array[Obstacle] = []
	for cell: Vector2i in [
		Vector2i(17, 28), Vector2i(17, 33), Vector2i(22, 28), Vector2i(26, 32), Vector2i(10, 27),
		Vector2i(60, 50), Vector2i(48, 11),
	]:
		obstacles.append(Obstacle.new(TestScenario.HOUSE, cell))
	for cell: Vector2i in [Vector2i(17, 37), Vector2i(23, 38), Vector2i(41, 52), Vector2i(62, 53)]:
		obstacles.append(Obstacle.new(TestScenario.HEDGE_X, cell))
	for cell: Vector2i in [Vector2i(29, 27), Vector2i(11, 32), Vector2i(29, 49), Vector2i(58, 49)]:
		obstacles.append(Obstacle.new(TestScenario.HEDGE_Y, cell))
	return _add_forests(obstacles)


func create_buildings() -> Array[Building]:
	var buildings: Array[Building] = [
		Building.new(YARD, YARD_CELL),
		Building.new(GERMAN_YARD, ENEMY_YARD_CELL, Entity.Team.ENEMY),
	]
	for cell: Vector2i in BRIDGE_GUNS + OTHER_GUNS:
		buildings.append(Building.new(GERMAN_GUN, cell, Entity.Team.ENEMY))
	return buildings


func create_supply_points() -> Array[SupplyPoint]:
	return [
		SupplyPoint.new(Vector2i(6, 60), 15000),
		SupplyPoint.new(Vector2i(22, 34), 10000),
		SupplyPoint.new(Vector2i(8, 21), 12000),
		SupplyPoint.new(Vector2i(63, 8), 15000),
		SupplyPoint.new(Vector2i(59, 57), 14000),
	]


func create_units() -> Array[Unit]:
	var units: Array[Unit] = []
	for x: int in range(18, 24):
		units.append(Unit.new(TestScenario.RIFLEMAN, Vector2(x, 54), Vector2.RIGHT))
	for x: int in range(19, 21):
		units.append(Unit.new(TestScenario.BAZOOKA, Vector2(x, 53), Vector2.RIGHT))
	for cell: Vector2i in PANZERS:
		units.append(Unit.new(TestScenario.PANZER, cell, Vector2.LEFT, Entity.Team.ENEMY))
	for cell: Vector2i in SOLDIERS:
		units.append(Unit.new(TestScenario.GERMAN, cell, Vector2.LEFT, Entity.Team.ENEMY))
	return units


func get_start_credits() -> int:
	return START_CREDITS


func get_enemy_profile() -> AiProfile:
	return ENEMY_PROFILE


func get_start_cell() -> Vector2:
	return Vector2(17.0, 55.0)


## Bossen vullen alleen cellen die verder vrij blijven.
func _add_forests(obstacles: Array[Obstacle]) -> Array[Obstacle]:
	var taken: Dictionary[Vector2i, bool] = {}
	for obstacle: Obstacle in obstacles:
		for cell: Vector2i in MapData.cells_in(obstacle.get_area().grow(1)):
			taken[cell] = true
	for point: SupplyPoint in create_supply_points():
		for cell: Vector2i in MapData.cells_in(point.get_area().grow(3)):
			taken[cell] = true
	for building: Building in create_buildings():
		for cell: Vector2i in MapData.cells_in(building.get_area().grow(2)):
			taken[cell] = true
	for unit: Unit in create_units():
		taken[unit.get_cell()] = true
	var map: MapData = create_map(CATALOG)
	for forest: Vector3i in FORESTS:
		var center: Vector2i = Vector2i(forest.x, forest.y)
		for tree: Obstacle in MapPainter.create_forest(
			map, center, forest.z, 0.42, TestScenario.TREES
		):
			if not taken.has(tree.cell):
				taken[tree.cell] = true
				obstacles.append(tree)
	return obstacles


static func _has_base(simulation: Simulation) -> bool:
	var state: TeamState = simulation.teams[Entity.Team.PLAYER]
	var has_depot: bool = state.buildings.any(
		func(building: Building) -> bool: return building.type.accepts_supplies
	)
	return has_depot and state.get_producer(ProductType.Category.INFANTRY) != null


static func _is_bridge_taken(simulation: Simulation) -> bool:
	return not simulation.teams[Entity.Team.ENEMY].buildings.any(
		func(building: Building) -> bool: return BRIDGE_GUNS.has(building.cell)
	)


static func _is_enemy_defeated(simulation: Simulation) -> bool:
	return not simulation.teams[Entity.Team.ENEMY].has_base()
