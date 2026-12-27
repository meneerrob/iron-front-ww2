extends "res://tests/test_case.gd"

const CATALOG_PATH: String = "res://data/terrain/terrain_catalog.tres"
const PLAYER: Entity.Team = Entity.Team.PLAYER
const ENEMY: Entity.Team = Entity.Team.ENEMY

const YARD: BuildingType = preload("res://data/buildings/construction_yard.tres")
const POWER: BuildingType = preload("res://data/buildings/power_plant.tres")
const DEPOT: BuildingType = preload("res://data/buildings/supply_depot.tres")
const BARRACKS: BuildingType = preload("res://data/buildings/barracks.tres")
const FACTORY: BuildingType = preload("res://data/buildings/war_factory.tres")
const AMMUNITION: BuildingType = preload("res://data/buildings/ammunition_depot.tres")
const TURRET: BuildingType = preload("res://data/buildings/gun_turret.tres")
const TRUCK: UnitType = preload("res://data/units/supply_truck.tres")
const FACTION: Faction = preload("res://data/factions/usa.tres")


func test_faction_data_is_complete() -> void:
	var products: Array[ProductType] = []
	products.append_array(FACTION.buildings)
	products.append_array(FACTION.units)
	check_equal(products.size(), 21, "aantal producten")
	for product: ProductType in products:
		check(product.category != ProductType.Category.NONE, "%s: categorie" % product.display_name)
		check(product.icon != null, "%s: icoon" % product.display_name)
		check(product.cost > 0 and product.build_time > 0.0, "%s: kosten" % product.display_name)


func test_tech_tree_can_be_completed_with_the_start_budget() -> void:
	var simulation: Simulation = _create(BaseScenario.START_CREDITS)
	var state: TeamState = simulation.teams[PLAYER]
	check(not simulation.production.is_unlocked(PLAYER, BARRACKS), "kazerne vraagt stroom")
	_build(simulation, POWER, Vector2i(14, 10))
	_build(simulation, DEPOT, Vector2i(10, 14))
	_build(simulation, BARRACKS, Vector2i(14, 14))
	_build(simulation, FACTORY, Vector2i(17, 10))
	check_equal(state.buildings.size(), 5, "alle gebouwen staan")
	check(not simulation.production.is_unlocked(PLAYER, TestScenario.SHERMAN), "eerst munitie")
	state.credits = 700
	_build(simulation, AMMUNITION, Vector2i(10, 17))
	check(simulation.production.is_unlocked(PLAYER, TestScenario.SHERMAN), "Sherman beschikbaar")


func test_production_costs_money_and_can_be_cancelled() -> void:
	var simulation: Simulation = _create(1000)
	var state: TeamState = simulation.teams[PLAYER]
	_order(simulation, POWER)
	check_equal(state.credits, 700, "betaald")
	_order(simulation, POWER)
	check_equal(state.credits, 700, "één gebouw tegelijk")
	simulation.execute(ProductionCommand.new(PLAYER, POWER, true))
	check_equal(state.credits, 1000, "geld terug")
	state.credits = 299
	_order(simulation, POWER)
	check_equal(state.credits, 299, "te weinig geld")


func test_units_are_trained_one_by_one() -> void:
	var simulation: Simulation = _create(1000)
	simulation.add_building(Building.new(POWER, Vector2i(14, 10)))
	simulation.add_building(Building.new(BARRACKS, Vector2i(14, 14)))
	for i: int in range(3):
		_order(simulation, TestScenario.RIFLEMAN)
	_run(simulation, 70)
	check_equal(simulation.units.size(), 1, "eerste na drie seconden")
	_run(simulation, 130)
	check_equal(simulation.units.size(), 3, "alle drie")


func test_low_power_halves_production() -> void:
	var simulation: Simulation = _create(1000)
	simulation.add_building(Building.new(BARRACKS, Vector2i(14, 14)))
	check(simulation.teams[PLAYER].has_low_power() == false, "genoeg stroom van de yard")
	simulation.add_building(Building.new(FACTORY, Vector2i(17, 10)))
	check(simulation.teams[PLAYER].has_low_power(), "tekort")
	_order(simulation, TestScenario.RIFLEMAN)
	_run(simulation, 80)
	check_equal(simulation.units.size(), 0, "nog niet klaar")
	_run(simulation, 50)
	check_equal(simulation.units.size(), 1, "klaar na dubbele tijd")


