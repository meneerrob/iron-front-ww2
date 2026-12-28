extends "res://tests/test_case.gd"
## Repareren, verkopen, verzamelpunten en oprukken.

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY
const YARD: BuildingType = preload("res://data/buildings/construction_yard.tres")
const POWER: BuildingType = preload("res://data/buildings/power_plant.tres")
const BARRACKS: BuildingType = preload("res://data/buildings/barracks.tres")


func test_repair_costs_money_and_stops_when_done() -> void:
	var simulation: Simulation = _create(1000)
	var barracks: Building = _add(simulation, BARRACKS, Vector2i(14, 14))
	simulation.execute(RepairCommand.new(barracks))
	check(not barracks.is_repairing, "heel gebouw hoeft niet")
	barracks.combat.health = barracks.type.max_health * 0.5
	var expected: int = RepairSystem.get_repair_cost(barracks)
	simulation.execute(RepairCommand.new(barracks))
	_run(simulation, 20 * 20)
	check_equal(barracks.combat.health, barracks.type.max_health, "weer heel")
	check(not barracks.is_repairing, "klaar")
	var paid: int = 1000 - simulation.teams[PLAYER].credits
	check(absi(paid - expected) <= 5, "betaald %d, verwacht %d" % [paid, expected])


func test_repair_waits_without_money() -> void:
	var simulation: Simulation = _create(0)
	var barracks: Building = _add(simulation, BARRACKS, Vector2i(14, 14))
	barracks.combat.health = 10.0
	simulation.execute(RepairCommand.new(barracks))
	_run(simulation, 100)
	check(barracks.combat.health < 12.0, "niets zonder geld: %.1f" % barracks.combat.health)
	check(barracks.is_repairing, "wacht op geld")
	simulation.execute(RepairCommand.new(barracks))
	check(not barracks.is_repairing, "tweede keer stopt")


func test_selling_returns_half_and_frees_the_ground() -> void:
	var simulation: Simulation = _create(0)
	var power: Building = _add(simulation, POWER, Vector2i(14, 10))
	var sold: Array[Building] = []
	simulation.building_sold.connect(func(building: Building) -> void: sold.append(building))
	simulation.execute(SellCommand.new(power))
	simulation.execute(SellCommand.new(power))
	check_equal(simulation.teams[PLAYER].credits, floori(POWER.cost * 0.5), "één keer de helft")
	check_equal(sold.size(), 1, "één keer gemeld")
	check(simulation.map.is_walkable(Vector2i(15, 11)), "grond is vrij")
	check(not simulation.teams[PLAYER].buildings.has(power), "uit de lijst")


func test_construction_yard_cannot_be_sold() -> void:
	var simulation: Simulation = _create(0)
	for type: BuildingType in [BaseScenario.CONSTRUCTION_YARD, BaseScenario.GERMAN_YARD]:
		check(not type.can_be_sold, "niet te koop: %s" % type.resource_path)
	var yard: Building = _add(simulation, BaseScenario.CONSTRUCTION_YARD, Vector2i(24, 24))
	simulation.execute(SellCommand.new(yard))
	check_equal(simulation.teams[PLAYER].credits, 0, "levert niets op")
	check(simulation.teams[PLAYER].buildings.has(yard), "staat er nog")


func test_new_units_go_to_the_rally_point() -> void:
	var simulation: Simulation = _create(1000)
	_add(simulation, POWER, Vector2i(14, 10))
	_add(simulation, BARRACKS, Vector2i(14, 14))
	simulation.execute(
		RallyCommand.new(PLAYER, ProductType.Category.INFANTRY, Vector2i(30, 30))
	)
	simulation.execute(ProductionCommand.new(PLAYER, TestScenario.RIFLEMAN))
	_run(simulation, 700)
	check_equal(simulation.units.size(), 1, "soldaat is klaar")
	check(simulation.units[0].position.distance_to(Vector2(30, 30)) < 2.0, "staat op zijn plek")


func test_advance_order_needs_armed_units() -> void:
	var simulation: Simulation = _create(0)
	var selection: Selection = Selection.new()
	var input: CommandInput = CommandInput.new()
	input.setup(selection, simulation)
	input.start_advance()
	check(not input.is_advancing, "niets geselecteerd")
	var unit: Unit = Unit.new(TestScenario.RIFLEMAN, Vector2(20, 20), Vector2.RIGHT)
	simulation.add_unit(unit)
	selection.replace([unit])
	input.start_advance()
	check(input.is_advancing, "wacht op een plek")
	var commands: Array[Command] = []
	input.command_issued.connect(func(command: Command) -> void: commands.append(command))
	input.advance_to(Vector2i(30, 20), false)
	check(commands.size() == 1 and commands[0] is AttackMoveCommand, "rukt op")
	check(not input.is_advancing, "daarna klaar")
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_Q
	key.pressed = true
	input._handle_key(key)
	check(input.is_advancing, "Q zet het oprukken aan")
	input._handle_key(key)
	check(not input.is_advancing, "nog eens Q zet het uit")
	input.start_advance()
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	check(not input._handle_advance(click), "een linkermuisklik gaat door naar de selectie")
	check(not input.is_advancing and commands.size() == 1, "en geeft geen bevel")
	input.free()


func test_the_minimap_advances_with_the_same_button() -> void:
	var minimap: Minimap = Minimap.new()
	minimap._simulation = _create(0)
	var orders: Array[String] = []
	minimap.order_requested.connect(
		func(_cell: Vector2i, _is_queued: bool) -> void: orders.append("gaan")
	)
	minimap.advance_requested.connect(
		func(_cell: Vector2i, _is_queued: bool) -> void: orders.append("oprukken")
	)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = minimap.to_minimap(Vector2(10, 10))
	minimap._gui_input(click)
	minimap.is_advancing = true
	minimap._gui_input(click)
	check_equal(orders, ["gaan", "oprukken"] as Array[String], "rechts geeft steeds het bevel")
	minimap.free()


func test_computer_repairs_its_base() -> void:
	var simulation: Simulation = _create(0)
	var yard: BuildingType = load("res://data/buildings/german_construction_yard.tres")
	var building: Building = Building.new(yard, Vector2i(30, 30), ENEMY)
	check(simulation.add_building(building), "yard past")
	building.combat.health = building.type.max_health * 0.4
	simulation.teams[ENEMY].credits = 5000
	var profile: AiProfile = load("res://data/ai/medium.tres")
	BasePlanner.new(simulation, ENEMY, profile).think(Vector2(10, 10))
	check(building.is_repairing, "computer repareert")


func _create(credits: int) -> Simulation:
	var simulation: Simulation = Simulation.new(MapData.new(Vector2i(40, 40), load(CATALOG_PATH)))
	simulation.teams[PLAYER].credits = credits
	_add(simulation, YARD, Vector2i(10, 10))
	return simulation


func _add(simulation: Simulation, type: BuildingType, cell: Vector2i) -> Building:
	var building: Building = Building.new(type, cell)
	check(simulation.add_building(building), "%s past" % type.display_name)
	return building


func _run(simulation: Simulation, ticks: int) -> void:
	for i: int in range(ticks):
		simulation.tick()