func test_placement_rules() -> void:
	var simulation: Simulation = _create(0)
	simulation.map.set_terrain(Vector2i(15, 15), TerrainCatalog.Id.WATER)
	simulation.add_unit(Unit.new(TestScenario.RIFLEMAN, Vector2(8, 10), Vector2.RIGHT))
	check(simulation.can_place(PLAYER, POWER, Vector2i(14, 10)), "naast de basis")
	check(not simulation.can_place(PLAYER, POWER, Vector2i(12, 12)), "op een gebouw")
	check(not simulation.can_place(PLAYER, POWER, Vector2i(14, 14)), "op water")
	check(simulation.can_place(PLAYER, POWER, Vector2i(7, 10)), "op een eigen unit")
	simulation.add_unit(Unit.new(TestScenario.GERMAN, Vector2(8, 15), Vector2.RIGHT, ENEMY))
	check(not simulation.can_place(PLAYER, POWER, Vector2i(7, 14)), "op een vijand")
	check(not simulation.can_place(PLAYER, POWER, Vector2i(30, 30)), "te ver weg")
	check(simulation.can_place(PLAYER, TURRET, Vector2i(26, 10)), "geschut mag verder weg")
	check(not simulation.can_place(PLAYER, TURRET, Vector2i(30, 10)), "maar niet overal")
	simulation.add_building(Building.new(TURRET, Vector2i(26, 10)))
	check(not simulation.can_place(PLAYER, POWER, Vector2i(28, 10)), "geschut is geen basis")
	check(not simulation.can_place(PLAYER, TURRET, Vector2i(34, 10)), "ook niet voor geschut")
	check(not simulation.can_place(ENEMY, POWER, Vector2i(14, 10)), "geen eigen basis")


func test_truck_brings_supplies_to_the_depot() -> void:
	var simulation: Simulation = _create(0)
	var point: SupplyPoint = SupplyPoint.new(Vector2i(25, 10), 700)
	simulation.add_supply_point(point)
	simulation.add_building(Building.new(DEPOT, Vector2i(14, 10)))
	simulation.add_unit(Unit.new(TRUCK, Vector2(18, 12), Vector2.RIGHT))
	_run(simulation, 600)
	check(simulation.teams[PLAYER].credits >= 200, "eerste vracht")
	_run(simulation, 1800)
	var credits: int = simulation.teams[PLAYER].credits
	check(credits >= 700, "alles opgehaald: %d" % credits)
	check(point.amount < point.initial_amount, "er is uit geladen: %d" % point.amount)
	_run(simulation, 1800)
	check(simulation.teams[PLAYER].credits > credits, "de voorraad groeit weer aan")


func test_supplies_grow_back_but_not_beyond_the_start() -> void:
	var point: SupplyPoint = SupplyPoint.new(Vector2i(5, 5), 1000)
	point.take(980)
	check(point.is_empty(), "te weinig voor een rit")
	for i: int in range(20 * 60):
		point.grow(0.05)
	check(absi(point.amount - 740) <= 2, "na een minuut: %d" % point.amount)
	for i: int in range(20 * 300):
		point.grow(0.05)
	check_equal(point.amount, 1000, "niet meer dan in het begin")


func test_five_trucks_share_one_depot() -> void:
	var simulation: Simulation = _create(0)
	simulation.add_supply_point(SupplyPoint.new(Vector2i(28, 12), 100000))
	simulation.add_building(Building.new(DEPOT, Vector2i(14, 10)))
	for i: int in range(5):
		simulation.add_unit(Unit.new(TRUCK, Vector2(18 + i, 15), Vector2.RIGHT))
	_run(simulation, 1200)
	var after_minute: int = simulation.teams[PLAYER].credits
	_run(simulation, 1200)
	check(after_minute >= 1200, "eerste minuut: %d" % after_minute)
	check(simulation.teams[PLAYER].credits > after_minute * 1.6, "blijft lopen")


func test_orders_interrupt_and_resume_harvesting() -> void:
	var simulation: Simulation = _create(0)
	var point: SupplyPoint = SupplyPoint.new(Vector2i(25, 10), 5000)
	simulation.add_supply_point(point)
	simulation.add_building(Building.new(DEPOT, Vector2i(14, 10)))
	var truck: Unit = Unit.new(TRUCK, Vector2(18, 12), Vector2.RIGHT)
	simulation.add_unit(truck)
	_run(simulation, 20)
	simulation.execute(MoveCommand.new([truck], Vector2i(18, 30)))
	_run(simulation, 600)
	check_equal(truck.get_cell(), Vector2i(18, 30), "volgt het bevel en wacht")
	simulation.execute(HarvestCommand.new([truck], point))
	_run(simulation, 800)
	check(simulation.teams[PLAYER].credits > 0, "haalt weer op")


func test_paused_truck_resumes_through_the_chosen_depot() -> void:
	var simulation: Simulation = _create(0)
	simulation.add_supply_point(SupplyPoint.new(Vector2i(25, 10), 5000))
	simulation.add_building(Building.new(DEPOT, Vector2i(14, 10)))
	var chosen: Building = Building.new(DEPOT, Vector2i(14, 20))
	simulation.add_building(chosen)
	var truck: Unit = Unit.new(TRUCK, Vector2(18, 12), Vector2.RIGHT)
	simulation.add_unit(truck)
	simulation.execute(MoveCommand.new([truck], Vector2i(18, 14)))
	_run(simulation, 200)
	simulation.execute(HarvestCommand.new([truck], null, chosen))
	check_equal(truck.harvest.depot, chosen, "het aangewezen depot")
	_run(simulation, 1200)
	check(simulation.teams[PLAYER].credits > 0, "gaat daarna vanzelf ophalen")


func test_interrupted_loading_does_not_delay_the_next_order() -> void:
	var simulation: Simulation = _create(0)
	var point: SupplyPoint = SupplyPoint.new(Vector2i(25, 10), 5000)
	simulation.add_supply_point(point)
	simulation.add_building(Building.new(DEPOT, Vector2i(14, 10)))
	var truck: Unit = Unit.new(TRUCK, Vector2(24, 12), Vector2.RIGHT)
	simulation.add_unit(truck)
	for i: int in range(400):
		if truck.harvest.step == HarvestState.Step.LOADING:
			break
		simulation.tick()
	simulation.execute(MoveCommand.new([truck], Vector2i(24, 18)))
	simulation.execute(HarvestCommand.new([truck], point))
	check_equal(truck.harvest.time_left, 0.0, "vertrekt meteen")


func test_supplies_and_depot_can_be_pointed_at_above_the_ground() -> void:
	var simulation: Simulation = _create(0)
	var point: SupplyPoint = SupplyPoint.new(Vector2i(25, 10), 5000)
	simulation.add_supply_point(point)
	var depot: Building = Building.new(DEPOT, Vector2i(14, 10))
	simulation.add_building(depot)
	var map: MapData = simulation.map
	var roof: Vector2 = IsoMath.cell_to_screen(Vector2(14, 10)) + Vector2(0, -45)
	check_equal(SupplyPicker.pick(map, roof), depot, "dak van het depot")
	var crates: Vector2 = IsoMath.cell_to_screen(Vector2(25, 10)) + Vector2(0, -45)
	check_equal(SupplyPicker.pick(map, crates), point, "bovenste kisten")
	check_equal(SupplyPicker.pick(map, IsoMath.cell_to_screen(Vector2(11, 11))), null, "de yard niet")
	check_equal(SupplyPicker.pick(map, IsoMath.cell_to_screen(Vector2(20, 20))), null, "lege grond")


func test_truck_waits_when_the_depot_is_gone() -> void:
	var simulation: Simulation = _create(0)
	simulation.add_supply_point(SupplyPoint.new(Vector2i(25, 10), 5000))
	var depot: Building = Building.new(DEPOT, Vector2i(14, 10))
	simulation.add_building(depot)
	simulation.add_unit(Unit.new(TRUCK, Vector2(24, 12), Vector2.RIGHT))
	_run(simulation, 60)
	depot.combat.health = 0.0
	_run(simulation, 300)
	check_equal(simulation.teams[PLAYER].credits, 0, "niets afgeleverd")
	check(simulation.map.is_walkable(Vector2i(15, 11)), "plek van het depot is vrij")
	simulation.add_building(Building.new(DEPOT, Vector2i(14, 14)))
	_run(simulation, 400)
	check(simulation.teams[PLAYER].credits > 0, "gaat verder bij een nieuw depot")


func test_truck_avoids_a_guarded_supply_point() -> void:
	var simulation: Simulation = _create(0)
	var guarded: SupplyPoint = SupplyPoint.new(Vector2i(25, 10), 5000)
	simulation.add_supply_point(guarded)
	var safe: SupplyPoint = SupplyPoint.new(Vector2i(14, 30), 5000)
	simulation.add_supply_point(safe)
	simulation.add_building(Building.new(DEPOT, Vector2i(14, 10)))
	simulation.add_unit(Unit.new(TestScenario.GERMAN, Vector2(29, 10), Vector2.LEFT, ENEMY))
	simulation.add_unit(Unit.new(TRUCK, Vector2(18, 12), Vector2.RIGHT))
	_run(simulation, 900)
	check_equal(guarded.amount, 5000, "bewaakte voorraad overgeslagen")
	check(safe.amount < 5000, "veilige voorraad gebruikt")


func test_new_depot_comes_with_a_truck() -> void:
	var simulation: Simulation = _create(5000)
	_build(simulation, POWER, Vector2i(14, 10))
	_build(simulation, DEPOT, Vector2i(10, 14))
	check_equal(simulation.units.size(), 1, "één unit")
	check(simulation.units[0].harvest != null, "het is een vrachtwagen")


func test_units_attack_and_destroy_buildings() -> void:
	var simulation: Simulation = _create(0)
	var target: Building = Building.new(BARRACKS, Vector2i(30, 30), ENEMY)
	simulation.add_building(target)
	var units: Array[Unit] = []
	for i: int in range(4):
		units.append(Unit.new(TestScenario.SHERMAN, Vector2(20 + i, 20), Vector2.RIGHT))
		simulation.add_unit(units[i])
	var destroyed: Array[Building] = []
	simulation.building_destroyed.connect(
		func(building: Building) -> void: destroyed.append(building)
	)
	simulation.execute(AttackCommand.new(units, target))
	_run(simulation, 700)
	check_equal(destroyed, [target] as Array[Building], "vernietigd")
	check(simulation.teams[ENEMY].buildings.is_empty(), "uit de lijst")


func test_turret_defends_the_base() -> void:
	var simulation: Simulation = _create(0)
	simulation.add_building(Building.new(TURRET, Vector2i(16, 12)))
	var enemy: Unit = Unit.new(TestScenario.GERMAN, Vector2(22, 12), Vector2.LEFT, ENEMY)
	simulation.add_unit(enemy)
	_run(simulation, 300)
	check(enemy.combat.is_dead(), "vijand uitgeschakeld")


func test_units_find_a_way_around_a_new_building() -> void:
	var simulation: Simulation = _create(0)
	var unit: Unit = Unit.new(TestScenario.RIFLEMAN, Vector2(5, 20), Vector2.RIGHT)
	simulation.add_unit(unit)
	simulation.execute(MoveCommand.new([unit], Vector2i(25, 20)))
	_run(simulation, 60)
	check(simulation.add_building(Building.new(FACTORY, Vector2i(15, 19))), "midden op de route")
	_run(simulation, 500)
	check_equal(unit.get_cell(), Vector2i(25, 20), "toch aangekomen")


func test_scenario_fits_on_the_map() -> void:
	var scenario: BaseScenario = BaseScenario.new()
	var simulation: Simulation = Simulation.new(TestMapBuilder.build(load(CATALOG_PATH)))
	for obstacle: Obstacle in scenario.create_obstacles():
		check(simulation.map.add_obstacle(obstacle), "obstakel op %s" % obstacle.cell)
	for point: SupplyPoint in scenario.create_supply_points():
		check(simulation.add_supply_point(point), "voorraad op %s" % point.cell)
	for building: Building in scenario.create_buildings():
		check(simulation.add_building(building), "gebouw op %s" % building.cell)
	for unit: Unit in scenario.create_units():
		check(simulation.add_unit(unit), "unit op %s" % unit.get_cell())


## Open veld met een Construction Yard op (10, 10).
func _create(credits: int) -> Simulation:
	var simulation: Simulation = Simulation.new(MapData.new(Vector2i(40, 40), load(CATALOG_PATH)))
	simulation.teams[PLAYER].credits = credits
	check(simulation.add_building(Building.new(YARD, Vector2i(10, 10))), "yard")
	return simulation


func _order(simulation: Simulation, type: ProductType) -> void:
	simulation.execute(ProductionCommand.new(PLAYER, type))


func _build(simulation: Simulation, type: BuildingType, cell: Vector2i) -> void:
	_order(simulation, type)
	for i: int in range(1000):
		if simulation.production.get_ready_building(PLAYER) == type:
			break
		simulation.tick()
	var before: int = simulation.teams[PLAYER].buildings.size()
	simulation.execute(PlaceBuildingCommand.new(PLAYER, cell))
	var after: int = simulation.teams[PLAYER].buildings.size()
	check_equal(after, before + 1, "%s geplaatst" % type.display_name)


func _run(simulation: Simulation, ticks: int) -> void:
	for i: int in range(ticks):
		simulation.tick()
